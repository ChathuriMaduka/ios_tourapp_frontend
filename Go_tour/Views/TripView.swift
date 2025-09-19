import SwiftUI

struct TripView: View {
    @StateObject private var authViewModel = AuthViewModel()
    @StateObject private var viewModel: TripViewModel
    @State private var searchText = ""
    @State private var isAddTripPresented = false
    @Environment(\.dismiss) var dismiss
    var onNavigateToHome: (() -> Void)? = nil

    init(onNavigateToHome: (() -> Void)? = nil) {
        let initialToken = UserDefaults.standard.string(forKey: "authToken") ?? ""
        _viewModel = StateObject(wrappedValue: TripViewModel(token: initialToken))
        self.onNavigateToHome = onNavigateToHome
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button(action: {
                    print("Back button tapped - navigating to home")
                    dismiss()
                    if let onNavigateToHome = onNavigateToHome {
                        onNavigateToHome()
                    } else {
                        NotificationCenter.default.post(name: NSNotification.Name("NavigateToHome"), object: nil)
                    }
                }) {
                    Image(systemName: "chevron.left")
                        .foregroundColor(.appDarkGray)
                        .font(.system(size: 18, weight: .medium))
                }
                
                Spacer()
                
                Text("My Trips")
                    .font(.appMainTitleBold)
                    .foregroundColor(.appBlack)
                
                Spacer()
                
                Image(systemName: "chevron.left")
                    .foregroundColor(.clear)
                    .font(.system(size: 18, weight: .medium))
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)

            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.appSignup)
                    .font(.system(size: 16))
                
                TextField("Search trips...", text: $searchText)
                    .font(.appInputValueRegular)
                    .foregroundColor(.appBlack)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(Color.appLightGray)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(Color.appSignup, lineWidth: 1)
            )
            .padding(.horizontal, 16)
            .padding(.top, 20)

            ScrollView {
                LazyVStack(spacing: 0) {
                    if viewModel.trips.isEmpty {
                        if let error = viewModel.errorMessage {
                            Text(error)
                                .foregroundColor(.red)
                                .padding(.top, 40)
                        } else {
                            Text("No trips available")
                                .foregroundColor(.appTextGray)
                                .font(.appInputValueRegular)
                                .padding(.top, 40)
                        }
                    } else {
                        ForEach(filteredTrips, id: \.0) { timeGroup, trips in
                            VStack(alignment: .leading, spacing: 0) {
                                HStack {
                                    Text(timeGroup)
                                        .font(.appMainTitleBold)
                                        .foregroundColor(.appBlack)
                                    Spacer()
                                }
                                .padding(.horizontal, 16)
                                .padding(.top, 24)
                                .padding(.bottom, 16)
                                
                                ForEach(trips) { trip in
                                    NavigationLink(destination: TripDetailView(viewModel: viewModel, trip: trip)) {
                                        TripItem(trip: trip)
                                    }
                                    .padding(.horizontal, 16)
                                    .padding(.bottom, 8)
                                }
                            }
                        }
                    }
                }
            }
            .padding(.top, 8)

            Spacer()
        }
        .background(Color.appWhite)
        .overlay(
            VStack {
                Spacer()
                HStack {
                    Spacer()
                    Button(action: {
                        isAddTripPresented = true
                        print("Add Trip Button Tapped, isAddTripPresented: \(isAddTripPresented)")
                    }) {
                        Image(systemName: "plus")
                            .font(.system(size: 24, weight: .medium))
                            .foregroundColor(.white)
                            .frame(width: 56, height: 56)
                            .background(Color.appSignup)
                            .clipShape(Circle())
                            .shadow(color: Color.black.opacity(0.15), radius: 8, x: 0, y: 4)
                    }
                    .padding(.trailing, 16)
                    .padding(.bottom, 100)
                }
            }
        )
        .sheet(isPresented: $isAddTripPresented) {
            AddTripView(viewModel: viewModel)
        }
        .onChange(of: isAddTripPresented) { _, isPresented in
            if !isPresented {
                print("AddTrip sheet dismissed - refreshing trips")
                DispatchQueue.main.async {
                    viewModel.fetchTrips()
                }
            }
        }
        .onChange(of: authViewModel.isAuthenticated) { _, authenticated in
            print("Authentication changed to: \(authenticated)")
            if authenticated, let token = UserDefaults.standard.string(forKey: "authToken") {
                viewModel.updateToken(newToken: token)
                viewModel.fetchTrips()
            }
        }
        .onAppear {
            print("TripView appeared, isAuthenticated: \(authViewModel.isAuthenticated), token: \(UserDefaults.standard.string(forKey: "authToken") ?? "nil")")
            if let savedToken = UserDefaults.standard.string(forKey: "authToken") {
                viewModel.updateToken(newToken: savedToken)
                viewModel.fetchTrips()
            } else if !authViewModel.isAuthenticated {
                authViewModel.login()
            }
        }
    }
    
    private var filteredTrips: [(String, [Trip])] {
        let tripsToShow = searchText.isEmpty ? groupedTrips : searchTrips()
        return tripsToShow
    }
    
    private func searchTrips() -> [(String, [Trip])] {
        let filtered = groupedTrips.compactMap { timeGroup, trips in
            let matchingTrips = trips.filter { trip in
                trip.tripName.localizedCaseInsensitiveContains(searchText) ||
                trip.planNote.localizedCaseInsensitiveContains(searchText)
            }
            return matchingTrips.isEmpty ? nil : (timeGroup, matchingTrips)
        }
        return filtered
    }
    
    private var groupedTrips: [(String, [Trip])] {
        let calendar = Calendar.current
        
        // Remove duplicates by filtering unique trip IDs
        var seenIds = Set<String>()
        let uniqueTrips = viewModel.trips.filter { trip in
            if seenIds.contains(trip.id) {
                return false
            } else {
                seenIds.insert(trip.id)
                return true
            }
        }
        
        let grouped = Dictionary(grouping: uniqueTrips) { trip in
            calendar.component(.hour, from: trip.startDate)
        }
        
        return grouped.map { hour, trips in
            let timeString = String(format: "%d:00 %@",
                                  hour == 0 ? 12 : (hour > 12 ? hour - 12 : hour),
                                  hour < 12 ? "AM" : "PM")
            return (timeString, trips.sorted { $0.startDate < $1.startDate })
        }.sorted { $0.0 < $1.0 }
    }
}

struct TripItem: View {
    let trip: Trip

    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.appSignup.opacity(0.2))
                    .frame(width: 40, height: 40)
                
                Image(systemName: trip.planNote.isEmpty ? "location.fill" : "fork.knife")
                    .foregroundColor(.appSignup)
                    .font(.system(size: 16, weight: .medium))
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(trip.tripName)
                    .font(.appSecondaryTitleSemibold)
                    .foregroundColor(.appBlack)
                
                Text(formatTimeRange(start: trip.startDate, end: trip.endDate))
                    .font(.appInputValueRegular)
                    .foregroundColor(.appTextGray)
            }
            
            Spacer()
        }
        .padding(.vertical, 4)
    }
    
    private func formatTimeRange(start: Date, end: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        return "\(formatter.string(from: start)) - \(formatter.string(from: end))"
    }
}

struct TabBar: View {
    var body: some View {
        HStack(spacing: 0) {
            TabBarItem(icon: "house.fill", title: "Home", isSelected: false)
            TabBarItem(icon: "magnifyingglass", title: "Explore", isSelected: false)
            TabBarItem(icon: "map.fill", title: "Map", isSelected: false)
            TabBarItem(icon: "suitcase.fill", title: "Trips", isSelected: true)
            TabBarItem(icon: "person.fill", title: "Profile", isSelected: false)
        }
        .padding(.vertical, 12)
        .background(Color.appWhite)
    }
}

struct TabBarItem: View {
    let icon: String
    let title: String
    let isSelected: Bool

    var body: some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.system(size: 20, weight: .medium))
                .foregroundColor(isSelected ? .appSignup : .appDarkGray)
            
            Text(title)
                .font(.appCaption)
                .foregroundColor(isSelected ? .appSignup : .appDarkGray)
        }
        .frame(maxWidth: .infinity)
    }
}
