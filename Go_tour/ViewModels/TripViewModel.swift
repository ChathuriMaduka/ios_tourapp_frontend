import Foundation
import Combine
import EventKit

private extension String {
    func paddingToBase64() -> String {
        let paddingLength = (4 - (count % 4)) % 4
        return self + String(repeating: "=", count: paddingLength)
    }
}

class TripViewModel: ObservableObject {
    @Published var trips: [Trip] = []
    @Published var errorMessage: String?
    private let baseURL = Constants.baseURL // Ensure Constants.baseURL is defined
    private var cancellables = Set<AnyCancellable>()
    private var token: String
    var userId: String?

    init(token: String) {
        self.token = token
        print("Initialized with token: \(token)")
        if let decodedUserId = decodeUserId(from: token) {
            self.userId = decodedUserId
            print("Decoded userId: \(decodedUserId)")
        } else {
            print("Failed to decode userId from token")
        }
        fetchTrips()
    }

    private func decodeUserId(from token: String) -> String? {
        let parts = token.split(separator: ".")
        guard parts.count == 3 else { return nil }
        if let payloadData = Data(base64Encoded: String(parts[1]).paddingToBase64(), options: .ignoreUnknownCharacters),
           let json = try? JSONSerialization.jsonObject(with: payloadData, options: []),
           let payloadDict = json as? [String: Any] {
            return payloadDict["userId"] as? String
        }
        return nil
    }

    func fetchTrips() {
        guard !token.isEmpty else {
            print("Authentication token is missing")
            errorMessage = "Authentication token is missing"
            return
        }
        guard let url = URL(string: "\(baseURL)/trips") else {
            print("Invalid URL constructed from baseURL: \(baseURL)")
            errorMessage = "Invalid URL"
            return
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        trips.removeAll()
        print("Fetching trips...")

        URLSession.shared.dataTask(with: request) { [weak self] data, response, error in
            DispatchQueue.main.async {
                if let error = error {
                    print("Network error: \(error.localizedDescription)")
                    self?.errorMessage = "Network error: \(error.localizedDescription)"
                    return
                }
                
                guard let httpResponse = response as? HTTPURLResponse else {
                    print("Invalid response type")
                    self?.errorMessage = "Invalid response"
                    return
                }
                
                print("HTTP Status Code (fetch): \(httpResponse.statusCode)")
                
                guard let data = data else {
                    print("No data received")
                    self?.errorMessage = "No data received"
                    return
                }
                
                let rawString = String(data: data, encoding: .utf8) ?? "Unable to convert data to string"
                print("Raw backend response (fetch): \(rawString)")
                
              
                if httpResponse.statusCode == 404 {
                    print("No trips found for user")
                    self?.trips = []
                    self?.errorMessage = nil
                    return
                }
                
               
                guard (200...299).contains(httpResponse.statusCode) else {
                    print("HTTP error: \(httpResponse.statusCode)")
                    self?.errorMessage = "Server error: \(httpResponse.statusCode)"
                    return
                }
                
             
                do {
                    let decoder = self?.createJSONDecoder() ?? JSONDecoder()
                    let response = try decoder.decode(TripsResponse.self, from: data)
                    print("Successfully decoded \(response.trips.count) trips")
                    self?.trips = response.trips
                    self?.errorMessage = nil
                    
                    // Only schedule notifications if we have trips and calendar permission
                    if !response.trips.isEmpty && NotificationManager.shared.hasCalendarPermission() {
                        DispatchQueue.global(qos: .background).async {
                            NotificationManager.shared.scheduleAllTripNotifications(for: response.trips)
                        }
                    }
                } catch let decodingError {
                    print("Decoding error: \(decodingError)")
                    if let decodingError = decodingError as? DecodingError {
                        print("Detailed decoding error: \(decodingError)")
                        switch decodingError {
                        case .keyNotFound(let key, let context):
                            print("Key '\(key)' not found: \(context.debugDescription)")
                        case .typeMismatch(let type, let context):
                            print("Type '\(type)' mismatch: \(context.debugDescription)")
                        case .valueNotFound(let value, let context):
                            print("Value '\(value)' not found: \(context.debugDescription)")
                        case .dataCorrupted(let context):
                            print("Data corrupted: \(context.debugDescription)")
                        @unknown default:
                            print("Unknown decoding error")
                        }
                    }
                    self?.errorMessage = "Failed to decode trips data"
                }
            }
        }.resume()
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

            URLSession.shared.dataTask(with: request) { [weak self] data, response, error in
                DispatchQueue.main.async {
                    if let error = error {
                        print("Network error (add): \(error.localizedDescription)")
                        self?.errorMessage = "Failed to add trip: \(error.localizedDescription)"
                        completion(false)
                        return
                    }
                    
                    guard let httpResponse = response as? HTTPURLResponse else {
                        self?.errorMessage = "Invalid response"
                        completion(false)
                        return
                    }
                    
                    print("HTTP Status Code (add): \(httpResponse.statusCode)")
                    
                    guard let data = data else {
                        self?.errorMessage = "No data received"
                        completion(false)
                        return
                    }
                    
                    let rawString = String(data: data, encoding: .utf8) ?? "Unable to convert data to string"
                    print("Raw backend response (add): \(rawString)")
                    
                    guard (200...299).contains(httpResponse.statusCode) else {
                        self?.errorMessage = "Server error: \(httpResponse.statusCode)"
                        completion(false)
                        return
                    }
                    
                    do {
                        let decoder = self?.createJSONDecoder() ?? JSONDecoder()
                        let response = try decoder.decode(SingleTripResponse.self, from: data)
                        print("✅ API Call Completed - Trip: \(tripName), Response Trip ID: \(response.trip?.id ?? "nil")")
                        if let newTrip = response.trip {
                            self?.fetchTrips()
                            self?.errorMessage = nil
                            
                            // Schedule EventKit notifications for the new trip
                            if NotificationManager.shared.hasCalendarPermission() {
                                DispatchQueue.global(qos: .background).async {
                                    NotificationManager.shared.scheduleTripNotifications(for: newTrip)
                                }
                            }
                            
                            completion(true)
                        } else {
                            self?.errorMessage = "Trip addition failed (no trip in response)"
                            completion(false)
                        }
                    } catch {
                        print("Decoding error (add): \(error)")
                        self?.errorMessage = "Failed to decode response"
                        completion(false)
                    }
                }
            }.resume()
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

            URLSession.shared.dataTask(with: request) { [weak self] data, response, error in
                DispatchQueue.main.async {
                    if let error = error {
                        print("Network error (update): \(error.localizedDescription)")
                        self?.errorMessage = "Failed to update trip: \(error.localizedDescription)"
                        completion(false)
                        return
                    }
                    
                    guard let httpResponse = response as? HTTPURLResponse else {
                        self?.errorMessage = "Invalid response"
                        completion(false)
                        return
                    }
                    
                    print("HTTP Status Code (update): \(httpResponse.statusCode)")
                    
                    guard let data = data else {
                        self?.errorMessage = "No data received"
                        completion(false)
                        return
                    }
                    
                    let rawString = String(data: data, encoding: .utf8) ?? "Unable to convert data to string"
                    print("Raw backend response (update): \(rawString)")
                    
                    guard (200...299).contains(httpResponse.statusCode) else {
                        self?.errorMessage = "Server error: \(httpResponse.statusCode)"
                        completion(false)
                        return
                    }
                    
                    do {
                        let decoder = self?.createJSONDecoder() ?? JSONDecoder()
                        let response = try decoder.decode(SingleTripResponse.self, from: data)
                        print("Trip updated successfully: \(tripId), Response Trip ID: \(response.trip?.id ?? "nil")")
                        
                        //clear old notification
                        NotificationManager.shared.cancelTripNotifications(for: tripId)
                        
                        self?.fetchTrips()
                        self?.errorMessage = nil
                        
                        if let updatedTrip = response.trip, NotificationManager.shared.hasCalendarPermission() {
                            DispatchQueue.global(qos: .background).async {
                                NotificationManager.shared.scheduleTripNotifications(for: updatedTrip)
                            }
                        }
                        
                        completion(true)
                    } catch {
                        print("Decoding error (update): \(error)")
                        self?.errorMessage = "Failed to decode response"
                        completion(false)
                    }
                }
            }.resume()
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

        URLSession.shared.dataTask(with: request) { [weak self] data, response, error in
            DispatchQueue.main.async {
                if let error = error {
                    print("Network error (delete): \(error.localizedDescription)")
                    self?.errorMessage = "Failed to delete trip: \(error.localizedDescription)"
                    completion(false)
                    return
                }
                
                guard let httpResponse = response as? HTTPURLResponse else {
                    self?.errorMessage = "Invalid response"
                    completion(false)
                    return
                }
                
                print("HTTP Status Code (delete): \(httpResponse.statusCode)")
                
                if let data = data {
                    let rawString = String(data: data, encoding: .utf8) ?? "Unable to convert data to string"
                    print("Raw backend response (delete): \(rawString)")
                }
                
                guard (200...299).contains(httpResponse.statusCode) else {
                    self?.errorMessage = "Server error: \(httpResponse.statusCode)"
                    completion(false)
                    return
                }
                
                print("Trip deleted successfully: \(tripId)")
                
                // Cancel EventKit notifications for deleted trip
                NotificationManager.shared.cancelTripNotifications(for: tripId)
                
                self?.fetchTrips()
                self?.errorMessage = nil
                completion(true)
            }
        }.resume()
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
            
            let formatters = [
                {
                    let formatter = DateFormatter()
                    formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSS'Z'"
                    formatter.locale = Locale(identifier: "en_US_POSIX")
                    formatter.timeZone = TimeZone(secondsFromGMT: 0)
                    return formatter
                }(),
                {
                    let formatter = DateFormatter()
                    formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss'Z'"
                    formatter.locale = Locale(identifier: "en_US_POSIX")
                    formatter.timeZone = TimeZone(secondsFromGMT: 0)
                    return formatter
                }(),
                {
                    let formatter = ISO8601DateFormatter()
                    return formatter
                }()
            ]
            
            for formatter in formatters {
                if let date = (formatter as? DateFormatter)?.date(from: dateString) {
                    return date
                } else if let iso8601Formatter = formatter as? ISO8601DateFormatter,
                          let date = iso8601Formatter.date(from: dateString) {
                    return date
                }
            }
            
            print("Failed to parse date: \(dateString)")
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Date string does not match expected formats: \(dateString)")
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
    
    // notificaton using evenkit
    func scheduleNotificationsForAllTrips() {
        if NotificationManager.shared.hasCalendarPermission() {
            DispatchQueue.global(qos: .background).async { [weak self] in
                guard let trips = self?.trips else { return }
                NotificationManager.shared.scheduleAllTripNotifications(for: trips)
            }
        }
    }
    
    func scheduleNotifications(for trip: Trip) {
        if NotificationManager.shared.hasCalendarPermission() {
            DispatchQueue.global(qos: .background).async {
                NotificationManager.shared.scheduleTripNotifications(for: trip)
            }
        }
    }
    
    func cancelNotifications(for tripId: String) {
        NotificationManager.shared.cancelTripNotifications(for: tripId)
    }
    
    func hasCalendarPermission() -> Bool {
        return NotificationManager.shared.hasCalendarPermission()
    }
}

//data model
struct TripsResponse: Codable {
    let trips: [Trip]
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
