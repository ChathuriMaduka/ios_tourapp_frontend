import SwiftUI
import EventKit
import UserNotifications

struct AddTripView: View {
    @Environment(\.presentationMode) var presentationMode
    @ObservedObject var viewModel: TripViewModel
    @State private var tripName = ""
    @State private var destination = ""
    @State private var startDate = Date()
    @State private var endDate = Date()
    @State private var planNote = ""
    @State private var saveToCalendar = false
    @State private var showingStartDatePicker = false
    @State private var showingEndDatePicker = false
    @State private var isSaving = false
    
    // Calendar and Notification-related state
    @State private var eventStore = EKEventStore()
    @State private var showingCalendarPermissionAlert = false
    @State private var calendarPermissionMessage = ""
    @State private var showingNotificationPermissionAlert = false
    @State private var notificationPermissionMessage = ""

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                HStack {
                    Button(action: {
                        presentationMode.wrappedValue.dismiss()
                    }) {
                        Image(systemName: "chevron.left")
                            .foregroundColor(.appDarkGray)
                            .font(.system(size: 18, weight: .medium))
                    }
                    
                    Spacer()
                    
                    Text("Add Trip")
                        .font(.appMainTitleBold)
                        .foregroundColor(.appBlack)
                    
                    Spacer()
                    
                    Image(systemName: "chevron.left")
                        .foregroundColor(.clear)
                        .font(.system(size: 18, weight: .medium))
                }
                .padding(.horizontal, 16)
                .padding(.top, 10)
                .padding(.bottom, 20)
                
                ScrollView {
                    VStack(spacing: 16) {
                        CustomTextField(
                            placeholder: "Trip Name",
                            text: $tripName
                        )
                        .focused($focusField, equals: .tripName) // Tie to focus state

                        CustomTextField(
                            placeholder: "Destination",
                            text: $destination
                        )
                        .focused($focusField, equals: .destination) // Tie to focus state

                        CustomDateField(
                            placeholder: "Start Date",
                            date: startDate,
                            showingPicker: $showingStartDatePicker
                        )
                        
                        CustomDateField(
                            placeholder: "End Date",
                            date: endDate,
                            showingPicker: $showingEndDatePicker
                        )
                        
                        CustomTextArea(
                            placeholder: "Any initial plan or note",
                            text: $planNote
                        )
                        .focused($focusField, equals: .planNote) // Tie to focus state

                        HStack {
                            Text("Save to Calendar")
                                .font(.appSecondaryTitleRegular)
                                .foregroundColor(.appBlack)
                            
                            Spacer()
                            
                            Toggle("", isOn: $saveToCalendar)
                                .toggleStyle(SwitchToggleStyle(tint: .appSignup))
                                .onChange(of: saveToCalendar) { oldValue, newValue in
                                    if newValue {
                                        requestCalendarPermission()
                                    }
                                }
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 8)
                        
                        if let error = viewModel.errorMessage {
                            Text(error)
                                .foregroundColor(.red)
                                .padding(.horizontal, 16)
                        }
                        
                        Spacer(minLength: 100)
                    }
                    .padding(.horizontal, 16)
                }
                
                Spacer()
            }
            .background(Color.appWhite)
            .navigationBarHidden(true)
        }
        .sheet(isPresented: $showingStartDatePicker) {
            DatePickerSheet(
                title: "Start Date",
                selectedDate: $startDate,
                isPresented: $showingStartDatePicker
            )
        }
        .sheet(isPresented: $showingEndDatePicker) {
            DatePickerSheet(
                title: "End Date",
                selectedDate: $endDate,
                isPresented: $showingEndDatePicker
            )
        }
        .alert("Calendar Access", isPresented: $showingCalendarPermissionAlert) {
            if calendarPermissionMessage.contains("Settings") {
                Button("Open Settings") {
                    openAppSettings()
                }
                Button("Cancel", role: .cancel) { }
            } else {
                Button("OK") { }
            }
        } message: {
            Text(calendarPermissionMessage)
        }
        .alert("Notification Access", isPresented: $showingNotificationPermissionAlert) {
            if notificationPermissionMessage.contains("Settings") {
                Button("Open Settings") {
                    openAppSettings()
                }
                Button("Cancel", role: .cancel) { }
            } else {
                Button("OK") { }
            }
        } message: {
            Text(notificationPermissionMessage)
        }
        .overlay(
            VStack {
                Spacer()
                Button(action: {
                    saveTrip()
                }) {
                    Text(isSaving ? "Saving..." : "Save Trip")
                        .font(.appButtonTitle)
                        .foregroundColor(.appWhite)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill((tripName.isEmpty || destination.isEmpty || isSaving) ? Color.appDarkGray : Color.appSignup)
                        )
                }
                .disabled(tripName.isEmpty || destination.isEmpty || isSaving)
                .padding(.horizontal, 16)
                .padding(.bottom, 32)
            }
        )
        .onAppear {
            print("AddTripView appeared - userId: \(String(describing: viewModel.userId)), token: \(viewModel.isTokenAvailable() ? "set" : "empty")")
            viewModel.errorMessage = nil
            requestNotificationPermission()
            // Optionally set initial focus
            focusField = .tripName // Focus on tripName by default
        }
    }

    // Focus state to manage which field is active
    @FocusState private var focusField: Field?

    // Enum for focus states
    enum Field: Hashable {
        case tripName
        case destination
        case planNote
    }

    private func openAppSettings() {
        if let settingsUrl = URL(string: UIApplication.openSettingsURLString) {
            if UIApplication.shared.canOpenURL(settingsUrl) {
                UIApplication.shared.open(settingsUrl)
            }
        }
    }
    
    private func requestCalendarPermission() {
        if #available(iOS 17.0, *) {
            switch EKEventStore.authorizationStatus(for: .event) {
            case .notDetermined:
                eventStore.requestFullAccessToEvents { granted, error in
                    DispatchQueue.main.async {
                        if granted {
                            self.calendarPermissionMessage = "Calendar access granted! Your trip will be saved to your calendar."
                        } else {
                            self.saveToCalendar = false
                            self.calendarPermissionMessage = "Calendar access denied. Please enable calendar access in Settings to save your trip to calendar."
                        }
                        self.showingCalendarPermissionAlert = true
                    }
                }
            case .denied, .restricted:
                saveToCalendar = false
                calendarPermissionMessage = "Calendar access is denied. Please go to Settings > Privacy & Security > Calendars to enable access."
                showingCalendarPermissionAlert = true
            case .fullAccess:
                // Calendar access already granted - no action needed
                break
            case .writeOnly:
                // Write-only access is sufficient for adding events
                break
            @unknown default:
                saveToCalendar = false
                calendarPermissionMessage = "Unable to access calendar. Please try again."
                showingCalendarPermissionAlert = true
            }
        } else {
            // Fallback for iOS versions before 17.0
            let status = EKEventStore.authorizationStatus(for: .event)
            switch status {
            case .notDetermined:
                eventStore.requestAccess(to: .event) { granted, error in
                    DispatchQueue.main.async {
                        if granted {
                            self.calendarPermissionMessage = "Calendar access granted! Your trip will be saved to your calendar."
                        } else {
                            self.saveToCalendar = false
                            self.calendarPermissionMessage = "Calendar access denied. Please enable calendar access in Settings to save your trip to calendar."
                        }
                        self.showingCalendarPermissionAlert = true
                    }
                }
            case .denied, .restricted:
                saveToCalendar = false
                calendarPermissionMessage = "Calendar access is denied. Please go to Settings > Privacy & Security > Calendars to enable access."
                showingCalendarPermissionAlert = true
            case .authorized:
                // Calendar access already granted - no action needed
                break
            case .fullAccess:
                // iOS 17.0+ case that might appear in older iOS versions due to compilation
                break
            case .writeOnly:
                // iOS 17.0+ case that might appear in older iOS versions due to compilation
                break
            @unknown default:
                saveToCalendar = false
                calendarPermissionMessage = "Unable to access calendar. Please try again."
                showingCalendarPermissionAlert = true
            }
        }
    }
    
    private func requestNotificationPermission() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { granted, error in
            DispatchQueue.main.async {
                if granted {
                    notificationPermissionMessage = "Notification access granted! You will receive trip reminders."
                } else if let error = error {
                    notificationPermissionMessage = "Notification access denied due to error: \(error.localizedDescription). Please enable notifications in Settings."
                } else {
                    notificationPermissionMessage = "Notification access denied. Please go to Settings > Notifications to enable access."
                }
                if !granted && !notificationPermissionMessage.isEmpty {
                    showingNotificationPermissionAlert = true
                }
            }
        }
    }
    
    private func scheduleTripNotification() {
        let content = UNMutableNotificationContent()
        content.title = "Trip Reminder"
        content.body = "Your trip to \(destination) starts tomorrow! Don't forget to check your itinerary."
        content.sound = UNNotificationSound.default

        let triggerDate = Calendar.current.date(byAdding: .day, value: -1, to: startDate)
        guard let triggerDate = triggerDate else { return }
        let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: triggerDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)

        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: trigger)

        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("Failed to schedule notification: \(error.localizedDescription)")
            } else {
                print("Notification scheduled successfully for \(destination)")
            }
        }
    }
    
    private func addToCalendar() -> Bool {
        if #available(iOS 17.0, *) {
            let status = EKEventStore.authorizationStatus(for: .event)
            guard status == .fullAccess || status == .writeOnly else {
                print("Calendar access not authorized - status: \(status)")
                return false
            }
        } else {
            guard EKEventStore.authorizationStatus(for: .event) == .authorized else {
                print("Calendar access not authorized")
                return false
            }
        }
        
        let event = EKEvent(eventStore: eventStore)
        event.title = "\(tripName) - \(destination)"
        event.startDate = startDate
        event.endDate = endDate
        event.notes = planNote.isEmpty ? "Trip to \(destination)" : planNote
        event.isAllDay = false
        event.calendar = eventStore.defaultCalendarForNewEvents
        
        if !destination.isEmpty {
            event.location = destination
        }
        
        let alarm = EKAlarm(relativeOffset: -86400) // 24 hours before
        event.addAlarm(alarm)
        
        do {
            try eventStore.save(event, span: .thisEvent)
            print("Calendar event created successfully")
            return true
        } catch {
            print("Failed to save event to calendar: \(error.localizedDescription)")
            return false
        }
    }
    
    private func saveTrip() {
        guard !tripName.isEmpty && !destination.isEmpty && !isSaving else {
            print("Save trip validation failed - tripName: '\(tripName)', destination: '\(destination)', isSaving: \(isSaving)")
            return
        }
        
        print("Starting trip save - tripName: '\(tripName)', destination: '\(destination)'")
        
        isSaving = true
        viewModel.errorMessage = nil
        
        viewModel.addTrip(
            tripName: tripName,
            destination: destination,
            startDate: startDate,
            endDate: endDate,
            planNote: planNote
        ) { success in
            DispatchQueue.main.async {
                isSaving = false
                if success {
                    print("Trip saved successfully")
                    
                    // Add to calendar if toggle is enabled and we have permission
                    if saveToCalendar {
                        let calendarSuccess = addToCalendar()
                        if calendarSuccess {
                            print("Trip also added to calendar")
                        } else {
                            print("Failed to add trip to calendar")
                        }
                    }
                    
                    // Schedule notification
                    scheduleTripNotification()
                    
                    presentationMode.wrappedValue.dismiss()
                } else {
                    print("Save failed with error: \(String(describing: viewModel.errorMessage))")
                }
            }
        }
    }
}

// FIXED Custom Components
struct CustomTextField: View {
    let placeholder: String
    @Binding var text: String
    
    var body: some View {
        TextField(placeholder, text: $text, prompt: Text(placeholder).foregroundColor(.appTextGray))
            .font(.appInputValueRegular)
            .foregroundColor(.appBlack)
            .padding(.horizontal, 16)
            .padding(.vertical, 16)
            .background(Color.appSignup.opacity(0.15))
            .cornerRadius(12)
            .textFieldStyle(PlainTextFieldStyle())
    }
}

struct CustomTextArea: View {
    let placeholder: String
    @Binding var text: String
    
    var body: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.appSignup.opacity(0.15))
                .frame(minHeight: 120)
            
            TextEditor(text: $text)
                .font(.appInputValueRegular)
                .foregroundColor(.appBlack)
                .padding(.horizontal, 12)
                .padding(.vertical, 12)
                .frame(minHeight: 120)
                .background(Color.clear)
                .scrollContentBackground(.hidden)
                .onTapGesture {
                    // Ensure focus by forcing a tap
                    UIApplication.shared.sendAction(#selector(UIResponder.becomeFirstResponder), to: nil, from: nil, for: nil)
                }
            
            if text.isEmpty {
                Text(placeholder)
                    .font(.appInputValueRegular)
                    .foregroundColor(.appTextGray)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 16)
                    .allowsHitTesting(false) // Prevent placeholder from blocking input
            }
        }
    }
}

struct CustomDateField: View {
    let placeholder: String
    let date: Date
    @Binding var showingPicker: Bool
    
    var body: some View {
        Button(action: {
            showingPicker = true
        }) {
            HStack {
                Text(formatDate(date))
                    .font(.appInputValueRegular)
                    .foregroundColor(.appBlack)
                
                Spacer()
                
                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.appDarkGray)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 16)
            .background(Color.appSignup.opacity(0.15))
            .cornerRadius(12)
        }
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}

struct DatePickerSheet: View {
    let title: String
    @Binding var selectedDate: Date
    @Binding var isPresented: Bool
    
    var body: some View {
        NavigationView {
            VStack {
                DatePicker(
                    "",
                    selection: $selectedDate,
                    displayedComponents: [.date, .hourAndMinute]
                )
                .datePickerStyle(WheelDatePickerStyle())
                .padding()
                
                Spacer()
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarItems(
                leading: Button("Cancel") {
                    isPresented = false
                },
                trailing: Button("Done") {
                    isPresented = false
                }
            )
        }
    }
}
