import SwiftUI

struct TripView: View {

    @StateObject private var authViewModel = AuthViewModel()
    @StateObject private var viewModel: TripViewModel
    @State private var searchText = ""
    @State private var isAddTripPresented = false
    @State private var editingTrip: Trip?
    @State private var showingDeleteAlert = false
    @State private var tripToDelete: Trip?
    @Environment(\.dismiss) var dismiss
    
    var onNavigateToHome: (() -> Void)? = nil
    
    init(onNavigateToHome: (() -> Void)? = nil) {
        let initialToken = UserDefaults.standard.string(forKey: "authToken") ?? ""
        _viewModel = StateObject(wrappedValue: TripViewModel(token: initialToken))
        self.onNavigateToHome = onNavigateToHome
    }

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                VStack(spacing: 0) {
                    HStack {
                        Image(systemName: "magnifyingglass")
                            .foregroundColor(.appSignup)
                            .font(.system(size: 16, weight: .medium))
                        
                        TextField("Search", text: $searchText)
                            .font(.system(size: 17))
                            .foregroundColor(.primary)
                            .submitLabel(.search)
                        
                        if !searchText.isEmpty {
                            Button(action: {
                                searchText = ""
                            }) {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundColor(.gray)
                                    .font(.system(size: 16))
                            }
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background(Color(.systemGray6))
                    .cornerRadius(10)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                }
                .background(Color(.systemBackground))
            
                if viewModel.trips.isEmpty {
                    
                    VStack(spacing: 16) {
                        Spacer()
                        
                        Image(systemName: "suitcase")
                            .font(.system(size: 64, weight: .light))
                            .foregroundColor(.appSignup)
                        
                        VStack(spacing: 8) {
                            Text("No Trips Yet")
                                .font(.title2)
                                .fontWeight(.semibold)
                                .foregroundColor(.primary)
                            
                            if let error = viewModel.errorMessage {
                                Text(error)
                                    .font(.subheadline)
                                    .foregroundColor(.appError)
                                    .multilineTextAlignment(.center)
                            } else {
                                Text("Start planning your next adventure by adding your first trip.")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                    .multilineTextAlignment(.center)
                            }
                        }
                        .padding(.horizontal, 32)
                        
                        Button(action: {
                            isAddTripPresented = true
                        }) {
                            HStack(spacing: 8) {
                                Image(systemName: "plus.circle.fill")
                                    .font(.system(size: 16, weight: .medium))
                                Text("Add Your First Trip")
                                    .fontWeight(.medium)
                            }
                            .foregroundColor(.white)
                            .padding(.horizontal, 24)
                            .padding(.vertical, 12)
                            .background(Color.appSignup)
                            .cornerRadius(25)
                        }
                        
                        Spacer()
                    }
                } else {
                
                    List {
                        ForEach(filteredTrips, id: \.0) { timeGroup, trips in
                            Section {
                                ForEach(trips) { trip in
                                    NavigationLink(destination: TripDetailView(trip: trip, viewModel: viewModel)) {
                                        TripRowView(trip: trip)
                                    }
                                    .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                        Button(role: .destructive) {
                                            deleteTrip(trip)
                                        } label: {
                                            Label("Delete", systemImage: "trash")
                                        }
                                        
                                        Button {
                                            editTrip(trip)
                                        } label: {
                                            Label("Edit", systemImage: "pencil")
                                        }
                                        .tint(.appSignup)
                                    }
                                }
                                .onDelete { indexSet in
                                    deleteTrips(at: indexSet, in: trips)
                                }
                            } header: {
                                Text(timeGroup)
                                    .font(.subheadline)
                                    .fontWeight(.semibold)
                                    .foregroundColor(.appSignup)
                                    .textCase(.none)
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                    .refreshable {
                        await refreshTrips()
                    }
                }
            }
            .navigationTitle("My Trips")
            .navigationBarTitleDisplayMode(.large)
            .navigationBarBackButtonHidden(true)
            .toolbar {
               
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        isAddTripPresented = true
                    }) {
                        Image(systemName: "plus")
                            .font(.system(size: 18, weight: .medium))
                            .foregroundColor(.appSignup)
                    }
                }
            }
        }
        .navigationViewStyle(.stack)
        .sheet(isPresented: $isAddTripPresented) {
            AddTripView(viewModel: viewModel)
        }
        .sheet(item: $editingTrip) { trip in
            EditTripView(trip: trip, viewModel: viewModel)
        }
        .alert("Delete Trip", isPresented: $showingDeleteAlert) {
            Button("Cancel", role: .cancel) {
                tripToDelete = nil
            }
            Button("Delete", role: .destructive) {
                if let trip = tripToDelete {
                    performDelete(trip)
                }
            }
        } message: {
            if let trip = tripToDelete {
                Text("Are you sure you want to delete '\(trip.tripName)'? This action cannot be undone.")
            }
        }
        .onChange(of: isAddTripPresented) { oldValue, newValue in
            if !newValue {
                print("AddTrip sheet dismissed - refreshing trips")
                Task {
                    await refreshTrips()
                }
            }
        }
        .onChange(of: authViewModel.isAuthenticated) { oldValue, newValue in
            print("Authentication changed to: \(newValue)")
            if newValue, let token = UserDefaults.standard.string(forKey: "authToken") {
                viewModel.updateToken(newToken: token)
                Task {
                    await refreshTrips()
                }
            }
        }
        .onAppear {
            print("TripView appeared, isAuthenticated: \(authViewModel.isAuthenticated), token: \(UserDefaults.standard.string(forKey: "authToken") ?? "nil")")
            if let savedToken = UserDefaults.standard.string(forKey: "authToken") {
                viewModel.updateToken(newToken: savedToken)
                Task {
                    await refreshTrips()
                }
            } else if !authViewModel.isAuthenticated {
                authViewModel.login()
            }
        }
    }
    
    private var filteredTrips: [(String, [Trip])] {
        searchText.isEmpty ? groupedTrips : searchTrips()
    }
    
    private var groupedTrips: [(String, [Trip])] {
        let calendar = Calendar.current
        let dateFormatter = DateFormatter()
        dateFormatter.dateStyle = .medium
        dateFormatter.timeStyle = .none
        
        let uniqueTrips = Array(Dictionary(grouping: viewModel.trips, by: \.id).values.compactMap(\.first))
        
        let grouped = Dictionary(grouping: uniqueTrips) { trip in
            calendar.startOfDay(for: trip.startDate)
        }
        
        return grouped
            .sorted { $0.key < $1.key }
            .map { date, trips in
                let dateString = dateFormatter.string(from: date)
                return (dateString, trips.sorted { $0.startDate < $1.startDate })
            }
    }

    private func searchTrips() -> [(String, [Trip])] {
        return groupedTrips.compactMap { timeGroup, trips in
            let matchingTrips = trips.filter { trip in
                trip.tripName.localizedCaseInsensitiveContains(searchText) ||
                trip.destination.localizedCaseInsensitiveContains(searchText) ||
                trip.planNote.localizedCaseInsensitiveContains(searchText)
            }
            return matchingTrips.isEmpty ? nil : (timeGroup, matchingTrips)
        }
    }
    
    private func editTrip(_ trip: Trip) {
        editingTrip = trip
    }
    
    private func deleteTrip(_ trip: Trip) {
        tripToDelete = trip
        showingDeleteAlert = true
    }
    
    private func deleteTrips(at offsets: IndexSet, in trips: [Trip]) {
        for index in offsets {
            if index < trips.count {
                deleteTrip(trips[index])
                return
            }
        }
    }
    
    private func performDelete(_ trip: Trip) {
        guard !trip.id.isEmpty else {
            print("Invalid trip ID for deletion")
            tripToDelete = nil
            return
        }
        
        let impactFeedback = UIImpactFeedbackGenerator(style: .medium)
        impactFeedback.impactOccurred()
        
        viewModel.deleteTrip(tripId: trip.id) { success in
            DispatchQueue.main.async {
                self.tripToDelete = nil
                
                if success {
                    let successFeedback = UINotificationFeedbackGenerator()
                    successFeedback.notificationOccurred(.success)
                    print("Trip deleted successfully: \(trip.tripName)")
                } else {
                    let errorFeedback = UINotificationFeedbackGenerator()
                    errorFeedback.notificationOccurred(.error)
                    print("Failed to delete trip: \(viewModel.errorMessage ?? "Unknown error")")
                }
            }
        }
    }
    
    @MainActor
    private func refreshTrips() async {
        viewModel.fetchTrips()
        try? await Task.sleep(nanoseconds: 500_000_000)
    }
}

struct TripRowView: View {
    let trip: Trip
    
    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(Color.appSignup.opacity(0.1))
                    .frame(width: 44, height: 44)
                
                Image(systemName: trip.planNote.isEmpty ? "location.fill" : "location.knife")
                    .foregroundColor(.appSignup)
                    .font(.system(size: 18, weight: .medium))
            }
         
            VStack(alignment: .leading, spacing: 4) {
                Text(trip.tripName)
                    .font(.headline)
                    .fontWeight(.medium)
                    .foregroundColor(.primary)
                    .lineLimit(1)
                
                Text(formatTimeRange(start: trip.startDate, end: trip.endDate))
                    .font(.subheadline)
                    .foregroundColor(.appSignup)
                
                if !trip.planNote.isEmpty {
                    Text(trip.planNote)
                        .font(.caption)
                        .foregroundColor(.appTextGray)
                        .lineLimit(2)
                        .padding(.top, 2)
                }
            }
            
            Spacer()
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }
    
    private func formatTimeRange(start: Date, end: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        return "\(formatter.string(from: start)) - \(formatter.string(from: end))"
    }
}

struct TripDetailView: View {
    let trip: Trip
    @ObservedObject var viewModel: TripViewModel
    @State private var showingEditSheet = false
    @State private var showingDeleteAlert = false
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 12) {
                    Text(trip.tripName)
                        .font(.largeTitle)
                        .fontWeight(.bold)
                        .foregroundColor(.primary)
                    
                    HStack(spacing: 8) {
                        Image(systemName: "location.fill")
                            .foregroundColor(.appSignup)
                            .font(.system(size: 16))
                        Text(trip.destination)
                            .font(.title2)
                            .fontWeight(.medium)
                            .foregroundColor(.appSignup)
                    }
                }
     
                VStack(alignment: .leading, spacing: 16) {
                    Text("Trip Details")
                        .font(.headline)
                        .fontWeight(.semibold)
                        .foregroundColor(.primary)
                    
                    VStack(spacing: 12) {
                        TripDetailRow(
                            icon: "calendar.badge.plus",
                            title: "Start Date",
                            value: formatDateTime(trip.startDate),
                            iconColor: .appSignup
                        )
                        
                        TripDetailRow(
                            icon: "calendar.badge.minus",
                            title: "End Date",
                            value: formatDateTime(trip.endDate),
                            iconColor: .appSignup
                        )
                        
                        TripDetailRow(
                            icon: "clock.fill",
                            title: "Duration",
                            value: calculateDuration(from: trip.startDate, to: trip.endDate),
                            iconColor: .appSignup
                        )
                    }
                }
                if !trip.planNote.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Notes")
                            .font(.headline)
                            .fontWeight(.semibold)
                            .foregroundColor(.primary)
                        
                        Text(trip.planNote)
                            .font(.body)
                            .foregroundColor(.secondary)
                            .padding()
                            .background(Color(.systemGray6))
                            .cornerRadius(12)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(Color(.systemGray4), lineWidth: 0.5)
                            )
                    }
                }
                
                Spacer(minLength: 100)
            }
            .padding()
        }
        .navigationTitle("Trip Details")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button(action: { showingEditSheet = true }) {
                        Label("Edit Trip", systemImage: "pencil")
                    }
                    
                    Button(role: .destructive, action: { showingDeleteAlert = true }) {
                        Label("Delete Trip", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .foregroundColor(.appSignup)
                }
            }
        }
        .sheet(isPresented: $showingEditSheet) {
            EditTripView(trip: trip, viewModel: viewModel)
        }
        .alert("Delete Trip", isPresented: $showingDeleteAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Delete", role: .destructive) {
                deleteTrip()
            }
        } message: {
            Text("Are you sure you want to delete '\(trip.tripName)'? This action cannot be undone.")
        }
    }
    
    private func formatDateTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .full
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
    
    private func calculateDuration(from startDate: Date, to endDate: Date) -> String {
        let calendar = Calendar.current
        let components = calendar.dateComponents([.day, .hour], from: startDate, to: endDate)
        
        let days = components.day ?? 0
        let hours = components.hour ?? 0
        
        if days > 0 {
            return days == 1 ? "1 day" : "\(days) days"
        } else if hours > 0 {
            return hours == 1 ? "1 hour" : "\(hours) hours"
        } else {
            return "Less than 1 hour"
        }
    }
    
    private func deleteTrip() {
        let impactFeedback = UIImpactFeedbackGenerator(style: .medium)
        impactFeedback.impactOccurred()
    
        viewModel.deleteTrip(tripId: trip.id) { success in
            DispatchQueue.main.async {
                if success {
                    let successFeedback = UINotificationFeedbackGenerator()
                    successFeedback.notificationOccurred(.success)
                    dismiss()
                } else {
                    let errorFeedback = UINotificationFeedbackGenerator()
                    errorFeedback.notificationOccurred(.error)
                    print("Failed to delete trip: \(viewModel.errorMessage ?? "Unknown error")")
                }
            }
        }
    }
}

struct TripDetailRow: View {
    let icon: String
    let title: String
    let value: String
    let iconColor: Color
    
    var body: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(iconColor.opacity(0.1))
                    .frame(width: 40, height: 40)
                
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .medium))
                    .foregroundColor(iconColor)
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundColor(.primary)
                
                Text(value)
                    .font(.body)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
        }
        .padding(.vertical, 4)
    }
}

struct EditTripView: View {
    @State private var tripName: String
    @State private var destination: String
    @State private var startDate: Date
    @State private var endDate: Date
    @State private var planNote: String
    @State private var isSaving = false
    
    let originalTrip: Trip
    @ObservedObject var viewModel: TripViewModel
    @Environment(\.dismiss) private var dismiss
    @FocusState private var focusedField: EditTripField?
    
    enum EditTripField: Hashable {
        case tripName
        case destination
        case planNote
    }
    
    init(trip: Trip, viewModel: TripViewModel) {
        self.originalTrip = trip
        self.viewModel = viewModel
        self._tripName = State(initialValue: trip.tripName)
        self._destination = State(initialValue: trip.destination)
        self._startDate = State(initialValue: trip.startDate)
        self._endDate = State(initialValue: trip.endDate)
        self._planNote = State(initialValue: trip.planNote)
    }
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Trip Details") {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Trip Name")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        
                        TextField("Enter trip name", text: $tripName)
                            .focused($focusedField, equals: .tripName)
                            .textFieldStyle(.plain)
                            .font(.body)
                    }
                    .padding(.vertical, 4)
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Destination")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        
                        TextField("Where are you going?", text: $destination)
                            .focused($focusedField, equals: .destination)
                            .textFieldStyle(.plain)
                            .font(.body)
                    }
                    .padding(.vertical, 4)
                }
                
                Section("Dates") {
                    DatePicker(
                        "Start Date",
                        selection: $startDate,
                        displayedComponents: [.date, .hourAndMinute]
                    )
                    .datePickerStyle(.compact)
                    
                    DatePicker(
                        "End Date",
                        selection: $endDate,
                        in: startDate...,
                        displayedComponents: [.date, .hourAndMinute]
                    )
                    .datePickerStyle(.compact)
                }
                
                Section("Notes") {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Plan Notes (Optional)")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        
                        ZStack(alignment: .topLeading) {
                            if planNote.isEmpty {
                                Text("Add your travel notes...")
                                    .foregroundColor(Color(.tertiaryLabel))
                                    .padding(.horizontal, 4)
                                    .padding(.vertical, 8)
                            }
                            
                            TextEditor(text: $planNote)
                                .focused($focusedField, equals: .planNote)
                                .frame(minHeight: 80)
                                .scrollContentBackground(.hidden)
                        }
                    }
                    .padding(.vertical, 4)
                }
            }
            .navigationTitle("Edit Trip")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .foregroundColor(.appSignup)
                }
                
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        saveChanges()
                    } label: {
                        if isSaving {
                            HStack(spacing: 6) {
                                ProgressView()
                                    .scaleEffect(0.8)
                                Text("Saving...")
                            }
                        } else {
                            Text("Save")
                                .fontWeight(.semibold)
                        }
                    }
                    .disabled(tripName.isEmpty || destination.isEmpty || isSaving || !hasChanges)
                    .foregroundColor(shouldDisableSave ? .secondary : .appSignup)
                }
            }
            .onChange(of: startDate) { _, newStartDate in
                if endDate <= newStartDate {
                    endDate = Calendar.current.date(byAdding: .hour, value: 2, to: newStartDate) ?? newStartDate
                }
            }
        }
    }
    
    private var hasChanges: Bool {
        tripName != originalTrip.tripName ||
        destination != originalTrip.destination ||
        startDate != originalTrip.startDate ||
        endDate != originalTrip.endDate ||
        planNote != originalTrip.planNote
    }
    
    private var shouldDisableSave: Bool {
        tripName.isEmpty || destination.isEmpty || isSaving || !hasChanges
    }
    
    private func saveChanges() {
        guard !tripName.isEmpty && !destination.isEmpty && !isSaving && hasChanges else { return }
        
        isSaving = true
  
        let impactFeedback = UIImpactFeedbackGenerator(style: .medium)
        impactFeedback.impactOccurred()

        let tripInput = TripInput(
            tripName: tripName,
            destination: destination,
            startDate: startDate,
            endDate: endDate,
            planNote: planNote
        )

        viewModel.updateTrip(tripId: originalTrip.id, trip: tripInput) { success in
            DispatchQueue.main.async {
                isSaving = false
                
                if success {
     
                    let successFeedback = UINotificationFeedbackGenerator()
                    successFeedback.notificationOccurred(.success)
                    dismiss()
                } else {
                    let errorFeedback = UINotificationFeedbackGenerator()
                    errorFeedback.notificationOccurred(.error)
                    print("Failed to update trip: \(viewModel.errorMessage ?? "Unknown error")")
                }
            }
        }
    }
}
