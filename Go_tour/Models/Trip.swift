import Foundation

struct Trip: Identifiable, Codable {
    let id: String
    let tripName: String
    let destination: String
    let startDate: Date
    let endDate: Date
    let planNote: String
    let userId: String
    let createdAt: Date
    let updatedAt: Date
    let version: Int?

    enum CodingKeys: String, CodingKey {
        case id = "_id"
        case tripName
        case destination
        case startDate
        case endDate
        case planNote
        case userId
        case createdAt
        case updatedAt
        case version = "__v"
    }
}
