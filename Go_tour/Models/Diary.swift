import Foundation

struct Diary: Codable, Identifiable, Equatable {
    let id: String
    let title: String
    let content: String
    let date: Date
    let location: String
    let photo: [String]
    let tripId: String?
    let userId: String
    let createdAt: Date?
    let updatedAt: Date?
    
    private enum CodingKeys: String, CodingKey {
        case id = "_id"
        case title, content, date, location, photo, tripId, userId, createdAt, updatedAt
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        if let idString = try? container.decode(String.self, forKey: .id) {
            self.id = idString
        } else if let idObject = try? container.decode([String: String].self, forKey: .id),
                  let oidString = idObject["$oid"] {
            self.id = oidString
        } else {
            throw DecodingError.dataCorruptedError(forKey: .id, in: container, debugDescription: "ID field is missing or invalid")
        }
        self.title = try container.decode(String.self, forKey: .title)
        self.content = try container.decode(String.self, forKey: .content)
        self.date = try container.decode(Date.self, forKey: .date)
        self.location = try container.decodeIfPresent(String.self, forKey: .location) ?? ""
        self.photo = try container.decodeIfPresent([String].self, forKey: .photo) ?? []
        self.tripId = try container.decodeIfPresent(String.self, forKey: .tripId)
        self.userId = try container.decode(String.self, forKey: .userId)
        self.createdAt = try container.decodeIfPresent(Date.self, forKey: .createdAt)
        self.updatedAt = try container.decodeIfPresent(Date.self, forKey: .updatedAt)
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(title, forKey: .title)
        try container.encode(content, forKey: .content)
        try container.encode(date, forKey: .date)
        try container.encode(location, forKey: .location)
        try container.encode(photo, forKey: .photo)
        try container.encodeIfPresent(tripId, forKey: .tripId)
        try container.encode(userId, forKey: .userId)
        try container.encodeIfPresent(createdAt, forKey: .createdAt)
        try container.encodeIfPresent(updatedAt, forKey: .updatedAt)
    }
    
    init(
        id: String = UUID().uuidString,
        title: String,
        content: String,
        date: Date = Date(),
        location: String = "",
        photo: [String] = [],
        tripId: String? = nil,
        userId: String = "preview_user",
        createdAt: Date? = Date(),
        updatedAt: Date? = Date()
    ) {
        self.id = id
        self.title = title
        self.content = content
        self.date = date
        self.location = location
        self.photo = photo
        self.tripId = tripId
        self.userId = userId
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
    
    static func == (lhs: Diary, rhs: Diary) -> Bool {
        return lhs.id == rhs.id &&
               lhs.title == rhs.title &&
               lhs.content == rhs.content &&
               lhs.date == rhs.date &&
               lhs.location == rhs.location &&
               lhs.photo == rhs.photo &&
               lhs.tripId == rhs.tripId
    }
}
