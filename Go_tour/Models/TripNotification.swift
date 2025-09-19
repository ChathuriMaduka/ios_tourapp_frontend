//
//  TripNotification.swift
//  Go_tour
//
//  Created by Chathuri Maduka on 2025-08-18.
//

import Foundation

struct TripNotification: Codable, Identifiable, Equatable {
    let id: UUID
    let tripId: String
    let title: String
    let message: String
    let timestamp: Date
    let type: NotificationType
    var isRead: Bool
    
    enum NotificationType: String, Codable {
        case tripReminder
        case event
    }
}
