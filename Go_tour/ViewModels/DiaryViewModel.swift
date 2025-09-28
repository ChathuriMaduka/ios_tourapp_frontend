import Foundation
import UIKit
import Combine

@MainActor
class DiaryViewModel: ObservableObject {
    @Published var diaries: [Diary] = []
    @Published var errorMessage: String?
    @Published var isLoading = false
    
    private var token: String
    private var cancellables = Set<AnyCancellable>()

    init(token: String) {
        self.token = token
    }
    
    var isTokenAvailable: Bool {
        !token.isEmpty
    }
    
    func fetchDiaries() async {
        isLoading = true
        defer { isLoading = false }
        
        do {
            let data = try await makeRequest(endpoint: "/diary/all", method: "GET")
            let response = try JSONDecoder.diary.decode(DiariesResponse.self, from: data)
            diaries = response.diaries.sorted { $0.date > $1.date }
            errorMessage = nil
        } catch {
            handleError(error, context: "fetching diaries")
        }
    }
    
    func fetchDiariesByTrip(tripId: String) async {
        isLoading = true
        defer { isLoading = false }
        
        do {
            let data = try await makeRequest(endpoint: "/diary/trip/\(tripId)", method: "GET")
            let response = try JSONDecoder.diary.decode(TripDiariesResponse.self, from: data)
            diaries = response.diaryEntries.sorted { $0.date > $1.date }
            errorMessage = nil
        } catch {
            handleError(error, context: "fetching trip diaries")
        }
    }
    
    func addDiaryEntry(title: String, content: String, date: Date, location: String, tripId: String? = nil, photos: [URL]? = nil) async -> Bool {
        isLoading = true
        defer { isLoading = false }
        
        do {
            let data = try await makeMultipartRequest(
                endpoint: "/diary",
                method: "POST",
                diaryData: DiaryInput(title: title, content: content, date: date, location: location, tripId: tripId),
                photos: photos
            )
            
            let _ = try JSONDecoder.diary.decode(AddDiaryResponse.self, from: data)
            await fetchDiaries()
            cleanupTemporaryFiles(photos)
            errorMessage = nil
            return true
        } catch {
            handleError(error, context: "adding diary entry")
            cleanupTemporaryFiles(photos)
            return false
        }
    }
    
    func deleteDiaryEntry(diaryId: String) async -> Bool {
        isLoading = true
        defer { isLoading = false }
        
        do {
            _ = try await makeRequest(endpoint: "/diary/\(diaryId)", method: "DELETE")
            diaries.removeAll { $0.id == diaryId }
            errorMessage = nil
            return true
        } catch {
            handleError(error, context: "deleting diary entry")
            return false
        }
    }
    
    func updateDiaryEntry(diaryId: String, title: String, content: String, date: Date, location: String, tripId: String? = nil, photos: [URL]? = nil) async -> Bool {
        isLoading = true
        defer { isLoading = false }
        
        do {
            let data = try await makeMultipartRequest(
                endpoint: "/diary/\(diaryId)",
                method: "PUT",
                diaryData: DiaryInput(title: title, content: content, date: date, location: location, tripId: tripId),
                photos: photos
            )
            
            let _ = try JSONDecoder.diary.decode(UpdateDiaryResponse.self, from: data)
            await fetchDiaries()
            cleanupTemporaryFiles(photos)
            errorMessage = nil
            return true
        } catch {
            handleError(error, context: "updating diary entry")
            cleanupTemporaryFiles(photos)
            return false
        }
    }
    
    func updateToken(_ newToken: String) {
        token = newToken
        Task { await fetchDiaries() }
    }
    
    private func cleanupTemporaryFiles(_ photoURLs: [URL]?) {
        guard let photoURLs = photoURLs else { return }
        
        for url in photoURLs {
            if url.path.contains(NSTemporaryDirectory()) {
                do {
                    try FileManager.default.removeItem(at: url)
                } catch {
                    
                }
            }
        }
    }
    
    private func makeRequest(endpoint: String, method: String, body: Data? = nil) async throws -> Data {
        guard let url = URL(string: Constants.baseURL + endpoint) else {
            throw NetworkError.invalidURL
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        
        if let body = body {
            request.httpBody = body
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw NetworkError.invalidResponse
        }
        
        guard 200...299 ~= httpResponse.statusCode else {
            if let errorData = try? JSONDecoder().decode(ErrorResponse.self, from: data) {
                throw NetworkError.serverError(errorData.message)
            }
            throw NetworkError.httpError(httpResponse.statusCode)
        }
        
        return data
    }
    
    private func makeMultipartRequest(endpoint: String, method: String, diaryData: DiaryInput, photos: [URL]?) async throws -> Data {
        guard let url = URL(string: Constants.baseURL + endpoint) else {
            throw NetworkError.invalidURL
        }
        
        let boundary = "Boundary-\(UUID().uuidString)"
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        request.cachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        
        var body = Data()
        
        // Add JSON data
        let jsonData = try JSONEncoder.diary.encode(diaryData)
        body.append(multipartField(name: "json", data: jsonData, boundary: boundary))
        
        // Add photos
        if let photos = photos {
            for (index, photoURL) in photos.enumerated() {
                let photoData = try Data(contentsOf: photoURL)
                body.append(multipartFile(name: "photos", filename: "photo\(index).jpg", data: photoData, boundary: boundary))
            }
        }
        
        body.append("--\(boundary)--\r\n".data(using: .utf8)!)
        request.httpBody = body
        
        let (data, response) = try await URLSession.shared.data(for: request)
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw NetworkError.invalidResponse
        }
        
        guard 200...299 ~= httpResponse.statusCode else {
            if let errorData = try? JSONDecoder().decode(ErrorResponse.self, from: data) {
                throw NetworkError.serverError(errorData.message)
            }
            throw NetworkError.httpError(httpResponse.statusCode)
        }
        
        return data
    }
    
    private func multipartField(name: String, data: Data, boundary: String) -> Data {
        var fieldData = Data()
        fieldData.append("--\(boundary)\r\n".data(using: .utf8)!)
        fieldData.append("Content-Disposition: form-data; name=\"\(name)\"\r\n\r\n".data(using: .utf8)!)
        fieldData.append(data)
        fieldData.append("\r\n".data(using: .utf8)!)
        return fieldData
    }
    
    private func multipartFile(name: String, filename: String, data: Data, boundary: String) -> Data {
        var fileData = Data()
        fileData.append("--\(boundary)\r\n".data(using: .utf8)!)
        fileData.append("Content-Disposition: form-data; name=\"\(name)\"; filename=\"\(filename)\"\r\n".data(using: .utf8)!)
        fileData.append("Content-Type: image/jpeg\r\n\r\n".data(using: .utf8)!)
        fileData.append(data)
        fileData.append("\r\n".data(using: .utf8)!)
        return fileData
    }
    
    private func handleError(_ error: Error, context: String) {
        if let networkError = error as? NetworkError {
            errorMessage = networkError.localizedDescription
        } else {
            errorMessage = "Failed \(context): \(error.localizedDescription)"
        }
    }
}

//Error Handling
enum NetworkError: Error, LocalizedError {
    case invalidURL
    case invalidResponse
    case serverError(String)
    case httpError(Int)
    
    var errorDescription: String? {
        switch self {
        case .invalidURL: return "Invalid URL"
        case .invalidResponse: return "Invalid response"
        case .serverError(let message): return message
        case .httpError(let code): return "HTTP error: \(code)"
        }
    }
}

//JSON Coders
extension JSONEncoder {
    static let diary: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }()
}

extension JSONDecoder {
    static let diary: JSONDecoder = {
        let decoder = JSONDecoder()
        
        let iso8601Formatter = ISO8601DateFormatter()
        iso8601Formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        
        let iso8601FormatterNoFractional = ISO8601DateFormatter()
        iso8601FormatterNoFractional.formatOptions = [.withInternetDateTime]
        
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let dateString = try container.decode(String.self)
            
            if let date = iso8601Formatter.date(from: dateString) {
                return date
            }
            
            if let date = iso8601FormatterNoFractional.date(from: dateString) {
                return date
            }
            
            let fallbackFormatter = DateFormatter()
            fallbackFormatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSSZ"
            if let date = fallbackFormatter.date(from: dateString) {
                return date
            }
            
            fallbackFormatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ssZ"
            if let date = fallbackFormatter.date(from: dateString) {
                return date
            }
            
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Cannot decode date string \(dateString)")
        }
        
        return decoder
    }()
}

//Response Models
struct DiariesResponse: Codable {
    let diaries: [Diary]
    let count: Int?
}

struct TripDiariesResponse: Codable {
    let diaryEntries: [Diary]
    let tripInfo: TripInfo?
    let count: Int?
}

struct TripInfo: Codable {
    let id: String
    let title: String
}

struct AddDiaryResponse: Codable {
    let message: String
    let diary: Diary
    let photosUploaded: Int?
}

struct UpdateDiaryResponse: Codable {
    let message: String
    let diaryEntry: Diary
    let newPhotosAdded: Int?
}

struct DiaryInput: Codable {
    let title: String
    let content: String
    let date: Date
    let location: String
    let tripId: String?
}

struct ErrorResponse: Codable {
    let message: String
}
