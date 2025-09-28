import SwiftUI
import EventKit

struct AddTripView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var viewModel: TripViewModel
    @StateObject private var notificationManager = NotificationManager.shared
    @State private var tripName = ""
    @State private var destination = ""
    @State private var startDate = Date()
    @State private var endDate = Date()
    @State private var planNote = ""
    @State private var saveToCalendar = false
    @State private var enableNotifications = true
    @State private var isSaving = false
    @State private var showingPermissionAlert = false
    @State private var permissionAlertMessage = ""
    @FocusState private var focusField: Field?

    var body: some View {
        NavigationStack {
            Form {
                Section("Trip Details") {
                    tripNameField
                    destinationField
                }
                .listRowBackground(Color.appWhite)
                Section("When") {
                    dateSection
                }
                .listRowBackground(Color.appWhite)
                Section("Notes") {
                    notesField
                }
                .listRowBackground(Color.appWhite)
    
                Section("Options") {
                    calendarToggle
                    notificationsToggle
                }
                .listRowBackground(Color.appWhite)
                
                if saveToCalendar || enableNotifications {
                    permissionsSection
                }
  
                if let error = viewModel.errorMessage {
                    errorSection(error: error)
                }
            }
            .background(Color.appBackgroundGray)
            .scrollContentBackground(.hidden)
            .navigationTitle("New Trip")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .font(.body)
                    .foregroundColor(.appTextGray)
                }
                
                ToolbarItem(placement: .topBarTrailing) {
                    saveButton
                }
            }
            .alert("Permissions Required", isPresented: $showingPermissionAlert) {
                Button("Open Settings") {
                    openAppSettings()
                }
                .foregroundColor(.appSignup)
                
                Button("Cancel", role: .cancel) {
                    if permissionAlertMessage.contains("Calendar") {
                        saveToCalendar = false
                    } else {
                        enableNotifications = false
                    }
                }
                .foregroundColor(.appTextGray)
            } message: {
                Text(permissionAlertMessage)
                    .foregroundColor(.appTextGray)
            }
            .onAppear {
                print("AddTripView appeared")
                viewModel.errorMessage = nil
                endDate = Calendar.current.date(byAdding: .day, value: 1, to: startDate) ?? startDate
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                    focusField = .tripName
                }
            }
            .onChange(of: startDate) { _, newStartDate in
                if endDate <= newStartDate {
                    endDate = Calendar.current.date(byAdding: .day, value: 1, to: newStartDate) ?? newStartDate
                }
            }
            .interactiveDismissDisabled(isSaving)
        }
    }
    
    private var tripNameField: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Trip Name")
                .font(.subheadline)
                .foregroundColor(.appTextGray)
            
            TextField("Enter trip name", text: $tripName)
                .focused($focusField, equals: .tripName)
                .textFieldStyle(.plain)
                .font(.body)
                .foregroundColor(.appBlack)
        }
        .padding(.vertical, 4)
    }
    
    private var destinationField: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Destination")
                .font(.subheadline)
                .foregroundColor(.appTextGray)
            
            TextField("Where are you going?", text: $destination)
                .focused($focusField, equals: .destination)
                .textFieldStyle(.plain)
                .font(.body)
                .foregroundColor(.appBlack)
        }
        .padding(.vertical, 4)
    }
    
    private var dateSection: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Departure")
                        .font(.subheadline)
                        .foregroundColor(.appSignup)
                        .fontWeight(.medium)
                    
                    DatePicker(
                        "",
                        selection: $startDate,
                        displayedComponents: [.date, .hourAndMinute]
                    )
                    .datePickerStyle(.compact)
                    .labelsHidden()
                    .tint(.appSignup)
                }
                
                Spacer()
            }
            
            Divider()
                .background(Color.appBorderGray)
            
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Return")
                        .font(.subheadline)
                        .foregroundColor(.appSignup)
                        .fontWeight(.medium)
                    
                    DatePicker(
                        "",
                        selection: $endDate,
                        in: startDate...,
                        displayedComponents: [.date, .hourAndMinute]
                    )
                    .datePickerStyle(.compact)
                    .labelsHidden()
                    .tint(.appSignup)
                }
                
                Spacer()
            }
        }
        .padding(.vertical, 8)
    }
    
    private var notesField: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Plan Notes (Optional)")
                .font(.subheadline)
                .foregroundColor(.appTextGray)
            
            ZStack(alignment: .topLeading) {
                if planNote.isEmpty {
                    Text("Jot down any initial thoughts or plans...")
                        .foregroundColor(.appDarkGray)
                        .padding(.horizontal, 4)
                        .padding(.vertical, 8)
                }
                
                TextEditor(text: $planNote)
                    .focused($focusField, equals: .planNote)
                    .frame(minHeight: 80)
                    .scrollContentBackground(.hidden)
                    .foregroundColor(.appBlack)
            }
            .background(Color.appLightGray)
            .cornerRadius(8)
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(Color.appBorderGray, lineWidth: 1)
            )
        }
        .padding(.vertical, 4)
    }
    
    private var calendarToggle: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 8) {
                    Image(systemName: "calendar.badge.plus")
                        .foregroundColor(.appSignup)
                        .font(.system(size: 16))
                    Text("Add to Calendar")
                        .font(.body)
                        .foregroundColor(.appBlack)
                        .fontWeight(.medium)
                }
                Text("Create calendar event with reminder")
                    .font(.caption)
                    .foregroundColor(.appTextGray)
            }
            
            Spacer()
            
            Toggle("", isOn: $saveToCalendar)
                .labelsHidden()
                .tint(.appSignup)
                .onChange(of: saveToCalendar) { _, newValue in
                    if newValue && !notificationManager.hasCalendarPermission() {
                        requestCalendarPermission()
                    }
                }
        }
        .padding(.vertical, 6)
    }
    
    private var notificationsToggle: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 8) {
                    Image(systemName: "bell.badge")
                        .foregroundColor(.appSignup)
                        .font(.system(size: 16))
                    Text("Trip Reminders")
                        .font(.body)
                        .foregroundColor(.appBlack)
                        .fontWeight(.medium)
                }
                Text("Get notified before your trip")
                    .font(.caption)
                    .foregroundColor(.appTextGray)
            }
            
            Spacer()
            
            Toggle("", isOn: $enableNotifications)
                .labelsHidden()
                .tint(.appSignup)
                .onChange(of: enableNotifications) { _, newValue in
                    if newValue && !notificationManager.pushNotificationEnabled {
                        requestNotificationPermission()
                    }
                }
        }
        .padding(.vertical, 6)
    }
    
    private var permissionsSection: some View {
        Section(header: Text("Permissions").foregroundColor(.appSignup)) {
            VStack(spacing: 16) {
                // Calendar Permission Status
                if saveToCalendar {
                    HStack(spacing: 12) {
                        Image(systemName: notificationManager.hasCalendarPermission() ?
                              "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                            .font(.system(size: 18))
                            .foregroundColor(notificationManager.hasCalendarPermission() ?
                                             .appSuccess : .appWarning)
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Calendar Access")
                                .font(.subheadline)
                                .fontWeight(.semibold)
                                .foregroundColor(.appBlack)
                            Text(notificationManager.hasCalendarPermission() ?
                                 "Granted" : "Required for calendar events")
                                .font(.caption)
                                .foregroundColor(.appTextGray)
                        }
                        
                        Spacer()
                        
                        if !notificationManager.hasCalendarPermission() {
                            Button("Enable") {
                                requestCalendarPermission()
                            }
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundColor(.appSignup)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Color.appSignup.opacity(0.1))
                            .cornerRadius(12)
                        }
                    }
                }
                
                // Notification Permission Status
                if enableNotifications {
                    HStack(spacing: 12) {
                        Image(systemName: notificationManager.pushNotificationEnabled ?
                              "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                            .font(.system(size: 18))
                            .foregroundColor(notificationManager.pushNotificationEnabled ?
                                             .appSuccess : .appWarning)
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Push Notifications")
                                .font(.subheadline)
                                .fontWeight(.semibold)
                                .foregroundColor(.appBlack)
                            Text(notificationManager.pushNotificationEnabled ?
                                 "Enabled" : "Required for trip reminders")
                                .font(.caption)
                                .foregroundColor(.appTextGray)
                        }
                        
                        Spacer()
                        
                        if !notificationManager.pushNotificationEnabled {
                            Button("Enable") {
                                requestNotificationPermission()
                            }
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundColor(.appSignup)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Color.appSignup.opacity(0.1))
                            .cornerRadius(12)
                        }
                    }
                }
            }
            .padding(.vertical, 8)
        }
        .listRowBackground(Color.appLightGray.opacity(0.3))
    }
    
    private func errorSection(error: String) -> some View {
        Section {
            HStack(spacing: 12) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 18))
                    .foregroundColor(.appError)
                
                Text(error)
                    .font(.subheadline)
                    .foregroundColor(.appError)
                    .fixedSize(horizontal: false, vertical: true)
                
                Spacer()
            }
            .padding(.vertical, 8)
        }
        .listRowBackground(Color.appError.opacity(0.1))
    }
    
    private var saveButton: some View {
        Button {
            saveTrip()
        } label: {
            if isSaving {
                HStack(spacing: 6) {
                    ProgressView()
                        .scaleEffect(0.8)
                        .tint(.appWhite)
                    Text("Saving...")
                        .foregroundColor(.appWhite)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(Color.appSignup.opacity(0.7))
                .cornerRadius(20)
            } else {
                Text("Save")
                    .fontWeight(.semibold)
                    .foregroundColor(.appSignup)
            }
        }
        .disabled(tripName.isEmpty || destination.isEmpty || isSaving)
    }
    
    enum Field: Hashable {
        case tripName
        case destination
        case planNote
    }
    // Opens the app's settings in the iOS Settings app.
    private func openAppSettings() {
        guard let settingsUrl = URL(string: UIApplication.openSettingsURLString),
              UIApplication.shared.canOpenURL(settingsUrl) else {
            print("Failed to open app settings")
            return
        }
        UIApplication.shared.open(settingsUrl)
    }
    
    // Requests calendar permission and shows an alert if not granted.
    private func requestCalendarPermission() {
        notificationManager.requestCalendarPermission { granted in
            DispatchQueue.main.async {
                if !granted {
                    permissionAlertMessage = "Calendar access is required for creating events. Please enable in Settings > Privacy & Security > Calendars."
                    showingPermissionAlert = true
                }
            }
        }
    }
    
    // Requests push notification permission and shows an alert if not granted.
    private func requestNotificationPermission() {
        notificationManager.requestPushNotificationPermission { granted in
            DispatchQueue.main.async {
                if !granted {
                    permissionAlertMessage = "Push notifications are required for trip reminders. Please enable in Settings > Notifications."
                    showingPermissionAlert = true
                }
            }
        }
    }
    
// Saves the trip to the backend and schedules notifications if enabled.
    private func saveTrip() {
        guard !tripName.isEmpty, !destination.isEmpty, !isSaving else {
            print("Save trip validation failed: tripName='\(tripName)', destination='\(destination)', isSaving=\(isSaving)")
            viewModel.errorMessage = "Trip name and destination are required"
            return
        }
        
        guard endDate >= startDate else {
            print("Invalid date range: startDate=\(startDate), endDate=\(endDate)")
            viewModel.errorMessage = "Return date must be on or after departure date"
            return
        }
        
        print("Starting trip save - tripName: '\(tripName)', destination: '\(destination)'")
        
        isSaving = true
        viewModel.errorMessage = nil
        
        let impactFeedback = UIImpactFeedbackGenerator(style: .medium)
        impactFeedback.impactOccurred()
        
        viewModel.addTrip(
            tripName: tripName,
            destination: destination,
            startDate: startDate,
            endDate: endDate,
            planNote: planNote
        ) { success, newTrip in
            DispatchQueue.main.async {
                isSaving = false
                if success, let savedTrip = newTrip {
                    print("Trip saved successfully, ID: \(savedTrip.id)")
                    
                    let successFeedback = UINotificationFeedbackGenerator()
                    successFeedback.notificationOccurred(.success)
                    
                    if (saveToCalendar || enableNotifications) && notificationManager.hasCalendarPermission() {
                        notificationManager.addTripToCalendarWithPushNotifications(trip: savedTrip) { notificationSuccess in
                            if notificationSuccess {
                                print("Trip added to calendar with push notifications")
                            } else {
                                print("Failed to add trip to calendar/notifications")
                                viewModel.errorMessage = "Failed to schedule calendar events or notifications"
                            }
                        }
                    } else if saveToCalendar || enableNotifications {
                        print("Calendar/notification permissions not granted")
                        viewModel.errorMessage = "Calendar or notification permissions not granted"
                    }
                    
                    dismiss()
                } else {
                    print("Save failed with error: \(String(describing: viewModel.errorMessage))")
                    
                    let errorFeedback = UINotificationFeedbackGenerator()
                    errorFeedback.notificationOccurred(.error)
                }
            }
        }
    }
}
