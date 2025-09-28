import Foundation
import EventKit
import UserNotifications
import Combine

// Manages notifications, calendar events, and permissions for the app.
class NotificationManager: ObservableObject {
    static let shared = NotificationManager()
    
    @Published var notifications: [TripNotification] = []
    @Published var unreadCount: Int = 0
    @Published var pushNotificationEnabled: Bool = false
    @Published var calendarPermissionGranted: Bool = false
    private let eventStore = EKEventStore()
    private let calendarQueue = DispatchQueue(label: "com.yourapp.calendarQueue", qos: .userInitiated)
    
    private init() {
        loadNotifications()
        updatePushNotificationStatus()
        requestCalendarPermission { _ in }
    }
    
    
// Loads notifications from UserDefaults.
    func loadNotifications() {
        guard let data = UserDefaults.standard.data(forKey: "eventkit_trip_notifications"),
              let savedNotifications = try? JSONDecoder().decode([TripNotification].self, from: data) else {
            print("No notifications found in UserDefaults")
            self.notifications = []
            updateUnreadCount()
            return
        }
        DispatchQueue.main.async { [weak self] in
            self?.notifications = savedNotifications
            self?.updateUnreadCount()
        }
    }
    
// Adds a new notification and updates UserDefaults.
    func addNotification(_ notification: TripNotification) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.notifications.append(notification)
            self.saveNotifications()
            self.updateUnreadCount()
        }
    }
    
    // Marks a notification as read by ID.
    func markAsRead(_ id: UUID) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.notifications = self.notifications.map { notification in
                var updated = notification
                if notification.id == id {
                    updated.isRead = true
                }
                return updated
            }
            self.saveNotifications()
            self.updateUnreadCount()
        }
    }
    
 // Marks all notifications as read.
    func markAllAsRead() {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.notifications = self.notifications.map { notification in
                var updated = notification
                updated.isRead = true
                return updated
            }
            self.saveNotifications()
            self.updateUnreadCount()
        }
    }
    
    // Saves notifications to UserDefaults.
    private func saveNotifications() {
        do {
            let encoded = try JSONEncoder().encode(notifications)
            UserDefaults.standard.set(encoded, forKey: "eventkit_trip_notifications")
            print("Saved notifications successfully")
        } catch {
            print("Failed to save notifications: \(error)")
        }
    }
    
    // Updates the unread notification count.
    private func updateUnreadCount() {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.unreadCount = self.notifications.filter { !$0.isRead }.count
            print("Updated unreadCount: \(self.unreadCount)")
        }
    }
    
    // Requests push notification permission and calls the completion handler with the result.
    func requestPushNotificationPermission(completion: @escaping (Bool) -> Void) {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { [weak self] granted, error in
            guard let self = self else {
                completion(false)
                return
            }
            DispatchQueue.main.async {
                self.pushNotificationEnabled = granted
                if let error = error {
                    print("Push notification permission error: \(error.localizedDescription)")
                }
                completion(granted)
            }
        }
        updatePushNotificationStatus()
    }
    
    // Updates the push notification permission status.
    func updatePushNotificationStatus() {
        UNUserNotificationCenter.current().getNotificationSettings { [weak self] settings in
            guard let self = self else { return }
            DispatchQueue.main.async {
                self.pushNotificationEnabled = settings.authorizationStatus == .authorized
            }
        }
    }
    
    
    // Requests calendar access permission and calls the completion handler with the result.
    func requestCalendarPermission(completion: @escaping (Bool) -> Void) {
        calendarQueue.async { [weak self] in
            guard let self = self else {
                completion(false)
                return
            }
            if #available(iOS 17.0, *) {
                self.eventStore.requestFullAccessToEvents { granted, error in
                    DispatchQueue.main.async {
                        self.calendarPermissionGranted = granted
                        if let error = error {
                            print("Calendar permission error: \(error.localizedDescription)")
                        }
                        completion(granted)
                    }
                }
            } else {
                self.eventStore.requestAccess(to: .event) { granted, error in
                    DispatchQueue.main.async {
                        self.calendarPermissionGranted = granted
                        if let error = error {
                            print("Calendar permission error: \(error.localizedDescription)")
                        }
                        completion(granted)
                    }
                }
            }
        }
    }
    
    // Checks if calendar permission is granted.
    func hasCalendarPermission() -> Bool {
        if #available(iOS 17.0, *) {
            let status = EKEventStore.authorizationStatus(for: .event)
            return status == .fullAccess || status == .writeOnly
        } else {
            return EKEventStore.authorizationStatus(for: .event) == .authorized
        }
    }
    
    // Generates in-app notifications for upcoming trips.
    func generateUpcomingTripNotifications(for trips: [Trip]) {
        guard hasCalendarPermission() else {
            print("No calendar permission available")
            return
        }
        
        let now = Date()
        let calendar = Calendar.current
        
        // Store existing notification read states
        let existingReadStates = Dictionary(uniqueKeysWithValues: notifications.map { ($0.id, $0.isRead) })
        
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.notifications.removeAll { $0.type == .tripReminder }
            self.saveNotifications()
            self.updateUnreadCount()
        }
        
        for trip in trips {
            guard !trip.id.isEmpty, trip.startDate > now else {
                print("Skipping invalid trip ID or past trip: \(trip.id)")
                continue
            }
            
            let daysUntilTrip = calendar.dateComponents([.day], from: now, to: trip.startDate).day ?? 0
            
            var notificationTitle = ""
            var notificationMessage = ""
            
            switch daysUntilTrip {
            case 0:
                notificationTitle = "Trip Today: \(trip.destination)"
                notificationMessage = "Your trip '\(trip.tripName)' starts today! Have an amazing time!"
            case 1:
                notificationTitle = "Trip Tomorrow: \(trip.destination)"
                notificationMessage = "Your trip '\(trip.tripName)' starts tomorrow! Don't forget to pack."
            case 2...7:
                notificationTitle = "Upcoming Trip: \(trip.destination)"
                notificationMessage = "Your trip '\(trip.tripName)' starts in \(daysUntilTrip) days. Time to start planning!"
            case 8...30:
                notificationTitle = "Trip This Month: \(trip.destination)"
                notificationMessage = "Your trip '\(trip.tripName)' is coming up in \(daysUntilTrip) days."
            default:
                continue
            }
            
            let notificationId = UUID()
            let notification = TripNotification(
                id: notificationId,
                tripId: trip.id,
                title: notificationTitle,
                message: notificationMessage,
                timestamp: Date(),
                type: .tripReminder,
                isRead: existingReadStates[notificationId] ?? false
            )
            
            DispatchQueue.main.async { [weak self] in
                guard let self = self else { return }
                self.addNotification(notification)
            }
        }
    }
    
    // Schedules calendar events and push notifications for all trips.
    func scheduleAllTripNotifications(for trips: [Trip]) {
        guard hasCalendarPermission() else {
            print("No calendar permission available")
            return
        }
        
        calendarQueue.async { [weak self] in
            guard let self = self else { return }
            for trip in trips {
                self.scheduleTripNotifications(for: trip)
                if self.pushNotificationEnabled {
                    self.scheduleLocalPushNotifications(for: trip)
                }
            }
        }
    }
    
    // Cancels all notifications (calendar events and push notifications) for a specific trip.
    func cancelTripNotifications(for tripId: String) {
        guard !tripId.isEmpty else {
            print("Invalid trip ID for cancellation")
            return
        }
        
        calendarQueue.async { [weak self] in
            guard let self = self else { return }
            // Remove calendar events
            let predicate = self.eventStore.predicateForEvents(withStart: Date.distantPast, end: Date.distantFuture, calendars: nil)
            let events = self.eventStore.events(matching: predicate)
            for event in events where event.notes?.contains(tripId) ?? false {
                do {
                    try self.eventStore.remove(event, span: .thisEvent)
                    print("Removed calendar event for trip: \(tripId)")
                } catch {
                    print("Failed to remove calendar event for trip \(tripId): \(error)")
                }
            }
            
            // Remove in-app notifications
            DispatchQueue.main.async {
                self.notifications.removeAll { $0.tripId == tripId }
                self.saveNotifications()
                self.updateUnreadCount()
            }
            
            // Remove local push notifications
            UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [
                "trip-reminder-\(tripId)",
                "trip-starting-\(tripId)",
                "trip-completed-\(tripId)"
            ])
            print("Cancelled push notifications for trip: \(tripId)")
        }
    }
    
    /// Adds a trip to the calendar and schedules push notifications if enabled.
    func addTripToCalendarWithPushNotifications(trip: Trip, completion: @escaping (Bool) -> Void) {
        guard hasCalendarPermission() else {
            print("No calendar permission available")
            completion(false)
            return
        }
        
        guard !trip.id.isEmpty else {
            print("Invalid trip ID")
            completion(false)
            return
        }
        
        calendarQueue.async { [weak self] in
            guard let self = self else {
                completion(false)
                return
            }
            self.scheduleTripNotifications(for: trip)
            DispatchQueue.main.async {
                self.addTripCreatedNotification(for: trip)
                if self.pushNotificationEnabled {
                    self.scheduleLocalPushNotifications(for: trip)
                }
                completion(true)
            }
        }
    }
    
// Updates an existing calendar event for a trip.
    func updateTripEvent(trip: Trip, completion: @escaping (Bool) -> Void) {
        guard hasCalendarPermission() else {
            print("No calendar permission available")
            completion(false)
            return
        }
        guard !trip.id.isEmpty else {
            print("Invalid trip ID")
            completion(false)
            return
        }
        calendarQueue.async { [weak self] in
            guard let self = self else {
                completion(false)
                return
            }
            let predicate = self.eventStore.predicateForEvents(withStart: Date.distantPast, end: Date.distantFuture, calendars: nil)
            let events = self.eventStore.events(matching: predicate)
            if let event = events.first(where: { $0.notes?.contains(trip.id) ?? false }) {
                event.title = trip.tripName
                event.startDate = trip.startDate
                event.endDate = trip.endDate
                event.notes = "\(trip.planNote) | TripID: \(trip.id)"
                do {
                    try self.eventStore.save(event, span: .thisEvent)
                    print("Updated event for trip: \(trip.id)")
                    DispatchQueue.main.async {
                        completion(true)
                    }
                } catch {
                    print("Failed to update event: \(error)")
                    DispatchQueue.main.async {
                        completion(false)
                    }
                }
            } else {
                print("No event found for trip: \(trip.id)")
                DispatchQueue.main.async {
                    completion(false)
                }
            }
        }
    }
    
    // Schedules a calendar event for a single trip.
    func scheduleTripNotifications(for trip: Trip) {
        let event = EKEvent(eventStore: eventStore)
        event.title = trip.tripName
        event.startDate = trip.startDate
        event.endDate = trip.endDate
        event.notes = "\(trip.planNote) | TripID: \(trip.id)"
        event.calendar = eventStore.defaultCalendarForNewEvents
        
        do {
            try eventStore.save(event, span: .thisEvent)
            print("Successfully saved event for trip: \(trip.id)")
        } catch {
            print("Failed to save event: \(error)")
        }
    }
    
    // Schedules local push notifications for a single trip.
    private func scheduleLocalPushNotifications(for trip: Trip) {
        guard pushNotificationEnabled else {
            print("Push notifications not enabled")
            return
        }
        
        guard trip.startDate > Date() else {
            print("Cannot schedule notifications for past trips")
            return
        }
        
        let center = UNUserNotificationCenter.current()
        
        center.removePendingNotificationRequests(withIdentifiers: [
            "trip-reminder-\(trip.id)",
            "trip-starting-\(trip.id)",
            "trip-completed-\(trip.id)"
        ])
        
        if let reminderDate = Calendar.current.date(byAdding: .day, value: -1, to: trip.startDate),
           reminderDate > Date() {
            
            let content = UNMutableNotificationContent()
            content.title = "Trip Reminder"
            content.body = "Your trip to \(trip.destination) starts tomorrow!"
            content.sound = .default
            
            let trigger = UNCalendarNotificationTrigger(
                dateMatching: Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: reminderDate),
                repeats: false
            )
            
            let request = UNNotificationRequest(
                identifier: "trip-reminder-\(trip.id)",
                content: content,
                trigger: trigger
            )
            
            center.add(request) { error in
                if let error = error {
                    print("Failed to schedule reminder notification for trip \(trip.id): \(error)")
                } else {
                    print("Scheduled reminder notification for trip \(trip.id)")
                }
            }
        }
        
        if let startingSoonDate = Calendar.current.date(byAdding: .hour, value: -2, to: trip.startDate),
           startingSoonDate > Date() {
            
            let content = UNMutableNotificationContent()
            content.title = "Trip Starting Soon"
            content.body = "Your trip to \(trip.destination) starts in 2 hours!"
            content.sound = .default
            
            let trigger = UNCalendarNotificationTrigger(
                dateMatching: Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: startingSoonDate),
                repeats: false
            )
            
            let request = UNNotificationRequest(
                identifier: "trip-starting-\(trip.id)",
                content: content,
                trigger: trigger
            )
            
            center.add(request) { error in
                if let error = error {
                    print("Failed to schedule starting soon notification for trip \(trip.id): \(error)")
                } else {
                    print("Scheduled starting soon notification for trip \(trip.id)")
                }
            }
        }
    }
    
    // Adds an in-app notification for a newly created trip.
    private func addTripCreatedNotification(for trip: Trip) {
        let notification = TripNotification(
            id: UUID(),
            tripId: trip.id,
            title: "Trip Created",
            message: "Your trip '\(trip.tripName)' to \(trip.destination) has been created!",
            timestamp: Date(),
            type: .event,
            isRead: false
        )
        addNotification(notification)
    }
}
