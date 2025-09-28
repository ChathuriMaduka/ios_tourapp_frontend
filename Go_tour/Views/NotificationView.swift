import SwiftUI

struct NotificationView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var notificationManager = NotificationManager.shared
    @State private var selectedSegment = 0
    
    var body: some View {
        NavigationView {
            ZStack {
        
                Color.appBackgroundGray
                    .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    if !notificationManager.pushNotificationEnabled || !notificationManager.calendarPermissionGranted {
                        permissionWarningSection
                    }
                    
                    segmentedControlSection
        
                    contentSection
                }
            }
            .navigationTitle("Notifications")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(action: { dismiss() }) {
                        HStack(spacing: 4) {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 16, weight: .medium))
                            Text("Back")
                                .font(.body)
                        }
                        .foregroundColor(.appSignup)
                    }
                    .accessibilityLabel("Go back")
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    if hasUnreadNotifications {
                        Button("Mark All Read") {
                            markAllNotificationsAsRead()
                        }
                        .font(.body)
                        .fontWeight(.medium)
                        .foregroundColor(.appSignup)
                        .accessibilityLabel("Mark all notifications as read")
                    }
                }
            }
        }
        .onAppear {
            print("NotificationView appeared, notifications: \(notificationManager.notifications.count)")
        }
    }
    
    private var permissionWarningSection: some View {
        VStack(spacing: 16) {
            HStack(spacing: 12) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 20))
                    .foregroundColor(.appWarning)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("Permissions Required")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.appBlack)
                    
                    Text("Enable notifications and calendar access for the best experience")
                        .font(.system(size: 14))
                        .foregroundColor(.appTextGray)
                }
                
                Spacer()
            }
            
            Button("Open Settings") {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    UIApplication.shared.open(url)
                }
            }
            .font(.system(size: 16, weight: .semibold))
            .foregroundColor(.appWhite)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(Color.appSignup)
            .cornerRadius(12)
            .accessibilityLabel("Open device settings to enable permissions")
        }
        .padding(16)
        .background(Color.appWhite)
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
        .padding(.horizontal, 16)
        .padding(.bottom, 16)
    }

    private var segmentedControlSection: some View {
        VStack(spacing: 0) {
            Picker("Notification Filter", selection: $selectedSegment) {
                Text("Recent").tag(0)
                Text("Earlier").tag(1)
            }
            .pickerStyle(SegmentedPickerStyle())
            .padding(.horizontal, 16)
            .padding(.bottom, 16)
            .accessibilityLabel("Filter notifications by time period")
            
            HStack {
                Text(summaryText)
                    .font(.system(size: 14))
                    .foregroundColor(.appTextGray)
                
                Spacer()
                
                if !filteredNotifications.isEmpty {
                    Text("\(filteredNotifications.count) notification\(filteredNotifications.count == 1 ? "" : "s")")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.appDarkGray)
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 8)
        }
        .background(Color.appBackgroundGray)
    }
    
    private var contentSection: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                if filteredNotifications.isEmpty {
                    emptyStateView
                } else {
                    ForEach(Array(filteredNotifications.enumerated()), id: \.element.id) { index, notification in
                        NotificationRow(
                            notification: notification,
                            index: index + 1,
                            totalCount: filteredNotifications.count,
                            onMarkAsRead: {
                                notificationManager.markAsRead(notification.id)
                            }
                        )
                        
                        if index < filteredNotifications.count - 1 {
                            Divider()
                                .padding(.leading, 68)
                                .background(Color.appBorderGray)
                        }
                    }
                }
                
                Color.clear
                    .frame(height: 100)
                    .accessibilityHidden(true)
            }
        }
        .background(Color.appBackgroundGray)
        .refreshable {
            print("Refreshing notifications...")
        }
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 24) {
            ZStack {
                Circle()
                    .fill(Color.appSignup.opacity(0.1))
                    .frame(width: 80, height: 80)
                
                Image(systemName: selectedSegment == 0 ? "bell.badge.slash" : "clock.badge.checkmark")
                    .font(.system(size: 32))
                    .foregroundColor(.appSignup)
            }
            
            VStack(spacing: 8) {
                Text(selectedSegment == 0 ? "No Recent Notifications" : "No Earlier Notifications")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundColor(.appBlack)
                
                Text(selectedSegment == 0 ?
                     "You're all caught up with recent notifications!" :
                     "No older notifications to show.")
                    .font(.system(size: 16))
                    .foregroundColor(.appTextGray)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 60)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(selectedSegment == 0 ?
                           "No recent notifications. You're all caught up." :
                           "No earlier notifications to show.")
    }
    
    private func markAllNotificationsAsRead() {
        notificationManager.markAllAsRead()
    
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            UIAccessibility.post(notification: .announcement,
                               argument: "All notifications marked as read")
        }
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
    
    private var summaryText: String {
        return selectedSegment == 0 ? "Last 24 hours" : "Older than 24 hours"
    }
}

struct NotificationRow: View {
    let notification: TripNotification
    var index: Int = 0
    var totalCount: Int = 0
    let onMarkAsRead: () -> Void
    
    var body: some View {
        Button(action: {
            if !notification.isRead {
                onMarkAsRead()
                announceMarkAsRead()
            }
        }) {
            HStack(alignment: .top, spacing: 16) {
        
                ZStack {
                    Circle()
                        .fill(notification.isRead ? Color.appLightGray : Color.appSignup.opacity(0.1))
                        .frame(width: 40, height: 40)
                    
                    Image(systemName: getNotificationIcon())
                        .font(.system(size: 18, weight: .medium))
                        .foregroundColor(notification.isRead ? .appDarkGray : .appSignup)
                }
                
                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .top) {
                        Text(notification.title)
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.appBlack)
                            .multilineTextAlignment(.leading)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        
                        Text(notification.timeAgo)
                            .font(.system(size: 12))
                            .foregroundColor(.appDarkGray)
                            .flexibleWidth(false)
                    }
                    Text(notification.message)
                        .font(.system(size: 14))
                        .foregroundColor(.appTextGray)
                        .multilineTextAlignment(.leading)
                        .lineLimit(3)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    HStack {
                        Spacer()
                        
                        if !notification.isRead {
                            Text("New")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(.appWhite)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 4)
                                .background(Color.appSignup)
                                .cornerRadius(12)
                        } else {
                            Text("Read")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundColor(.appDarkGray)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 4)
                                .background(Color.appLightGray)
                                .cornerRadius(12)
                        }
                    }
                }
                
                if !notification.isRead {
                    Circle()
                        .fill(Color.appSignup)
                        .frame(width: 8, height: 8)
                        .padding(.top, 8)
                        .accessibilityHidden(true)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 16)
        }
        .buttonStyle(PlainButtonStyle())
        .background(
            notification.isRead
            ? Color.appWhite
            : Color.appSignup.opacity(0.05)
        )
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityDescription)
        .accessibilityHint(notification.isRead ?
                          "Notification already read" :
                          "Double tap to mark as read")
        .accessibilityAddTraits(.isButton)
    }
    
    private func getNotificationIcon() -> String {
    
        return "bell.fill"
    }
    
    private func announceMarkAsRead() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            UIAccessibility.post(notification: .announcement,
                               argument: "Notification marked as read")
        }
    }
    
    private var accessibilityDescription: String {
        let position = index > 0 && totalCount > 0 ? "Notification \(index) of \(totalCount). " : ""
        let status = notification.isRead ? "Read. " : "Unread. "
        let content = "\(notification.title). \(notification.message). "
        let time = "Received \(notification.timeAgo). "
        
        return "\(position)\(status)\(content)\(time)"
    }
}

private extension View {
    func flexibleWidth(_ flexible: Bool) -> some View {
        if flexible {
            return AnyView(self.frame(maxWidth: .infinity))
        } else {
            return AnyView(self)
        }
    }
}

#Preview {
    NotificationView()
}
