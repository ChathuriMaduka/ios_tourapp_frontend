//
//  NotificationViewModel.swift
//  Go_tour
//
//  Created by Chathuri Maduka on 2025-08-25.
//

import SwiftUI

class NotificationViewModel: ObservableObject {
    @Published var notifications: [Notification] = [
        Notification(title: "Your trip to Colombo starts tomorrow!", message: "Don't forget to check your itinerary.", timeAgo: "2 hours ago", action: "View More"),
        Notification(title: "Special Art Festival this weekend!", message: "Don't miss the annual cultural fair.", timeAgo: "6 hours ago", action: "View More")
    ]
    
    @Published var selectedTab: String = "Recent"
    
    func addNotification(title: String, message: String, timeAgo: String, action: String) {
        let newNotification = Notification(title: title, message: message, timeAgo: timeAgo, action: action)
        notifications.insert(newNotification, at: 0)
    }
}
