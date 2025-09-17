//
//  Notification.swift
//  Go_tour
//
//  Created by Chathuri Maduka on 2025-08-25.
//

import Foundation

struct Notification: Identifiable {
    let id = UUID()
    let title: String
    let message: String
    let timeAgo: String
    let action: String
}
