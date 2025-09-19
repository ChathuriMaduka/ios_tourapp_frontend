import SwiftUI
import EventKit

struct AddTripView: View {
    @Environment(\.presentationMode) var presentationMode
    @ObservedObject var viewModel: TripViewModel
    @StateObject private var notificationManager = NotificationManager.shared
    @State private var tripName = ""
    @State private var destination = ""
    @State private var startDate = Date()
    @State private var endDate = Date()
    @State private var planNote = ""
    @State private var saveToCalendar = false
    @State private var enableNotifications = true
    @State private var showingStartDatePicker = false
    @State private var showingEndDatePicker = false
    @State private var isSaving = false
    

    @Environment(\.dismiss) private var dismiss     //navigation property
  
    @State private var eventStore = EKEventStore()
    @State private var showingCalendarPermissionAlert = false
    @State private var calendarPermissionMessage = ""

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                HStack {
                    Button(action: {
                
                        dismiss()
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
                        .focused($focusField, equals: .tripName)

                        CustomTextField(
                            placeholder: "Destination",
                            text: $destination
                        )
                        .focused($focusField, equals: .destination)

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
                        .focused($focusField, equals: .planNote)

                        // calendar toggle for main trip event
                        HStack {
                            Text("Save Trip to Calendar")
                                .font(.appSecondaryTitleRegular)
                                .foregroundColor(.appBlack)
                            
                            Spacer()
                            
                            Toggle("", isOn: $saveToCalendar)
                                .toggleStyle(SwitchToggleStyle(tint: .appSignup))
                                .onChange(of: saveToCalendar) { _, newValue in
                                    if newValue {
                                        requestCalendarPermission()
                                    }
                                }
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 8)
                        
                        // EventKit notification toggle
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Trip Reminder Notifications")
                                    .font(.appSecondaryTitleRegular)
                                    .foregroundColor(.appBlack)
                                
                                Text("Creates calendar events with alarms for trip reminders")
                                    .font(.system(size: 12))
                                    .foregroundColor(.appDarkGray)
                            }
                            
                            Spacer()
                            
                            Toggle("", isOn: $enableNotifications)
                                .toggleStyle(SwitchToggleStyle(tint: .appSignup))
                                .onChange(of: enableNotifications) { _, newValue in
                                    if newValue && !notificationManager.hasCalendarPermission() {
                                        requestCalendarPermission()
                                    }
                                }
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 8)
                        
                        // Permission status info
                        if enableNotifications {
                            HStack {
                                Image(systemName: notificationManager.hasCalendarPermission() ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                                    .foregroundColor(notificationManager.hasCalendarPermission() ? .green : .orange)
                                
                                Text(notificationManager.hasCalendarPermission() ? "Calendar access granted" : "Calendar access needed for notifications")
                                    .font(.system(size: 12))
                                    .foregroundColor(.appDarkGray)
                                
                                Spacer()
                                
                                if !notificationManager.hasCalendarPermission() {
                                    Button("Settings") {
                                        openAppSettings()
                                    }
                                    .font(.system(size: 12))
                                    .foregroundColor(.appSignup)
                                }
                            }
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(Color.appSignup.opacity(0.1))
                            .cornerRadius(8)
                            .padding(.horizontal, 16)
                        }
                        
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
        .alert("Calendar Access Required", isPresented: $showingCalendarPermissionAlert) {
            if calendarPermissionMessage.contains("Settings") {
                Button("Open Settings") {
                    openAppSettings()
                }
                Button("Cancel", role: .cancel) {
                    enableNotifications = false
                    saveToCalendar = false
                }
            } else {
                Button("OK") { }
            }
        } message: {
            Text(calendarPermissionMessage)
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
            focusField = .tripName
        }
    }

    //state focuisng
    @FocusState private var focusField: Field?

   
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
            let status = EKEventStore.authorizationStatus(for: .event)
            print("iOS 17+ Calendar status: \(status)")
            switch status {
            case .notDetermined:
                print("Requesting full access to calendar (iOS 17+)")
                eventStore.requestFullAccessToEvents { granted, error in
                    DispatchQueue.main.async {
                        if granted {
                            self.calendarPermissionMessage = "Calendar access granted! Notifications and events will be created."
                        } else {
                            self.enableNotifications = false
                            self.saveToCalendar = false
                            self.calendarPermissionMessage = "Calendar access is required for notifications. Please enable in Settings > Privacy & Security > Calendars."
                        }
                        self.showingCalendarPermissionAlert = true
                        print("Permission request completed with granted: \(granted)")
                    }
                }
            case .denied, .restricted:
                print("Calendar access denied or restricted (iOS 17+)")
                enableNotifications = false
                saveToCalendar = false
                calendarPermissionMessage = "Calendar access is denied. Please go to Settings > Privacy & Security > Calendars to enable access."
                showingCalendarPermissionAlert = true
            case .fullAccess:
                print("Calendar access already granted (fullAccess) (iOS 17+)")
                break
            case .writeOnly:
                print("Calendar access granted with writeOnly (iOS 17+)")
                break
            case .authorized:
                print("Calendar access already granted (authorized) (iOS 17+)")
                break
            @unknown default:
                print("Unknown calendar authorization status (iOS 17+)")
                enableNotifications = false
                saveToCalendar = false
                calendarPermissionMessage = "Unable to access calendar due to an unknown status. Please try again."
                showingCalendarPermissionAlert = true
            }
        } else {
            let status = EKEventStore.authorizationStatus(for: .event)
            print("Pre-iOS 17 Calendar status: \(status)")
            switch status {
            case .notDetermined:
                print("Requesting access to calendar (pre-iOS 17)")
                eventStore.requestAccess(to: .event) { granted, error in
                    DispatchQueue.main.async {
                        if granted {
                            self.calendarPermissionMessage = "Calendar access granted! Notifications and events will be created."
                        } else {
                            self.enableNotifications = false
                            self.saveToCalendar = false
                            self.calendarPermissionMessage = "Calendar access is required for notifications. Please enable in Settings."
                        }
                        self.showingCalendarPermissionAlert = true
                        print("Permission request completed with granted: \(granted)")
                    }
                }
            case .denied, .restricted:
                print("Calendar access denied or restricted (pre-iOS 17)")
                enableNotifications = false
                saveToCalendar = false
                calendarPermissionMessage = "Calendar access is denied. Please go to Settings > Privacy & Security > Calendars to enable access."
                showingCalendarPermissionAlert = true
            case .authorized:
                print("Calendar access already granted (authorized) (pre-iOS 17)")
                break
            case .fullAccess:
                print("Calendar access already granted (fullAccess) (pre-iOS 17)")
                break
            case .writeOnly:
                print("Calendar access granted with writeOnly (pre-iOS 17)")
                break
            @unknown default:
                print("Unknown calendar authorization status (pre-iOS 17)")
                enableNotifications = false
                saveToCalendar = false
                calendarPermissionMessage = "Unable to access calendar due to an unknown status. Please try again."
                showingCalendarPermissionAlert = true
            }
        }
    }
    
    private func addTripToMainCalendar() -> Bool {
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
        
        //add trip to clander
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
            print("Main trip event created successfully in default calendar")
            return true
        } catch {
            print("Failed to save trip event to calendar: \(error.localizedDescription)")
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
                    
                    // Add main trip event to default calendar if toggle is enabled
                    if saveToCalendar && notificationManager.hasCalendarPermission() {
                        let calendarSuccess = addTripToMainCalendar()
                        if calendarSuccess {
                            print("Trip also added to default calendar")
                        } else {
                            print("Failed to add trip to default calendar")
                        }
                    }
                    
                    
                    dismiss()
                } else {
                    print("Save failed with error: \(String(describing: viewModel.errorMessage))")
                }
            }
        }
    }
}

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
                    UIApplication.shared.sendAction(#selector(UIResponder.becomeFirstResponder), to: nil, from: nil, for: nil)
                }
            
            if text.isEmpty {
                Text(placeholder)
                    .font(.appInputValueRegular)
                    .foregroundColor(.appTextGray)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 16)
                    .allowsHitTesting(false)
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
