import Foundation

struct AuthResponse: Codable {
    let token: String
}

struct EditProfileResponse: Codable {
    let message: String
    let user: UserProfile
}

struct UserProfile: Codable {
    let name: String
    let location: String
    let profilePhoto: String?
}
