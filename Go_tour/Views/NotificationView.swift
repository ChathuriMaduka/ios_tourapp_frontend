import SwiftUI

struct NotificationView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var notificationManager = NotificationManager.shared
    @State private var selectedSegment = 0
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
               
                HStack(spacing: 0) {
                    Button(action: { selectedSegment = 0 }) {
                        Text("Recent")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(selectedSegment == 0 ? .white : .gray)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(
                                selectedSegment == 0
                                ? Color.appSignup
                                : Color.clear
                            )
                            .cornerRadius(20)
                    }
                    
                    Button(action: { selectedSegment = 1 }) {
                        Text("Earlier")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(selectedSegment == 1 ? .white : .gray)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(
                                selectedSegment == 1
                                ? Color.appSignup
                                : Color.clear
                            )
                            .cornerRadius(20)
                    }
                }
                .padding(.horizontal, 4)
                .padding(.vertical, 4)
                .background(Color.gray.opacity(0.1))
                .cornerRadius(24)
                .padding(.horizontal, 16)
                .padding(.bottom, 20)
                
                ScrollView {
                    LazyVStack(spacing: 16) {
                        NotificationList(notifications: filteredNotifications) { id in
                            NotificationManager.shared.markAsRead(id)
                        }
                        
                        if filteredNotifications.isEmpty {
                            VStack(spacing: 12) {
                                Image(systemName: "bell.slash")
                                    .font(.system(size: 48))
                                    .foregroundColor(.gray)
                                
                                Text("No notifications")
                                    .font(.system(size: 18, weight: .medium))
                                    .foregroundColor(.gray)
                            }
                            .padding(.top, 60)
                        }
                        
                        Spacer(minLength: 100)
                    }
                    .padding(.horizontal, 16)
                }
            }
            .navigationTitle("Notifications")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(action: { dismiss() }) {
                        Image(systemName: "chevron.left")
                            .foregroundColor(.appDarkGray)
                            .font(.system(size: 18, weight: .medium))
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    if hasUnreadNotifications {
                        Button("Mark All Read") {
                            markAllNotificationsAsRead()
                        }
                        .font(.system(size: 14))
                        .foregroundColor(.appSignup)
                    }
                }
            }
        }
    }
    
   
    private func markAllNotificationsAsRead() {
        NotificationManager.shared.markAllAsRead()
    }
    

    private var filteredNotifications: [TripNotification] {
        let cutoffDate = Calendar.current.date(byAdding: .day, value: -1, to: Date()) ?? Date()
        return getFilteredNotifications(cutoffDate: cutoffDate)
    }
    
    
    private func getFilteredNotifications(cutoffDate: Date) -> [TripNotification] {
        if selectedSegment == 0 {
            return notificationManager.notifications.filter { $0.timestamp >= cutoffDate }
        } else {
            return notificationManager.notifications.filter { $0.timestamp < cutoffDate }
        }
    }
    

    private var hasUnreadNotifications: Bool {
        !notificationManager.notifications.filter { !$0.isRead }.isEmpty
    }
}


struct NotificationList: View {
    let notifications: [TripNotification]
    let onMarkAsRead: (UUID) -> Void
    
    var body: some View {
        ForEach(notifications, id: \.id) { notification in
            NotificationCard(
                notification: notification,
                onMarkAsRead: { onMarkAsRead(notification.id) }
            )
        }
    }
}


struct NotificationCard: View {
    let notification: TripNotification
    let onMarkAsRead: () -> Void
    
    var body: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 8) {
                Text(notification.title)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.appBlack)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                
                Text(notification.message)
                    .font(.system(size: 14))
                    .foregroundColor(.gray)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                
                HStack {
                    Text(notification.timeAgo)
                        .font(.system(size: 12))
                        .foregroundColor(.gray.opacity(0.7))
                    
                    Spacer()
                    
                    Button("View More") {
                        onMarkAsRead()
                    }
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color.appSignup)
                    .cornerRadius(16)
                }
            }
            .padding(16)
            .frame(maxWidth: .infinity)
            .background(
                notification.isRead
                ? Color.white
                : Color.appSignup.opacity(0.05)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.appSignup.opacity(0.2), lineWidth: 1)
            )
            .cornerRadius(16)
        }
        .onTapGesture {
            if !notification.isRead {
                onMarkAsRead()
            }
        }
    }
}


extension TripNotification {
    var timeAgo: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .full
        return formatter.localizedString(for: timestamp, relativeTo: Date())
    }
}

#Preview {
    NotificationView()
}
