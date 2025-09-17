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
    let email: String?
    let location: String
    let profilePhoto: String?
}

// NEW: Response struct for getUserProfile endpoint
struct UserProfileResponse: Codable {
    let user: UserProfileData
}

struct UserProfileData: Codable {
    let name: String
    let email: String?
    let location: String
    let profilePhoto: String?
}
