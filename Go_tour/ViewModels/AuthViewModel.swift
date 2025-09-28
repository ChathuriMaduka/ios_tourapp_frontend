import Foundation
import SwiftUI

@MainActor
class AuthViewModel: ObservableObject {
    @Published var name: String = ""
    @Published var email: String = ""
    @Published var password: String = ""
    @Published var reenterPassword: String? = nil
    @Published var errorMessage: String? = nil
    @Published var isAuthenticated: Bool = false
    @Published var isLoading: Bool = false
    @Published var location: String = ""
    @Published var profilePhoto: String? = nil
    @Published var selectedImage: UIImage? = nil
    @Published var hasNotifications: Bool = false
    @Published var profileLoadingError: Bool = false
    @Published var isProfileComplete: Bool = false

    private let baseURL = Constants.baseURL
    private let maxRetryAttempts = 3
    private var retryCount = 0

    var hasCompleteProfile: Bool {
        !name.isEmpty && !location.isEmpty
    }

    func saveToken(_ token: String) {
        guard !token.isEmpty else {
            print("Attempted to save empty token")
            return
        }
        
        UserDefaults.standard.set(token, forKey: "authToken")
        print("Token saved: \(token.prefix(20))...")
        isAuthenticated = true
        objectWillChange.send()
    }

    func fetchUserProfile(retryOnFailure: Bool = true) {
        print("Starting fetchUserProfile... (attempt \(retryCount + 1))")
        
        guard let token = UserDefaults.standard.string(forKey: "authToken"), !token.isEmpty else {
            print("No valid token found for profile fetch")
            errorMessage = "Please log in again"
            isAuthenticated = false
            return
        }
        
        guard let url = URL(string: "\(baseURL)/profile") else {
            print("Invalid profile URL: \(baseURL)/profile")
            errorMessage = "Configuration error"
            return
        }

        isLoading = true
        profileLoadingError = false
        errorMessage = nil
        
        print("Fetching profile from: \(url) with token: \(token.prefix(20))...")
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.timeoutInterval = 15.0

        URLSession.shared.dataTask(with: request) { data, response, error in
            DispatchQueue.main.async {
                self.isLoading = false
                
                if let error = error {
                    print("Profile fetch error: \(error.localizedDescription)")
                    self.profileLoadingError = true
                    
                    if retryOnFailure && self.retryCount < self.maxRetryAttempts {
                        self.retryCount += 1
                        print("Retrying profile fetch... (\(self.retryCount)/\(self.maxRetryAttempts))")
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
                            self.fetchUserProfile(retryOnFailure: true)
                        }
                        return
                    }
                    
                    self.errorMessage = "Unable to load profile. Please check your connection."
                    self.retryCount = 0
                    return
                }
                
                guard let data = data, let httpResponse = response as? HTTPURLResponse else {
                    print("Invalid response or no data")
                    self.profileLoadingError = true
                    self.errorMessage = "Server error occurred"
                    return
                }
                
                print("Profile response status: \(httpResponse.statusCode)")
                
                if let jsonString = String(data: data, encoding: .utf8) {
                    print("Profile response JSON: \(jsonString)")
                }
                
                if httpResponse.statusCode == 401 {
                    print("Token expired, logging out")
                    self.logout()
                    return
                }
                
                if (200...299).contains(httpResponse.statusCode) {
                    do {
                        let profileResponse = try JSONDecoder().decode(UserProfileResponse.self, from: data)
                        print("Profile decoded successfully")
                        print("Name: \(profileResponse.user.name)")
                        print("Email: \(profileResponse.user.email ?? "none")")
                        print("Location: \(profileResponse.user.location)")
                        print("Photo: \(profileResponse.user.profilePhoto ?? "none")")
                        
                        self.name = profileResponse.user.name
                        self.email = profileResponse.user.email ?? ""
                        self.location = profileResponse.user.location
                        self.profilePhoto = profileResponse.user.profilePhoto
                        self.errorMessage = nil
                        self.profileLoadingError = false
                        self.isProfileComplete = self.hasCompleteProfile
                        self.retryCount = 0
                        
                        if !self.name.isEmpty {
                            UserDefaults.standard.set(true, forKey: "hasSeenWelcome")
                        }
                        
                        self.objectWillChange.send()
                        print("Profile data updated in ViewModel")
                    } catch {
                        print("Failed to decode profile: \(error)")
                        if let decodingError = error as? DecodingError {
                            print("Decoding error details: \(decodingError)")
                        }
                        self.profileLoadingError = true
                        self.errorMessage = "Unable to parse profile data"
                    }
                } else {
                    self.profileLoadingError = true
                    self.errorMessage = "Server error: Status \(httpResponse.statusCode)"
                    print("Server error: \(httpResponse.statusCode)")
                }
            }
        }.resume()
    }

    func retryProfileFetch() {
        retryCount = 0
        fetchUserProfile(retryOnFailure: true)
    }

    func login() {
        print("Starting login for user: \(name)")
        guard let url = URL(string: "\(baseURL)/login") else {
            errorMessage = "Invalid URL"
            print("Invalid login URL: \(baseURL)/login")
            return
        }

        isLoading = true
        errorMessage = nil

        let body: [String: Any] = ["name": name, "password": password]
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 15.0
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)

        URLSession.shared.dataTask(with: request) { data, response, error in
            DispatchQueue.main.async {
                self.isLoading = false
                if let error = error {
                    self.errorMessage = "Network error: \(error.localizedDescription)"
                    print("Login network error: \(error)")
                    return
                }
                
                guard let data = data, let httpResponse = response as? HTTPURLResponse else {
                    self.errorMessage = "Server error occurred"
                    return
                }
                
                if let jsonString = String(data: data, encoding: .utf8) {
                    print("Login response: \(jsonString)")
                }
                
                if (200...299).contains(httpResponse.statusCode) {
                    do {
                        let authResponse = try JSONDecoder().decode(AuthResponse.self, from: data)
                        print("Login successful, token received")
                        self.saveToken(authResponse.token)
                        self.fetchUserProfile(retryOnFailure: true)
                    } catch {
                        self.errorMessage = "Login failed: \(error.localizedDescription)"
                        print("Login decode error: \(error)")
                    }
                } else {
                    switch httpResponse.statusCode {
                    case 401:
                        self.errorMessage = "Invalid username or password"
                    case 404:
                        self.errorMessage = "Account not found"
                    case 500...599:
                        self.errorMessage = "Server error. Please try again later."
                    default:
                        self.errorMessage = "Login failed. Please try again."
                    }
                    print("Login failed, status: \(httpResponse.statusCode)")
                }
            }
        }.resume()
    }

    func signup() {
        print("Starting signup for user: \(name)")
        guard let url = URL(string: "\(baseURL)/signup") else {
            errorMessage = "Invalid URL"
            return
        }

        guard password == reenterPassword else {
            errorMessage = "Passwords do not match"
            return
        }

        isLoading = true
        errorMessage = nil

        let body: [String: Any] = ["name": name, "password": password, "email": email]
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 15.0
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)

        URLSession.shared.dataTask(with: request) { data, response, error in
            DispatchQueue.main.async {
                self.isLoading = false
                if let error = error {
                    self.errorMessage = "Network error: \(error.localizedDescription)"
                    print("Signup network error: \(error)")
                    return
                }
                
                guard let data = data, let httpResponse = response as? HTTPURLResponse else {
                    self.errorMessage = "Server error occurred"
                    return
                }
                
                if let jsonString = String(data: data, encoding: .utf8) {
                    print("Signup response: \(jsonString)")
                }
                
                if (200...299).contains(httpResponse.statusCode) {
                    do {
                        let authResponse = try JSONDecoder().decode(AuthResponse.self, from: data)
                        print("Signup successful")
                        self.saveToken(authResponse.token)
                        UserDefaults.standard.set(false, forKey: "hasSeenWelcome")
                        self.fetchUserProfile(retryOnFailure: true)
                    } catch {
                        self.errorMessage = "Signup failed: \(error.localizedDescription)"
                        print("Signup decode error: \(error)")
                    }
                } else {
                    switch httpResponse.statusCode {
                    case 409:
                        self.errorMessage = "An account with this email already exists"
                    case 400:
                        self.errorMessage = "Invalid information provided"
                    case 500...599:
                        self.errorMessage = "Server error. Please try again later."
                    default:
                        self.errorMessage = "Signup failed. Please try again."
                    }
                    print("Signup failed, status: \(httpResponse.statusCode)")
                }
            }
        }.resume()
    }

    func editProfile(completion: (() -> Void)? = nil) {
        print("Starting edit profile...")
        guard let token = UserDefaults.standard.string(forKey: "authToken"), !token.isEmpty else {
            errorMessage = "Not authenticated"
            print("No token for edit profile")
            completion?()
            return
        }

        guard let url = URL(string: "\(baseURL)/edit-profile") else {
            errorMessage = "Invalid URL"
            print("Invalid edit profile URL")
            completion?()
            return
        }

        isLoading = true
        errorMessage = nil

        var request = URLRequest(url: url)
        request.httpMethod = "PUT"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.timeoutInterval = 30.0

        let boundary = "Boundary-\(UUID().uuidString)"
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")

        var data = Data()

        func appendFormField(name: String, value: String) {
            data.append("--\(boundary)\r\n".data(using: .utf8)!)
            data.append("Content-Disposition: form-data; name=\"\(name)\"\r\n\r\n".data(using: .utf8)!)
            data.append("\(value)\r\n".data(using: .utf8)!)
        }

        appendFormField(name: "name", value: name)
        appendFormField(name: "location", value: location)
        appendFormField(name: "email", value: email)

        if let image = selectedImage, let jpeg = image.jpegData(compressionQuality: 0.8) {
            data.append("--\(boundary)\r\n".data(using: .utf8)!)
            data.append("Content-Disposition: form-data; name=\"profilePhoto\"; filename=\"profile-\(UUID().uuidString).jpg\"\r\n".data(using: .utf8)!)
            data.append("Content-Type: image/jpeg\r\n\r\n".data(using: .utf8)!)
            data.append(jpeg)
            data.append("\r\n".data(using: .utf8)!)
        }

        data.append("--\(boundary)--\r\n".data(using: .utf8)!)
        request.httpBody = data

        URLSession.shared.dataTask(with: request) { respData, response, error in
            DispatchQueue.main.async {
                self.isLoading = false
                if let error = error {
                    self.errorMessage = "Network error: \(error.localizedDescription)"
                    print("Edit profile network error: \(error)")
                    completion?()
                    return
                }
                
                guard let httpResponse = response as? HTTPURLResponse else {
                    self.errorMessage = "Invalid server response"
                    print("Invalid response")
                    completion?()
                    return
                }
                
                if (200...299).contains(httpResponse.statusCode) {
                    do {
                        let editResponse = try JSONDecoder().decode(EditProfileResponse.self, from: respData ?? Data())
                        self.name = editResponse.user.name
                        self.email = editResponse.user.email ?? ""
                        self.location = editResponse.user.location
                        self.profilePhoto = editResponse.user.profilePhoto
                        self.errorMessage = nil
                        self.isProfileComplete = self.hasCompleteProfile
                        self.objectWillChange.send()
                    } catch {
                        self.errorMessage = "Failed to parse response: \(error.localizedDescription)"
                    }
                } else {
                    switch httpResponse.statusCode {
                    case 401:
                        self.errorMessage = "Session expired. Please log in again."
                        self.logout()
                    case 413:
                        self.errorMessage = "Image too large. Please choose a smaller image."
                    default:
                        self.errorMessage = "Failed to update profile. Please try again."
                    }
                }
                completion?()
            }
        }.resume()
    }

    func checkAuthenticationStatus() {
        print("Checking authentication status...")
        guard let token = UserDefaults.standard.string(forKey: "authToken"), !token.isEmpty else {
            print("No valid token found")
            isAuthenticated = false
            return
        }
        
        print("Token found: \(token.prefix(20))...")
        isAuthenticated = true
    }
    
    func prepareForMainApp() {
        guard let token = UserDefaults.standard.string(forKey: "authToken"), !token.isEmpty else {
            print("No valid token for main app")
            isAuthenticated = false
            return
        }
        
        print("Preparing main app with token: \(token.prefix(20))...")
        isAuthenticated = true
        objectWillChange.send()
    }

    func logout() {
        print("Logging out user")
        UserDefaults.standard.removeObject(forKey: "authToken")
        UserDefaults.standard.removeObject(forKey: "hasSeenWelcome")
        isAuthenticated = false
        name = ""
        email = ""
        password = ""
        reenterPassword = nil
        location = ""
        profilePhoto = nil
        selectedImage = nil
        errorMessage = nil
        profileLoadingError = false
        isProfileComplete = false
        retryCount = 0
    }
}
