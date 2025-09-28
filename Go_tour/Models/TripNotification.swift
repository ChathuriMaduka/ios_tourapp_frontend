import Foundation

struct TripNotification: Identifiable, Codable {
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
    
    var timeAgo: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .full
        return formatter.localizedString(for: timestamp, relativeTo: Date())
    }
}
