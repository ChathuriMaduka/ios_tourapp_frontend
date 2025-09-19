import SwiftUI
import CoreSpotlight
import MapKit


enum NavigationDestination: Hashable {
    case map
    case place(PlaceModel)
    case faceIDView
    case suggestedPlacesView
}

struct HomeView: View {
    @EnvironmentObject var viewModel: AuthViewModel
    @StateObject private var placesManager = PlacesDataManager()
    @StateObject private var tripViewModel: TripViewModel
    @StateObject private var eventKitManager = NotificationManager.shared
    @State private var searchText = ""
    @State private var showingNotifications = false
    @State private var isSearching = false
    @State private var searchResults: [PlaceModel] = []
    @State private var showingSuggestedPlaces = false
    @Binding var selectedTab: Int
    @Binding var navigationPath: NavigationPath
    
    @State private var selectedPlaceForDetail: PlaceModel?
    @State private var isShowingPlaceDetail = false
    
    init(selectedTab: Binding<Int>, navigationPath: Binding<NavigationPath>) {
        self._selectedTab = selectedTab
        self._navigationPath = navigationPath
        let token = UserDefaults.standard.string(forKey: "authToken") ?? ""
        self._tripViewModel = StateObject(wrappedValue: TripViewModel(token: token))
    }
    
    var body: some View {
        ZStack {
           
            if !isShowingPlaceDetail && !showingSuggestedPlaces {
                ZStack {
                    Color.appBackgroundGray
                        .ignoresSafeArea()
                    
                    VStack(spacing: 0) {
                        headerSection
                        mainContentSection
                    }
                }
            }
            
          
            if isShowingPlaceDetail, let place = selectedPlaceForDetail {
                AttractionDetailViewOverlay(
                    place: place,
                    tripViewModel: tripViewModel,
                    isPresented: $isShowingPlaceDetail
                )
                .environmentObject(viewModel)
                .transition(.move(edge: .trailing))
                .zIndex(1)
            }
            
            
            if showingSuggestedPlaces {
                SuggestedPlacesFullScreen(
                    isPresented: $showingSuggestedPlaces,
                    selectedTab: $selectedTab,
                    navigationPath: $navigationPath,
                    onPlaceSelected: { place in
                        showingSuggestedPlaces = false
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                            showPlaceDetail(place)
                        }
                    }
                )
                .environmentObject(viewModel)
                .transition(.move(edge: .trailing))
                .zIndex(2)
            }
        }
        .sheet(isPresented: $showingNotifications) {
            NotificationView()
        }
        .onAppear {
            setupOnAppear()
        }
        .onChange(of: placesManager.places) { _, _ in
            SpotlightSearchHelper.shared.indexPlacesForSearch(placesManager.places)
        }
        .onChange(of: tripViewModel.trips) { _, _ in
            eventKitManager.scheduleAllTripNotifications(for: tripViewModel.trips)
        }
        .onContinueUserActivity("com.yourapp.place-search") { userActivity in
            handleSpotlightSearch(userActivity)
        }
    }
    
    private var headerSection: some View {
        VStack(spacing: 0) {
            HStack {
                greetingSection
                Spacer()
                headerButtons
            }
            .padding(.horizontal, 20)
            .padding(.top, getSafeAreaTop() + 16)
            .padding(.bottom, 20)
            .background(Color.appWhite)
        }
    }
    
    private var greetingSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            let hour = Calendar.current.component(.hour, from: Date())
            let greeting: String = {
                if hour < 12 {
                    return "Good Morning!"
                } else if hour < 17 {
                    return "Good Afternoon!"
                } else {
                    return "Good Evening!"
                }
            }()
            
            let displayName = viewModel.name.isEmpty ? "Alex" : viewModel.name
            
            Text("\(greeting) \(displayName)")
                .font(.system(size: 24, weight: .semibold))
                .foregroundColor(.appBlack)
        }
    }
    
    private var headerButtons: some View {
        HStack(spacing: 16) {
            profilePhoto
            notificationButton
        }
    }
    
    private var profilePhoto: some View {
        AsyncImage(url: URL(string: viewModel.profilePhoto ?? "")) { image in
            image
                .resizable()
                .aspectRatio(contentMode: .fill)
        } placeholder: {
            Circle()
                .fill(Color.appLightGray)
                .overlay(
                    Image(systemName: "person.fill")
                        .foregroundColor(.appDarkGray)
                        .font(.system(size: 16))
                )
        }
        .frame(width: 40, height: 40)
        .clipShape(Circle())
    }
    
    private var notificationButton: some View {
        Button(action: {
            showingNotifications = true
        }) {
            ZStack {
                Image(systemName: "bell.fill")
                    .foregroundColor(.appBlack)
                    .font(.system(size: 22))
                
                if eventKitManager.unreadCount > 0 {
                    Circle()
                        .fill(Color.appRed)
                        .frame(width: 10, height: 10)
                        .offset(x: 8, y: -8)
                }
            }
        }
    }
    

    private var mainContentSection: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                searchBarSection
                    .padding(.horizontal, 20)
                
                if isSearching && !searchText.isEmpty {
                    searchResultsSection
                } else {
                    dynamicSuggestedSection
                    upcomingTripsSection
                }
                
                Spacer(minLength: 100)
            }
            .padding(.top, 16)
        }
        .background(Color.appBackgroundGray)
    }
    
    private func setupOnAppear() {
        if viewModel.name.isEmpty {
            viewModel.fetchUserProfile()
        }
        
        if let newToken = UserDefaults.standard.string(forKey: "authToken") {
            tripViewModel.updateToken(newToken: newToken)
        }
        
        tripViewModel.fetchTrips()
        SpotlightSearchHelper.shared.indexPlacesForSearch(placesManager.places)
    }
    
    private func handleSpotlightSearch(_ userActivity: NSUserActivity) {
        guard let placeId = userActivity.userInfo?["placeId"] as? String,
              let place = placesManager.places.first(where: { $0.id.uuidString == placeId }) else {
            print("No matching place found for Spotlight search")
            return
        }
        
        showPlaceDetail(place)
    }
    
    private func showPlaceDetail(_ place: PlaceModel) {
        print("Showing place detail for: \(place.name)")
        selectedPlaceForDetail = place
        withAnimation(.easeInOut(duration: 0.3)) {
            isShowingPlaceDetail = true
        }
    }
    
    private func getSafeAreaTop() -> CGFloat {
        guard let windowScene = UIApplication.shared.connectedScenes
            .first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene,
                  let window = windowScene.windows.first else {
            return 8
        }
        return window.safeAreaInsets.top
    }
    
    private func getSafeAreaBottom() -> CGFloat {
        guard let windowScene = UIApplication.shared.connectedScenes
            .first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene,
                  let window = windowScene.windows.first else {
            return 0
        }
        return window.safeAreaInsets.bottom
    }
    
    private var searchBarSection: some View {
        HStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .foregroundColor(.appSignup)
                .font(.system(size: 18))
            
            TextField("Search destinations...", text: $searchText)
                .font(.system(size: 16))
                .foregroundColor(.appBlack)
                .onChange(of: searchText) { _, newValue in
                    performSearch(query: newValue)
                }
            
            if !searchText.isEmpty {
                Button(action: {
                    searchText = ""
                    isSearching = false
                    searchResults = []
                }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.appDarkGray)
                        .font(.system(size: 16))
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .background(Color.appWhite)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.appSignup, lineWidth: 2)
        )
        .cornerRadius(12)
    }
    
    private var searchResultsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Search Results")
                .font(.system(size: 20, weight: .semibold))
                .foregroundColor(.appBlack)
                .padding(.horizontal, 20)
            
            if searchResults.isEmpty {
                Text("No results found for '\(searchText)'")
                    .font(.system(size: 14))
                    .foregroundColor(.appDarkGray)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 20)
            } else {
                ForEach(searchResults) { place in
                    Button(action: {
                        print("Search result tapped: \(place.name)")
                        showPlaceDetail(place)
                    }) {
                        SearchResultCard(place: place)
                    }
                    .buttonStyle(PlainButtonStyle())
                    .padding(.horizontal, 20)
                }
            }
        }
    }
    

    private var dynamicSuggestedSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Suggested for you")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundColor(.appBlack)
                
                Spacer()
                
                Button(action: {
                    print("See All button tapped - showing suggested places overlay")
                    withAnimation(.easeInOut(duration: 0.3)) {
                        showingSuggestedPlaces = true
                    }
                }) {
                    Text("See All")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(.appSignup)
                }
            }
            .padding(.horizontal, 20)
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 16) {
                    ForEach(placesManager.suggestedPlaces.prefix(3)) { place in
                        Button(action: {
                            print("Suggested place card tapped: \(place.name)")
                            showPlaceDetail(place)
                        }) {
                            SuggestedCardNew(place: place)
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }
                .padding(.horizontal, 20)
                .onAppear {
                    print("Suggested places count: \(placesManager.suggestedPlaces.count)")
                }
            }
        }
    }
    
    private var upcomingTripsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Upcoming")
                .font(.system(size: 22, weight: .bold))
                .foregroundColor(.appBlack)
                .padding(.horizontal, 20)
            
            let upcomingTrips = getUpcomingTrips()
            
            if upcomingTrips.isEmpty {
                Text("No upcoming trips scheduled")
                    .font(.system(size: 14))
                    .foregroundColor(.appDarkGray)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 20)
            } else {
                ForEach(Array(upcomingTrips)) { trip in
                    UpcomingTripCard(trip: trip)
                        .padding(.horizontal, 20)
                }
            }
        }
    }
    
    private func getUpcomingTrips() -> [Trip] {
        let today = Calendar.current.startOfDay(for: Date())
        return tripViewModel.trips.filter { trip in
            let tripStartDay = Calendar.current.startOfDay(for: trip.startDate)
            return tripStartDay >= today
        }.sorted { $0.startDate < $1.startDate }
        .prefix(3)
        .map { $0 }
    }
    
    private func performSearch(query: String) {
        if query.isEmpty {
            isSearching = false
            searchResults = []
        } else {
            isSearching = true
            searchResults = placesManager.places.filter { place in
                place.name.localizedCaseInsensitiveContains(query) ||
                place.city.localizedCaseInsensitiveContains(query) ||
                place.state.localizedCaseInsensitiveContains(query) ||
                place.category.rawValue.localizedCaseInsensitiveContains(query)
            }
        }
    }
}

struct SuggestedPlacesFullScreen: View {
    @Binding var isPresented: Bool
    @Binding var selectedTab: Int
    @Binding var navigationPath: NavigationPath
    let onPlaceSelected: (PlaceModel) -> Void
    @EnvironmentObject var viewModel: AuthViewModel
    @StateObject private var placesManager = PlacesDataManager()
    @State private var searchText = ""
    @State private var filteredPlaces: [PlaceModel] = []
    
    var body: some View {
        ZStack {
            Color.appBackgroundGray.ignoresSafeArea()
            
            VStack(spacing: 0) {
                
                HStack {
                    Button(action: {
                        print("Back to Home tapped")
                        withAnimation(.easeInOut(duration: 0.3)) {
                            isPresented = false
                        }
                    }) {
                        HStack(spacing: 4) {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 18, weight: .semibold))
                            Text("Home")
                                .font(.system(size: 17, weight: .medium))
                        }
                        .foregroundColor(.appBlack)
                    }
                    
                    Spacer()
                    
                    Text("Explore Places")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(.appBlack)
                    
                    Spacer()
                    
                
                    HStack(spacing: 4) {
                        Image(systemName: "chevron.left")
                        Text("Home")
                    }
                    .opacity(0)
                }
                .padding(.horizontal, 20)
                .padding(.top, getSafeAreaTop() + 12)
                .padding(.bottom, 16)
                .background(Color.appWhite)
                .shadow(color: Color.black.opacity(0.05), radius: 2, x: 0, y: 2)
                
                
                VStack(alignment: .leading, spacing: 16) {
                    
                    HStack {
                        Image(systemName: "magnifyingglass")
                            .foregroundColor(.appDarkGray)
                        
                        TextField("Search places...", text: $searchText)
                            .textFieldStyle(PlainTextFieldStyle())
                            .onChange(of: searchText) { _, newValue in
                                filterPlaces(query: newValue)
                            }
                        
                        if !searchText.isEmpty {
                            Button(action: {
                                searchText = ""
                                filteredPlaces = placesManager.places
                            }) {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundColor(.appDarkGray)
                            }
                        }
                    }
                    .padding()
                    .background(Color.gray.opacity(0.1))
                    .cornerRadius(12)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.appSignup, lineWidth: 2)
                    )
                }
                .padding(.horizontal)
                .padding(.top, 12)
                
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 20) {
                        if searchText.isEmpty {
                         
                            VStack(alignment: .leading, spacing: 16) {
                                HStack {
                                    Text("Suggested for you")
                                        .font(.system(size: 22, weight: .bold))
                                        .foregroundColor(.appBlack)
                                    
                                    Spacer()
                                    
                                    Button("Refresh") {
                                        placesManager.refreshSuggestions()
                                    }
                                    .font(.system(size: 14))
                                    .foregroundColor(.appSignup)
                                }
                                .padding(.horizontal)
                                
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 16) {
                                        ForEach(placesManager.suggestedPlaces.prefix(4)) { place in
                                            Button(action: {
                                                onPlaceSelected(place)
                                            }) {
                                                SuggestedPlaceCard(place: place)
                                            }
                                            .buttonStyle(PlainButtonStyle())
                                        }
                                    }
                                    .padding(.horizontal)
                                }
                            }
                            
                          
                            VStack(alignment: .leading, spacing: 16) {
                                Text("Popular Destinations")
                                    .font(.system(size: 22, weight: .bold))
                                    .foregroundColor(.appBlack)
                                    .padding(.horizontal)
                                
                                ForEach(placesManager.places.filter { $0.isPopular }.prefix(5)) { place in
                                    Button(action: {
                                        onPlaceSelected(place)
                                    }) {
                                        PopularPlaceRow(place: place)
                                    }
                                    .buttonStyle(PlainButtonStyle())
                                    .padding(.horizontal)
                                }
                            }
                        } else {
                          
                            VStack(alignment: .leading, spacing: 16) {
                                Text("Search Results")
                                    .font(.system(size: 22, weight: .bold))
                                    .foregroundColor(.appBlack)
                                    .padding(.horizontal)
                                
                                if filteredPlaces.isEmpty {
                                    Text("No results found for '\(searchText)'")
                                        .font(.system(size: 14))
                                        .foregroundColor(.appDarkGray)
                                        .padding(.horizontal)
                                        .padding(.vertical, 20)
                                } else {
                                    ForEach(filteredPlaces) { place in
                                        Button(action: {
                                            onPlaceSelected(place)
                                        }) {
                                            PopularPlaceRow(place: place)
                                        }
                                        .buttonStyle(PlainButtonStyle())
                                        .padding(.horizontal)
                                    }
                                }
                            }
                        }
                    }
                    .padding(.vertical)
                }
            }
        }
        .onAppear {
            filteredPlaces = placesManager.places
        }
    }
    
    private func filterPlaces(query: String) {
        if query.isEmpty {
            filteredPlaces = placesManager.places
        } else {
            filteredPlaces = placesManager.places.filter { place in
                place.name.localizedCaseInsensitiveContains(query) ||
                place.city.localizedCaseInsensitiveContains(query) ||
                place.state.localizedCaseInsensitiveContains(query) ||
                place.category.rawValue.localizedCaseInsensitiveContains(query)
            }
        }
    }
    
    private func getSafeAreaTop() -> CGFloat {
        guard let windowScene = UIApplication.shared.connectedScenes
            .first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene,
              let window = windowScene.windows.first else {
            return 8
        }
        return window.safeAreaInsets.top
    }
}


struct AttractionDetailViewOverlay: View {
    let place: PlaceModel
    @ObservedObject var tripViewModel: TripViewModel
    @Binding var isPresented: Bool
    @EnvironmentObject var viewModel: AuthViewModel
    @State private var showingAddTrip = false
    
    var body: some View {
        ZStack {
            Color.white.ignoresSafeArea()
            
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    
                    ZStack(alignment: .topLeading) {
                        AsyncImage(url: URL(string: place.imageName)) { image in
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                        } placeholder: {
                            Image(place.imageName)
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                        }
                        .frame(height: 250)
                        .frame(maxWidth: .infinity)
                        .clipped()
                        
                      
                        Button(action: {
                            print("Back button tapped - closing place detail")
                            withAnimation(.easeInOut(duration: 0.3)) {
                                isPresented = false
                            }
                        }) {
                            Image(systemName: "arrow.left")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundColor(.black)
                                .frame(width: 40, height: 40)
                                .background(Color.white)
                                .clipShape(Circle())
                                .shadow(color: .black.opacity(0.2), radius: 4, x: 0, y: 2)
                        }
                        .padding(.top, getSafeAreaTop() + 8)
                        .padding(.leading, 16)
                    }
                    
            
                    VStack(alignment: .leading, spacing: 24) {
                        Text(place.name)
                            .font(.system(size: 24, weight: .bold))
                            .foregroundColor(.black)
                            .padding(.top, 24)
                        
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Description")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundColor(.black)
                            
                            Text(place.description)
                                .font(.system(size: 14))
                                .foregroundColor(.gray)
                                .lineSpacing(4)
                        }
                        
                        VStack(alignment: .leading, spacing: 12) {
                            HStack(alignment: .top) {
                                Text("Open Hours :")
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundColor(.black)
                                    .frame(width: 100, alignment: .leading)
                                Text("Always open")
                                    .font(.system(size: 14))
                                    .foregroundColor(.gray)
                                Spacer()
                            }
                            
                            HStack(alignment: .top) {
                                Text("Location :")
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundColor(.black)
                                    .frame(width: 100, alignment: .leading)
                                Text("\(place.city), \(place.state)")
                                    .font(.system(size: 14))
                                    .foregroundColor(.gray)
                                Spacer()
                            }
                        }
                        
                        Spacer(minLength: 100)
                    }
                    .padding(.horizontal, 20)
                }
            }
        }
        .overlay(alignment: .bottom) {
            VStack(spacing: 0) {
                LinearGradient(
                    colors: [Color.clear, Color.white.opacity(0.8), Color.white],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 40)
                
                HStack(spacing: 12) {
                    Button(action: {
                       
                    }) {
                        Text("Navigate")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 50)
                            .background(Color(red: 0.2, green: 0.8, blue: 0.8))
                            .cornerRadius(25)
                    }
                    
                    Button(action: {
                        showingAddTrip = true
                    }) {
                        Text("Add Trip")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 50)
                            .background(Color(red: 0.2, green: 0.8, blue: 0.8))
                            .cornerRadius(25)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, getSafeAreaBottom() + 12)
                .background(Color.white)
            }
        }
        .sheet(isPresented: $showingAddTrip) {
            AddTripSheet(place: place, tripViewModel: tripViewModel)
        }
    }
    
    private func getSafeAreaTop() -> CGFloat {
        guard let windowScene = UIApplication.shared.connectedScenes
            .first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene,
                  let window = windowScene.windows.first else {
            return 8
        }
        return window.safeAreaInsets.top
    }
    
    private func getSafeAreaBottom() -> CGFloat {
        guard let windowScene = UIApplication.shared.connectedScenes
            .first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene,
                  let window = windowScene.windows.first else {
            return 0
        }
        return window.safeAreaInsets.bottom
    }
}

struct SuggestedCardNew: View {
    let place: PlaceModel
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Image(place.imageName)
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(width: 220, height: 140)
                .clipped()
                .cornerRadius(16, corners: [.topLeft, .topRight])
            
            VStack(alignment: .leading, spacing: 6) {
                Text(place.name)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.appBlack)
                    .lineLimit(1)
                
                Text(place.category.rawValue)
                    .font(.system(size: 13))
                    .foregroundColor(.appDarkGray)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 12)
            .frame(width: 220, alignment: .leading)
            .background(Color.appWhite)
            .cornerRadius(16, corners: [.bottomLeft, .bottomRight])
        }
        .background(Color.appWhite)
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.appSignup.opacity(0.3), lineWidth: 1.5)
        )
        .shadow(color: Color.black.opacity(0.08), radius: 6, x: 0, y: 3)
    }
}


struct UpcomingTripCard: View {
    let trip: Trip
    
    var body: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text(dayText(for: trip.startDate))
                    .font(.system(size: 13, weight: .medium))
                    .foregroundColor(.appSignup)
                
                Text(trip.tripName)
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundColor(.appBlack)
                    .lineLimit(1)
                
                Text(timeText(for: trip.startDate))
                    .font(.system(size: 14))
                    .foregroundColor(.appDarkGray)
            }
            
            Spacer()
            
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.appSignup.opacity(0.1))
                .frame(width: 80, height: 80)
                .overlay(
                    Image(systemName: "suitcase.fill")
                        .font(.system(size: 28))
                        .foregroundColor(.appSignup)
                )
        }
        .padding(16)
        .background(Color.appWhite)
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.appSignup.opacity(0.2), lineWidth: 1)
        )
        .shadow(color: Color.black.opacity(0.05), radius: 4, x: 0, y: 2)
    }
    
    private func dayText(for date: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) {
            return "Today"
        } else if calendar.isDateInTomorrow(date) {
            return "Tomorrow"
        } else {
            let formatter = DateFormatter()
            formatter.dateFormat = "MMM d"
            return formatter.string(from: date)
        }
    }
    
    private func timeText(for date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        return formatter.string(from: date)
    }
}

struct SearchResultCard: View {
    let place: PlaceModel
    
    var body: some View {
        HStack(spacing: 12) {
            Image(place.imageName)
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(width: 60, height: 60)
                .clipped()
                .cornerRadius(10)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(place.name)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.appBlack)
                    .lineLimit(1)
                
                Text("\(place.city), \(place.state)")
                    .font(.system(size: 13))
                    .foregroundColor(.appDarkGray)
                
                HStack(spacing: 4) {
                    Image(systemName: "star.fill")
                        .font(.system(size: 11))
                        .foregroundColor(.yellow)
                    Text(String(format: "%.1f", place.rating))
                        .font(.system(size: 12))
                        .foregroundColor(.appDarkGray)
                }
            }
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .font(.system(size: 14))
                .foregroundColor(.appDarkGray)
        }
        .padding(12)
        .background(Color.appWhite)
        .cornerRadius(12)
    }
}

extension View {
    func cornerRadius(_ radius: CGFloat, corners: UIRectCorner) -> some View {
        clipShape(RoundedCorner(radius: radius, corners: corners))
    }
}

struct RoundedCorner: Shape {
    var radius: CGFloat = .infinity
    var corners: UIRectCorner = .allCorners
    
    func path(in rect: CGRect) -> Path {
        let path = UIBezierPath(roundedRect: rect, byRoundingCorners: corners, cornerRadii: CGSize(width: radius, height: radius))
        return Path(path.cgPath)
    }
}
