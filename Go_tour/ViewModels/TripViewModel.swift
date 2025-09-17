import Foundation
import Combine

class TripViewModel: ObservableObject {
    @Published var trips: [Trip] = []
    @Published var errorMessage: String?
    private let baseURL = Constants.baseURL // Ensure Constants.baseURL is defined
    private var cancellables = Set<AnyCancellable>()
    private var token: String
    var userId: String?

    init(token: String) {
        self.token = token
        if let decodedUserId = decodeUserId(from: token) {
            self.userId = decodedUserId
        }
        fetchTrips()
    }

    private func decodeUserId(from token: String) -> String? {
        let parts = token.split(separator: ".")
        guard parts.count == 3 else { return nil }
        if let payloadData = Data(base64Encoded: String(parts[1]), options: .ignoreUnknownCharacters),
           let json = try? JSONSerialization.jsonObject(with: payloadData, options: []),
           let payloadDict = json as? [String: Any] {
            return payloadDict["userId"] as? String
        }
        return nil
    }

    func fetchTrips() {
        guard !token.isEmpty else {
            errorMessage = "Authentication token is missing"
            return
        }
        guard let url = URL(string: "\(baseURL)/trips") else {
            errorMessage = "Invalid URL"
            return
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        trips.removeAll() // Clear existing trips to prevent duplicates
        print("Fetching trips...")

        URLSession.shared.dataTaskPublisher(for: request)
            .tryMap { data, response -> Data in
                if let httpResponse = response as? HTTPURLResponse {
                    print("HTTP Status Code (fetch): \(httpResponse.statusCode)")
                }
                return data
            }
            .decode(type: APIResponse.self, decoder: createJSONDecoder())
            .receive(on: DispatchQueue.main)
            .sink(receiveCompletion: { [weak self] completion in
                if case .failure(let error) = completion {
                    URLSession.shared.dataTask(with: request) { rawData, response, _ in
                        if let rawData = rawData, let rawString = String(data: rawData, encoding: .utf8) {
                            print("Raw backend response (fetch): \(rawString)")
                        }
                        if let httpResponse = response as? HTTPURLResponse {
                            print("HTTP Status Code (fetch): \(httpResponse.statusCode)")
                        }
                        if let decodingError = error as? DecodingError {
                            print("Decoding Error Details (fetch): \(decodingError)")
                        }
                        DispatchQueue.main.async {
                            self?.errorMessage = "Failed to fetch trips: \(error.localizedDescription)"
                        }
                    }.resume()
                }
            }, receiveValue: { [weak self] response in
                self?.trips = response.trips
                print("Fetched \(response.trips.count) trips: \(response.trips.map { $0.id })")
                self?.errorMessage = nil
            })
            .store(in: &cancellables)
    }

    func addTrip(tripName: String, destination: String, startDate: Date, endDate: Date, planNote: String, completion: @escaping (Bool) -> Void = { _ in }) {
        print("🚀 API Call Starting - Trip: \(tripName)")
        
        guard !token.isEmpty else {
            errorMessage = "Authentication token is missing"
            completion(false)
            return
        }
        guard let url = URL(string: "\(baseURL)/trips") else {
            errorMessage = "Invalid URL"
            completion(false)
            return
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let tripInput = TripInput(tripName: tripName, destination: destination, startDate: startDate, endDate: endDate, planNote: planNote)
        do {
            let encoder = createJSONEncoder()
            let jsonData = try encoder.encode(tripInput)
            request.httpBody = jsonData
            print("Sending trip data: \(String(data: jsonData, encoding: .utf8) ?? "Invalid JSON")")

            URLSession.shared.dataTaskPublisher(for: request)
                .tryMap { data, response -> Data in
                    if let httpResponse = response as? HTTPURLResponse {
                        print("HTTP Status Code (add): \(httpResponse.statusCode)")
                        guard (200...299).contains(httpResponse.statusCode) else {
                            throw URLError(.badServerResponse)
                        }
                    }
                    return data
                }
                .decode(type: SingleTripResponse.self, decoder: createJSONDecoder())
                .receive(on: DispatchQueue.main)
                .sink(receiveCompletion: { [weak self] publisherCompletion in
                    if case .failure(let error) = publisherCompletion {
                        URLSession.shared.dataTask(with: request) { rawData, response, _ in
                            if let rawData = rawData, let rawString = String(data: rawData, encoding: .utf8) {
                                print("Raw backend response (add): \(rawString)")
                            }
                            if let httpResponse = response as? HTTPURLResponse {
                                print("HTTP Status Code (add): \(httpResponse.statusCode)")
                            }
                            if let decodingError = error as? DecodingError {
                                print("Decoding Error Details (add): \(decodingError)")
                            }
                            DispatchQueue.main.async {
                                self?.errorMessage = "Failed to add trip: \(error.localizedDescription)"
                                completion(false)
                            }
                        }.resume()
                    }
                }, receiveValue: { [weak self] response in
                    print("✅ API Call Completed - Trip: \(tripName), Response Trip ID: \(response.trip?.id ?? "nil")")
                    if response.trip != nil {
                        self?.fetchTrips()
                        self?.errorMessage = nil
                        completion(true)
                    } else {
                        self?.errorMessage = "Trip addition failed (no trip in response)"
                        completion(false)
                    }
                })
                .store(in: &cancellables)
        } catch {
            self.errorMessage = "Encoding error: \(error.localizedDescription)"
            completion(false)
        }
    }

    func updateTrip(tripId: String, trip: TripInput, completion: @escaping (Bool) -> Void = { _ in }) {
        guard !token.isEmpty else {
            errorMessage = "Authentication token is missing"
            completion(false)
            return
        }
        guard let url = URL(string: "\(baseURL)/trips/\(tripId)") else {
            errorMessage = "Invalid URL"
            completion(false)
            return
        }

        var request = URLRequest(url: url)
        request.httpMethod = "PUT"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        do {
            let encoder = createJSONEncoder()
            let jsonData = try encoder.encode(trip)
            request.httpBody = jsonData
            print("Updating trip ID: \(tripId) with data: \(String(data: jsonData, encoding: .utf8) ?? "Invalid JSON")")

            URLSession.shared.dataTaskPublisher(for: request)
                .tryMap { data, response -> Data in
                    if let httpResponse = response as? HTTPURLResponse {
                        print("HTTP Status Code (update): \(httpResponse.statusCode)")
                        guard (200...299).contains(httpResponse.statusCode) else {
                            throw URLError(.badServerResponse)
                        }
                    }
                    return data
                }
                .decode(type: SingleTripResponse.self, decoder: createJSONDecoder())
                .receive(on: DispatchQueue.main)
                .sink(receiveCompletion: { [weak self] publisherCompletion in
                    if case .failure(let error) = publisherCompletion {
                        URLSession.shared.dataTask(with: request) { rawData, response, _ in
                            if let rawData = rawData, let rawString = String(data: rawData, encoding: .utf8) {
                                print("Raw backend response (update): \(rawString)")
                            }
                            if let httpResponse = response as? HTTPURLResponse {
                                print("HTTP Status Code (update): \(httpResponse.statusCode)")
                            }
                            if let decodingError = error as? DecodingError {
                                print("Decoding Error Details (update): \(decodingError)")
                            }
                            DispatchQueue.main.async {
                                self?.errorMessage = "Failed to update trip: \(error.localizedDescription)"
                                completion(false)
                            }
                        }.resume()
                    }
                }, receiveValue: { [weak self] response in
                    print("Trip updated successfully: \(tripId), Response Trip ID: \(response.trip?.id ?? "nil")")
                    self?.fetchTrips()
                    self?.errorMessage = nil
                    completion(true)
                })
                .store(in: &cancellables)
        } catch {
            self.errorMessage = "Encoding error: \(error.localizedDescription)"
            completion(false)
        }
    }

    func deleteTrip(tripId: String, completion: @escaping (Bool) -> Void = { _ in }) {
        guard !token.isEmpty else {
            errorMessage = "Authentication token is missing"
            completion(false)
            return
        }
        guard let url = URL(string: "\(baseURL)/trips/\(tripId)") else {
            errorMessage = "Invalid URL"
            completion(false)
            return
        }

        var request = URLRequest(url: url)
        request.httpMethod = "DELETE"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        print("Deleting trip with ID: \(tripId)")

        URLSession.shared.dataTaskPublisher(for: request)
            .tryMap { data, response -> Data in
                if let httpResponse = response as? HTTPURLResponse {
                    print("HTTP Status Code (delete): \(httpResponse.statusCode)")
                    guard (200...299).contains(httpResponse.statusCode) else {
                        throw URLError(.badServerResponse)
                    }
                }
                return data
            }
            .receive(on: DispatchQueue.main)
            .sink(receiveCompletion: { [weak self] publisherCompletion in
                if case .failure(let error) = publisherCompletion {
                    URLSession.shared.dataTask(with: request) { rawData, response, _ in
                        if let rawData = rawData, let rawString = String(data: rawData, encoding: .utf8) {
                            print("Raw backend response (delete): \(rawString)")
                        }
                        if let httpResponse = response as? HTTPURLResponse {
                            print("HTTP Status Code (delete): \(httpResponse.statusCode)")
                        }
                        if let decodingError = error as? DecodingError {
                            print("Decoding Error Details (delete): \(decodingError)")
                        }
                        DispatchQueue.main.async {
                            self?.errorMessage = "Failed to delete trip: \(error.localizedDescription)"
                            completion(false)
                        }
                    }.resume()
                }
            }, receiveValue: { [weak self] _ in
                print("Trip deleted successfully: \(tripId)")
                self?.fetchTrips()
                self?.errorMessage = nil
                completion(true)
            })
            .store(in: &cancellables)
    }

    private func createJSONEncoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }

    private func createJSONDecoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let dateString = try container.decode(String.self)
            let formatter = DateFormatter()
            formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSS'Z'"
            formatter.locale = Locale(identifier: "en_US_POSIX")
            formatter.timeZone = TimeZone(secondsFromGMT: 0)
            if let date = formatter.date(from: dateString) {
                return date
            }
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Date string does not match expected format: \(dateString)")
        }
        return decoder
    }

    func updateToken(newToken: String) {
        self.token = newToken
        if let decodedUserId = decodeUserId(from: newToken) {
            self.userId = decodedUserId
        }
        fetchTrips()
    }

    func isTokenAvailable() -> Bool {
        !token.isEmpty
    }
}

struct APIResponse: Codable {
    let trips: [Trip]
    let trip: Trip?
}

struct SingleTripResponse: Codable {
    let trip: Trip?
}

struct TripInput: Codable {
    let tripName: String
    let destination: String
    let startDate: Date
    let endDate: Date
    let planNote: String
}
