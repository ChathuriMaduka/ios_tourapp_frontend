import Foundation
import EventKit
import SwiftUI

class NotificationManager: ObservableObject {
    static let shared = NotificationManager()
    
    @Published var notifications: [TripNotification] = []
    @Published var unreadCount: Int = 0
    
    private let eventStore = EKEventStore()
    private var notificationCalendar: EKCalendar?
    
    private init() {
        loadNotifications()
        requestCalendarPermission()
    }
    
    private func requestCalendarPermission() {
        if #available(iOS 17.0, *) {
            switch EKEventStore.authorizationStatus(for: .event) {
            case .notDetermined:
                eventStore.requestFullAccessToEvents { [weak self] granted, error in
                    DispatchQueue.main.async {
                        if granted {
                            self?.createNotificationCalendar()
                            print("EventKit permission granted")
                        } else {
                            print("EventKit permission denied: \(error?.localizedDescription ?? "Unknown error")")
                        }
                    }
                }
            case .fullAccess, .writeOnly:
                createNotificationCalendar()
            default:
                print("EventKit permission restricted or denied")
            }
        } else {
            switch EKEventStore.authorizationStatus(for: .event) {
            case .notDetermined:
                eventStore.requestAccess(to: .event) { [weak self] granted, error in
                    DispatchQueue.main.async {
                        if granted {
                            self?.createNotificationCalendar()
                            print("EventKit permission granted")
                        } else {
                            print("EventKit permission denied: \(error?.localizedDescription ?? "Unknown error")")
                        }
                    }
                }
            case .authorized:
                createNotificationCalendar()
            default:
                print("EventKit permission restricted or denied")
            }
        }
    }
    
    private func createNotificationCalendar() {
        guard hasCalendarPermission() else {
            print("No calendar permission available")
            return
        }
        
        // Check if calendar already exists
        if let existingCalendar = getNotificationCalendar() {
            self.notificationCalendar = existingCalendar
            return
        }
        
        let calendar = EKCalendar(for: .event, eventStore: eventStore)
        calendar.title = "Trip Notifications"
        calendar.cgColor = UIColor.systemBlue.cgColor
        
        if let localSource = eventStore.sources.first(where: { $0.sourceType == .local }) {
            calendar.source = localSource
        } else if let defaultSource = eventStore.defaultCalendarForNewEvents?.source {
            calendar.source = defaultSource
        } else if let firstSource = eventStore.sources.first {
            calendar.source = firstSource
        } else {
            print("No calendar source available")
            return
        }
        
        do {
            try eventStore.saveCalendar(calendar, commit: true)
            self.notificationCalendar = calendar
            print("Created notification calendar successfully")
        } catch {
            print("Failed to create notification calendar: \(error.localizedDescription)")
        }
    }
    
    private func getNotificationCalendar() -> EKCalendar? {
        eventStore.calendars(for: .event).first { $0.title == "Trip Notifications" }
    }
    
    func generateUpcomingTripNotifications(for trips: [Trip]) {
        guard hasCalendarPermission() else {
            print("No calendar permission available")
            return
        }
        
        let now = Date()
        let calendar = Calendar.current
        
        // clear notification duplication
        DispatchQueue.main.async { [weak self] in
            self?.notifications.removeAll { $0.type == .tripReminder }
            self?.saveNotifications()
            self?.updateUnreadCount()
        }
        
        for trip in trips {
            guard trip.startDate > now else { continue }
            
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
            
            let notification = TripNotification(
                id: UUID(),
                tripId: trip.id,
                title: notificationTitle,
                message: notificationMessage,
                timestamp: Date(),
                type: .tripReminder,
                isRead: false
            )
            
            DispatchQueue.main.async { [weak self] in
                self?.addNotification(notification)
            }
        }
    }
    
    func addTripCreatedNotification(for trip: Trip) {
        let notification = TripNotification(
            id: UUID(),
            tripId: trip.id,
            title: "Trip Added: \(trip.destination)",
            message: "Your trip '\(trip.tripName)' has been successfully added to your itinerary.",
            timestamp: Date(),
            type: .event,
            isRead: false
        )
        
        DispatchQueue.main.async { [weak self] in
            self?.addNotification(notification)
        }
    }
    
    func scheduleAllTripNotifications(for trips: [Trip]) {
        guard hasCalendarPermission() else {
            print("No calendar permission available")
            return
        }
        
        cancelAllTripNotifications()
        
        for trip in trips {
            scheduleTripNotifications(for: trip)
        }
    }
    
    func scheduleTripNotifications(for trip: Trip) {
        guard hasCalendarPermission(), let calendar = getNotificationCalendar() else {
            print("No calendar permission or calendar not available")
            return
        }
        
        safeScheduleTripStartReminderEvent(for: trip, in: calendar)
        safeSchedulePreTripReminderEvent(for: trip, in: calendar)
        safeScheduleTripCompletionEvent(for: trip, in: calendar)
    }
    
    private func safeScheduleTripStartReminderEvent(for trip: Trip, in calendar: EKCalendar) {
        guard let reminderDate = Calendar.current.date(byAdding: .day, value: -1, to: trip.startDate) else {
            print("Failed to calculate reminder date for trip start")
            return
        }
        
        var components = Calendar.current.dateComponents([.year, .month, .day], from: reminderDate)
        components.hour = 9
        components.minute = 0
        
        guard let eventDate = Calendar.current.date(from: components) else {
            print("Failed to create event date for trip start")
            return
        }
        
        do {
            let event = EKEvent(eventStore: eventStore)
            event.title = "Trip Reminder: \(trip.destination)"
            event.notes = "Your trip '\(trip.tripName)' to \(trip.destination) starts tomorrow! Don't forget to check your itinerary."
            event.startDate = eventDate
            event.endDate = eventDate.addingTimeInterval(3600)
            event.calendar = calendar
            event.isAllDay = false
            
            let alarm1 = EKAlarm(relativeOffset: 0)
            let alarm2 = EKAlarm(relativeOffset: -1800)
            event.addAlarm(alarm1)
            event.addAlarm(alarm2)
            
            let safeTripId = trip.id.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? trip.id
            event.url = URL(string: "gotour://trip-start-\(safeTripId)")
            
            try eventStore.save(event, span: .thisEvent, commit: true)
            print("Created trip start reminder event for \(trip.destination)")
            
            let notification = TripNotification(
                id: UUID(),
                tripId: trip.id,
                title: "Your trip to \(trip.destination) starts tomorrow!",
                message: "Don't forget to check your itinerary.",
                timestamp: eventDate,
                type: .tripReminder,
                isRead: false
            )
            DispatchQueue.main.async { [weak self] in
                self?.addNotification(notification)
            }
        } catch {
            print("Failed to create trip start reminder event: \(error.localizedDescription)")
        }
    }
    
    private func safeSchedulePreTripReminderEvent(for trip: Trip, in calendar: EKCalendar) {
        guard let reminderDate = Calendar.current.date(byAdding: .hour, value: -2, to: trip.startDate),
              reminderDate > Date() else {
            print("Invalid pre-trip reminder date for \(trip.destination)")
            return
        }
        
        do {
            let event = EKEvent(eventStore: eventStore)
            event.title = "Trip Starting Soon: \(trip.destination)"
            event.notes = "Your trip '\(trip.tripName)' to \(trip.destination) starts in 2 hours. Safe travels!"
            event.startDate = reminderDate
            event.endDate = reminderDate.addingTimeInterval(1800)
            event.calendar = calendar
            event.isAllDay = false
            
            let alarm = EKAlarm(relativeOffset: 0)
            event.addAlarm(alarm)
            
            let safeTripId = trip.id.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? trip.id
            event.url = URL(string: "gotour://trip-reminder-\(safeTripId)")
            
            try eventStore.save(event, span: .thisEvent, commit: true)
            print("Created pre-trip reminder event for \(trip.destination)")
        } catch {
            print("Failed to create pre-trip reminder event: \(error.localizedDescription)")
        }
    }
    
    private func safeScheduleTripCompletionEvent(for trip: Trip, in calendar: EKCalendar) {
        guard let completionDate = Calendar.current.date(byAdding: .hour, value: 2, to: trip.endDate) else {
            print("Failed to calculate completion date for trip")
            return
        }
        
        do {
            let event = EKEvent(eventStore: eventStore)
            event.title = "Trip Completed: \(trip.destination)"
            event.notes = "Hope you had an amazing time in \(trip.destination)! Share your memories and plan your next adventure."
            event.startDate = completionDate
            event.endDate = completionDate.addingTimeInterval(1800)
            event.calendar = calendar
            event.isAllDay = false
            
            let alarm = EKAlarm(relativeOffset: 0)
            event.addAlarm(alarm)
            
            let safeTripId = trip.id.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? trip.id
            event.url = URL(string: "gotour://trip-completion-\(safeTripId)")
            
            try eventStore.save(event, span: .thisEvent, commit: true)
            print("Created trip completion event for \(trip.destination)")
        } catch {
            print("Failed to create trip completion event: \(error.localizedDescription)")
        }
    }
    
    func cancelTripNotifications(for tripId: String) {
        guard hasCalendarPermission(), let calendar = getNotificationCalendar() else {
            print("No calendar permission or calendar not available")
            return
        }
        
        let startDate = Date().addingTimeInterval(-86400 * 30) // 30 days ago
        let endDate = Date().addingTimeInterval(86400 * 365)   // 1 year ahead
        
        let predicate = eventStore.predicateForEvents(
            withStart: startDate,
            end: endDate,
            calendars: [calendar]
        )
        
        let events = eventStore.events(matching: predicate)
        let safeTripId = tripId.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? tripId
        let tripEvents = events.filter { event in
            event.url?.absoluteString.contains(safeTripId) ?? false
        }
        
        for event in tripEvents {
            do {
                try eventStore.remove(event, span: .thisEvent, commit: true)
                print("Removed notification event for trip \(tripId)")
            } catch {
                print("Failed to remove notification event: \(error.localizedDescription)")
            }
        }
        
        DispatchQueue.main.async { [weak self] in
            self?.notifications.removeAll { $0.tripId == tripId }
            self?.saveNotifications()
            self?.updateUnreadCount()
        }
    }
    
    private func cancelAllTripNotifications() {
        guard hasCalendarPermission(), let calendar = getNotificationCalendar() else {
            print("No calendar permission or calendar not available")
            return
        }
        
        let startDate = Date().addingTimeInterval(-86400 * 30) // 30 days ago
        let endDate = Date().addingTimeInterval(86400 * 365)   // 1 year ahead
        
        let predicate = eventStore.predicateForEvents(
            withStart: startDate,
            end: endDate,
            calendars: [calendar]
        )
        
        let events = eventStore.events(matching: predicate)
        
        for event in events {
            do {
                try eventStore.remove(event, span: .thisEvent, commit: true)
            } catch {
                print("Failed to remove event: \(error.localizedDescription)")
            }
        }
        
        DispatchQueue.main.async { [weak self] in
            self?.notifications.removeAll()
            self?.saveNotifications()
            self?.updateUnreadCount()
        }
    }
    
    func addNotification(_ notification: TripNotification) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.notifications.insert(notification, at: 0)
            self.saveNotifications()
            self.updateUnreadCount()
        }
    }
    
    func markAsRead(_ notificationId: UUID) {
        DispatchQueue.main.async { [weak self] in
            guard let self = self, let index = self.notifications.firstIndex(where: { $0.id == notificationId }) else { return }
            self.notifications[index].isRead = true
            self.saveNotifications()
            self.updateUnreadCount()
        }
    }
    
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
    
    private func updateUnreadCount() {
        DispatchQueue.main.async { [weak self] in
            guard let self = self else { return }
            self.unreadCount = self.notifications.filter { !$0.isRead }.count
        }
    }
    
    private func saveNotifications() {
        do {
            let encoded = try JSONEncoder().encode(notifications)
            UserDefaults.standard.set(encoded, forKey: "eventkit_trip_notifications")
        } catch {
            print("Failed to save notifications: \(error.localizedDescription)")
        }
    }
    
    private func loadNotifications() {
        guard let data = UserDefaults.standard.data(forKey: "eventkit_trip_notifications") else { return }
        do {
            let decoded = try JSONDecoder().decode([TripNotification].self, from: data)
            DispatchQueue.main.async { [weak self] in
                self?.notifications = decoded
                self?.updateUnreadCount()
            }
        } catch {
            print("Failed to load notifications: \(error.localizedDescription)")
        }
    }
    
    func hasCalendarPermission() -> Bool {
        if #available(iOS 17.0, *) {
            let status = EKEventStore.authorizationStatus(for: .event)
            return status == .fullAccess || status == .writeOnly
        } else {
            return EKEventStore.authorizationStatus(for: .event) == .authorized
        }
    }
}
