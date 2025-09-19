//
//  UserCredentials.swift
//  Go_tour
//
//  Created by Chathuri Maduka on 2025-08-18.
//


import Foundation

struct Trip: Codable, Identifiable, Equatable {
    let id: String
    let tripName: String
    let destination: String
    let startDate: Date
    let endDate: Date
    let planNote: String
    let userId: String?
    let createdAt: Date?
    let updatedAt: Date?

    private enum CodingKeys: String, CodingKey {
        case id = "_id"
        case tripName, destination, startDate, endDate, planNote, userId, createdAt, updatedAt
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
        self.tripName = try container.decode(String.self, forKey: .tripName)
        self.destination = try container.decode(String.self, forKey: .destination)
        self.startDate = try container.decode(Date.self, forKey: .startDate)
        self.endDate = try container.decode(Date.self, forKey: .endDate)
        self.planNote = try container.decodeIfPresent(String.self, forKey: .planNote) ?? ""
        self.userId = try container.decodeIfPresent(String.self, forKey: .userId)
        self.createdAt = try container.decodeIfPresent(Date.self, forKey: .createdAt)
        self.updatedAt = try container.decodeIfPresent(Date.self, forKey: .updatedAt)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(tripName, forKey: .tripName)
        try container.encode(destination, forKey: .destination)
        try container.encode(startDate, forKey: .startDate)
        try container.encode(endDate, forKey: .endDate)
        try container.encode(planNote, forKey: .planNote) // Corrected from .planName to .planNote
        try container.encodeIfPresent(userId, forKey: .userId)
        try container.encodeIfPresent(createdAt, forKey: .createdAt)
        try container.encodeIfPresent(updatedAt, forKey: .updatedAt)
    }

    static func == (lhs: Trip, rhs: Trip) -> Bool {
        return lhs.id == rhs.id &&
               lhs.tripName == rhs.tripName &&
               lhs.destination == rhs.destination &&
               lhs.startDate == rhs.startDate &&
               lhs.endDate == rhs.endDate &&
               lhs.planNote == rhs.planNote
    }
}
