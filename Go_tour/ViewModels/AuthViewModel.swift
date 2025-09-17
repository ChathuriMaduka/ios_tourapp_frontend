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

    private let baseURL = Constants.baseURL // Ensure this is defined (e.g., "http://localhost:3000")

    func saveToken(_ token: String) {
        UserDefaults.standard.set(token, forKey: "authToken")
        print("🔐 Token saved: \(token.prefix(20))...")
        isAuthenticated = true
    }

    func fetchUserProfile() {
        print("🔍 Starting fetchUserProfile...")
        guard let token = UserDefaults.standard.string(forKey: "authToken") else {
            print("❌ No token found for profile fetch")
            errorMessage = "Not authenticated. Please log in."
            return
        }
        
        guard let url = URL(string: "\(baseURL)/profile") else {
            print("❌ Invalid profile URL: \(baseURL)/profile")
            errorMessage = "Invalid server URL"
            return
        }

        print("📡 Fetching profile from: \(url)")
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        URLSession.shared.dataTask(with: request) { data, response, error in
            DispatchQueue.main.async {
                self.isLoading = false
                if let error = error {
                    print("❌ Profile fetch error: \(error.localizedDescription)")
                    self.errorMessage = "Failed to load profile: \(error.localizedDescription)"
                    return
                }
                
                guard let data = data, let httpResponse = response as? HTTPURLResponse else {
                    print("❌ Invalid response or no data")
                    self.errorMessage = "Server error or no data"
                    return
                }
                
                print("📊 Profile response status: \(httpResponse.statusCode)")
                
                if let jsonString = String(data: data, encoding: .utf8) {
                    print("📄 Profile response JSON: \(jsonString)")
                }
                
                if (200...299).contains(httpResponse.statusCode) {
                    do {
                        let profileResponse = try JSONDecoder().decode(UserProfileResponse.self, from: data)
                        print("✅ Profile decoded successfully")
                        print("👤 Name: \(profileResponse.user.name)")
                        print("📧 Email: \(profileResponse.user.email ?? "none")")
                        print("📍 Location: \(profileResponse.user.location)")
                        print("🖼️ Photo: \(profileResponse.user.profilePhoto ?? "none")")
                        
                        self.name = profileResponse.user.name
                        self.email = profileResponse.user.email ?? ""
                        self.location = profileResponse.user.location
                        self.profilePhoto = profileResponse.user.profilePhoto
                        self.errorMessage = nil
                        print("🔄 Profile data updated in ViewModel")
                    } catch {
                        print("❌ Failed to decode profile: \(error)")
                        if let decodingError = error as? DecodingError {
                            print("🔍 Decoding error details: \(decodingError)")
                        }
                        self.errorMessage = "Failed to parse profile data"
                    }
                } else {
                    self.errorMessage = "Server error: Status \(httpResponse.statusCode)"
                    print("❌ Server error: \(httpResponse.statusCode)")
                }
            }
        }.resume()
    }

    func login() {
        print("🚀 Starting login for user: \(name)")
        guard let url = URL(string: "\(baseURL)/login") else {
            errorMessage = "Invalid URL"
            print("❌ Invalid login URL: \(baseURL)/login")
            return
        }

        isLoading = true
        errorMessage = nil

        let body: [String: Any] = ["name": name, "password": password]
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)

        URLSession.shared.dataTask(with: request) { data, response, error in
            DispatchQueue.main.async {
                self.isLoading = false
                if let error = error {
                    self.errorMessage = "Network error: \(error.localizedDescription)"
                    print("❌ Login network error: \(error)")
                    return
                }
                
                guard let data = data, let httpResponse = response as? HTTPURLResponse, (200...299).contains(httpResponse.statusCode) else {
                    self.errorMessage = "Login failed"
                    print("❌ Login failed, status: \((response as? HTTPURLResponse)?.statusCode ?? -1)")
                    return
                }
                
                if let jsonString = String(data: data, encoding: .utf8) {
                    print("📄 Login response: \(jsonString)")
                }
                
                do {
                    let authResponse = try JSONDecoder().decode(AuthResponse.self, from: data)
                    print("✅ Login successful, token received")
                    self.saveToken(authResponse.token)
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                        self.fetchUserProfile()
                    }
                } catch {
                    self.errorMessage = "Login failed: \(error.localizedDescription)"
                    print("❌ Login decode error: \(error)")
                }
            }
        }.resume()
    }

    func signup() {
        print("🚀 Starting signup for user: \(name)")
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
        request.httpBody = try? JSONSerialization.data(withJSONObject: body)

        URLSession.shared.dataTask(with: request) { data, response, error in
            DispatchQueue.main.async {
                self.isLoading = false
                if let error = error {
                    self.errorMessage = "Network error: \(error.localizedDescription)"
                    print("❌ Signup network error: \(error)")
                    return
                }
                
                guard let data = data, let httpResponse = response as? HTTPURLResponse, (200...299).contains(httpResponse.statusCode) else {
                    self.errorMessage = "Signup failed"
                    print("❌ Signup failed, status: \((response as? HTTPURLResponse)?.statusCode ?? -1)")
                    return
                }
                
                if let jsonString = String(data: data, encoding: .utf8) {
                    print("📄 Signup response: \(jsonString)")
                }
                
                do {
                    let authResponse = try JSONDecoder().decode(AuthResponse.self, from: data)
                    print("✅ Signup successful")
                    self.saveToken(authResponse.token)
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                        self.fetchUserProfile()
                    }
                } catch {
                    self.errorMessage = "Signup failed: \(error.localizedDescription)"
                    print("❌ Signup decode error: \(error)")
                }
            }
        }.resume()
    }

    func editProfile(completion: (() -> Void)? = nil) {
        print("🚀 Starting edit profile...")
        guard let token = UserDefaults.standard.string(forKey: "authToken") else {
            errorMessage = "Not authenticated"
            print("❌ No token for edit profile")
            completion?()
            return
        }

        guard let url = URL(string: "\(baseURL)/edit-profile") else {
            errorMessage = "Invalid URL"
            print("❌ Invalid edit profile URL")
            completion?()
            return
        }

        isLoading = true
        errorMessage = nil

        var request = URLRequest(url: url)
        request.httpMethod = "PUT"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        let boundary = "Boundary-\(UUID().uuidString)"
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")

        var data = Data()

        func appendFormField(name: String, value: String) {
            data.append("--\(boundary)\r\n".data(using: .utf8)!)
            data.append("Content-Disposition: form-data; name=\"\(name)\"\r\n\r\n".data(using: .utf8)!)
            data.append("\(value)\r\n".data(using: .utf8)!)
        }

        print("📝 Adding form fields:")
        print("  Name: \(name)")
        print("  Email: \(email)")
        print("  Location: \(location)")

        appendFormField(name: "name", value: name)
        appendFormField(name: "location", value: location)
        appendFormField(name: "email", value: email)

        if let image = selectedImage, let jpeg = image.jpegData(compressionQuality: 0.8) {
            print("🖼️ Adding profile image: \(jpeg.count) bytes")
            data.append("--\(boundary)\r\n".data(using: .utf8)!)
            data.append("Content-Disposition: form-data; name=\"profilePhoto\"; filename=\"profile-\(UUID().uuidString).jpg\"\r\n".data(using: .utf8)!)
            data.append("Content-Type: image/jpeg\r\n\r\n".data(using: .utf8)!)
            data.append(jpeg)
            data.append("\r\n".data(using: .utf8)!)
        } else {
            print("📷 No image selected")
        }

        data.append("--\(boundary)--\r\n".data(using: .utf8)!)
        request.httpBody = data

        URLSession.shared.dataTask(with: request) { respData, response, error in
            DispatchQueue.main.async {
                self.isLoading = false
                if let error = error {
                    self.errorMessage = "Network error: \(error.localizedDescription)"
                    print("❌ Edit profile network error: \(error)")
                    completion?()
                    return
                }
                
                guard let httpResponse = response as? HTTPURLResponse else {
                    self.errorMessage = "Invalid server response"
                    print("❌ Invalid response")
                    completion?()
                    return
                }
                
                print("📊 Edit profile response status: \(httpResponse.statusCode)")
                
                if let respData = respData, let jsonString = String(data: respData, encoding: .utf8) {
                    print("📄 Edit profile response: \(jsonString)")
                }
                
                if (200...299).contains(httpResponse.statusCode) {
                    do {
                        let editResponse = try JSONDecoder().decode(EditProfileResponse.self, from: respData ?? Data())
                        print("✅ Profile updated successfully")
                        self.name = editResponse.user.name
                        self.email = editResponse.user.email ?? ""
                        self.location = editResponse.user.location
                        self.profilePhoto = editResponse.user.profilePhoto
                        self.errorMessage = nil
                    } catch {
                        self.errorMessage = "Failed to parse response: \(error.localizedDescription)"
                        print("❌ Edit profile decode error: \(error)")
                    }
                } else {
                    self.errorMessage = "Server error: Status \(httpResponse.statusCode)"
                    print("❌ Server error: \(httpResponse.statusCode)")
                }
                completion?()
            }
        }.resume()
    }

    func checkAuthenticationStatus() {
        print("🔍 Checking authentication status...")
        if let token = UserDefaults.standard.string(forKey: "authToken") {
            print("✅ Token found: \(token.prefix(20))...")
            isAuthenticated = true
            fetchUserProfile()
        } else {
            print("❌ No token found")
            isAuthenticated = false
        }
    }

    func logout() {
        print("👋 Logging out user")
        UserDefaults.standard.removeObject(forKey: "authToken")
        isAuthenticated = false
        name = ""
        email = ""
        password = ""
        reenterPassword = nil
        location = ""
        profilePhoto = nil
        selectedImage = nil
    }
}
