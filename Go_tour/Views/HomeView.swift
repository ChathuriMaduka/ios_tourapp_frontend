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
    @StateObject private var favoritesManager = FavoritesManager.shared
    @State private var searchText = ""
    @State private var showingNotifications = false
    @State private var isSearching = false
    @State private var searchResults: [PlaceModel] = []
    @State private var showingSuggestedPlaces = false
    @State private var selectedPlaceForDetail: PlaceModel?
    @State private var isShowingPlaceDetail = false
    @State private var showingProfileCompletion = false
    @State private var isFirstTimeUser = false
    @State private var showingProfileError = false
    @State private var hasInitialized = false
    @Binding var selectedTab: Int
    @Binding var navigationPath: NavigationPath
    
    private enum Constants {
        static let headerPadding: CGFloat = 20
        static let contentSpacing: CGFloat = 24
        static let cornerRadius: CGFloat = 16
        static let smallCornerRadius: CGFloat = 12
        static let cardShadowRadius: CGFloat = 6
        static let searchBarHeight: CGFloat = 44
        static let animationDuration: TimeInterval = 0.3
    }
    
    init(selectedTab: Binding<Int>, navigationPath: Binding<NavigationPath>) {
        self._selectedTab = selectedTab
        self._navigationPath = navigationPath
        let token = UserDefaults.standard.string(forKey: "authToken") ?? ""
        self._tripViewModel = StateObject(wrappedValue: TripViewModel(token: token))
    }
    
    var body: some View {
        NavigationView {
            ZStack {
                backgroundView
                mainContent
                overlayViews
            }
            .onAppear(perform: setupOnAppear)
            .onReceive(viewModel.$isAuthenticated) { isAuthenticated in
                if isAuthenticated && !hasInitialized {
                    initializeUserData()
                }
            }
            .onReceive(viewModel.$name) { _ in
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
            .sheet(isPresented: $showingNotifications) {
                NotificationView()
            }
            .sheet(isPresented: $showingProfileCompletion) {
                ProfileCompletionView()
                    .environmentObject(viewModel)
            }
            .alert("Profile Loading Error", isPresented: $showingProfileError) {
                Button("Retry") {
                    viewModel.retryProfileFetch()
                }
                Button("Skip") {
                    showingProfileError = false
                }
            } message: {
                Text(viewModel.errorMessage ?? "Unable to load your profile. You can retry or continue without it.")
            }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
}

class FavoritesManager: ObservableObject {
    static let shared = FavoritesManager()
    
    @Published private var favoriteIds: Set<UUID> = []
    
    private let userDefaults = UserDefaults.standard
    private let favoritesKey = "user_favorite_places"
    
    private init() {
        loadFavorites()
    }
    
    func isFavorite(_ place: PlaceModel) -> Bool {
        favoriteIds.contains(place.id)
    }
    
    func toggleFavorite(_ place: PlaceModel) {
        if favoriteIds.contains(place.id) {
            favoriteIds.remove(place.id)
        } else {
            favoriteIds.insert(place.id)
        }
        saveFavorites()
    }
    
    func addFavorite(_ place: PlaceModel) {
        favoriteIds.insert(place.id)
        saveFavorites()
    }
    
    func removeFavorite(_ place: PlaceModel) {
        favoriteIds.remove(place.id)
        saveFavorites()
    }
    
    var favoritePlaces: [UUID] {
        Array(favoriteIds)
    }
    
    private func saveFavorites() {
        let favoriteStrings = favoriteIds.map { $0.uuidString }
        userDefaults.set(favoriteStrings, forKey: favoritesKey)
    }
    
    private func loadFavorites() {
        if let favoriteStrings = userDefaults.array(forKey: favoritesKey) as? [String] {
            favoriteIds = Set(favoriteStrings.compactMap { UUID(uuidString: $0) })
        }
    }
}
private extension HomeView {
    
    var backgroundView: some View {
        Color.appBackgroundGray
            .ignoresSafeArea()
    }
    
    var mainContent: some View {
        VStack(spacing: 0) {
            if !isShowingPlaceDetail && !showingSuggestedPlaces {
                headerSection
                contentScrollView
            }
        }
    }
    
    var overlayViews: some View {
        ZStack {
            if isShowingPlaceDetail, let place = selectedPlaceForDetail {
                PlaceDetailOverlay(
                    place: place,
                    tripViewModel: tripViewModel,
                    isPresented: $isShowingPlaceDetail
                )
                .environmentObject(viewModel)
                .transition(.move(edge: .trailing))
                .zIndex(1)
            }
            
            if showingSuggestedPlaces {
                SuggestedPlacesOverlay(
                    isPresented: $showingSuggestedPlaces,
                    selectedTab: $selectedTab
                )
                .environmentObject(viewModel)
                .environmentObject(tripViewModel)
                .transition(.move(edge: .trailing))
                .zIndex(2)
            }
        }
    }
    
    var headerSection: some View {
        VStack(spacing: 0) {
            HStack {
                greetingSection
                Spacer()
                headerButtons
            }
            .padding(.horizontal, Constants.headerPadding)
            .padding(.top, safeAreaTop + 16)
            .padding(.bottom, 20)
            .background(
                Color.appWhite
                    .shadow(color: .black.opacity(0.05), radius: 1, x: 0, y: 1)
            )
        }
    }
    
    var greetingSection: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(greetingText)
                .font(.system(size: 28, weight: .bold, design: .default))
                .foregroundColor(.appBlack)
            
            HStack(spacing: 8) {
                Text(displayName)
                    .font(.appSecondaryTitleRegular)
                    .foregroundColor(.appTextGray)
                    .animation(.easeInOut(duration: 0.3), value: viewModel.name)
                if viewModel.isAuthenticated && !viewModel.hasCompleteProfile && !viewModel.isLoading {
                    Button(action: {
                        showingProfileCompletion = true
                    }) {
                        Image(systemName: "exclamationmark.circle.fill")
                            .foregroundColor(.orange)
                            .font(.system(size: 16))
                    }
                    .accessibilityLabel("Complete profile")
                }
                
                if viewModel.profileLoadingError {
                    Button(action: {
                        viewModel.retryProfileFetch()
                    }) {
                        Image(systemName: "arrow.clockwise.circle.fill")
                            .foregroundColor(.red)
                            .font(.system(size: 16))
                    }
                    .accessibilityLabel("Retry loading profile")
                }
            }
        }
    }
    
    var headerButtons: some View {
        HStack(spacing: 16) {
            if viewModel.isLoading && viewModel.name.isEmpty {
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: .appSignup))
                    .scaleEffect(0.8)
            }
            
            notificationButton
        }
    }
    
    var notificationButton: some View {
        Button(action: { showingNotifications = true }) {
            ZStack {
                Image(systemName: "bell")
                    .font(.system(size: 22, weight: .medium))
                    .foregroundColor(.appBlack)
                
                if eventKitManager.unreadCount > 0 {
                    NotificationBadge(count: eventKitManager.unreadCount)
                }
            }
        }
        .accessibilityLabel("Notifications")
    }
    
    var contentScrollView: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: Constants.contentSpacing) {
                searchSection
                
                if isFirstTimeUser {
                    welcomeSection
                }
    
                if viewModel.isAuthenticated && !viewModel.hasCompleteProfile && !isFirstTimeUser && !viewModel.isLoading {
                    profileCompletionPrompt
                }
                
                if isSearching && !searchText.isEmpty {
                    searchResultsSection
                } else {
                    suggestedSection
                    upcomingTripsSection
                }
                
                Spacer(minLength: 100)
            }
            .padding(.horizontal, Constants.headerPadding)
            .padding(.top, 16)
        }
        .background(Color.appBackgroundGray)
        .refreshable {
            await refreshContent()
        }
    }
    
    var searchSection: some View {
        SearchBar(
            text: $searchText,
            isSearching: $isSearching,
            onSearchChanged: performSearch
        )
    }
    
    var welcomeSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Welcome to Go Tour!")
                .font(.system(size: 20, weight: .bold))
                .foregroundColor(.appBlack)
            
            Text("Discover amazing places and plan unforgettable trips. Start by exploring our suggestions below or search for your dream destination.")
                .font(.appInputValueRegular)
                .foregroundColor(.appTextGray)
                .lineLimit(nil)
            
            if !viewModel.hasCompleteProfile {
                Button(action: {
                    showingProfileCompletion = true
                }) {
                    HStack {
                        Image(systemName: "person.crop.circle.badge.plus")
                        Text("Complete Your Profile")
                        Spacer()
                        Image(systemName: "arrow.right")
                    }
                    .font(.appInputValueSemibold)
                    .foregroundColor(.appSignup)
                    .padding()
                    .background(
                        RoundedRectangle(cornerRadius: 12)
                            .fill(Color.appSignup.opacity(0.1))
                    )
                }
            }
        }
        .padding(20)
        .background(Color.appWhite)
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
    }
    
    var profileCompletionPrompt: some View {
        Button(action: {
            showingProfileCompletion = true
        }) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Complete Your Profile")
                        .font(.appInputValueSemibold)
                        .foregroundColor(.appBlack)
                    
                    Text("Add your location for personalized suggestions")
                        .font(.appCaption)
                        .foregroundColor(.appTextGray)
                }
                
                Spacer()
                
                Image(systemName: "arrow.right")
                    .foregroundColor(.appSignup)
            }
            .padding(16)
        }
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.appSignup.opacity(0.05))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.appSignup.opacity(0.3), lineWidth: 1)
                )
        )
    }
    
    var searchResultsSection: some View {
        SearchResultsSection(
            query: searchText,
            results: searchResults,
            onPlaceSelected: showPlaceDetail
        )
    }
    
    var suggestedSection: some View {
        SuggestedPlacesSection(
            places: Array(placesManager.suggestedPlaces.prefix(3)),
            onSeeAllTapped: {
                withAnimation(.easeInOut(duration: Constants.animationDuration)) {
                    showingSuggestedPlaces = true
                }
            },
            onPlaceSelected: showPlaceDetail
        )
    }
    
    var upcomingTripsSection: some View {
        UpcomingTripsSection(trips: upcomingTrips)
    }
}

private extension HomeView {
    var safeAreaTop: CGFloat {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first?.windows.first?.safeAreaInsets.top ?? 8
    }
    
    var greetingText: String {
        let hour = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 0..<12: return "Good Morning"
        case 12..<17: return "Good Afternoon"
        default: return "Good Evening"
        }
    }
    
    var displayName: String {
        if !viewModel.name.isEmpty {
            return viewModel.name
        } else if viewModel.isAuthenticated {
            return "Explorer"
        } else {
            return "Guest"
        }
    }
    
    var upcomingTrips: [Trip] {
        let today = Calendar.current.startOfDay(for: Date())
        return tripViewModel.trips
            .filter { Calendar.current.startOfDay(for: $0.startDate) >= today }
            .sorted { $0.startDate < $1.startDate }
            .prefix(3)
            .map { $0 }
    }
}

private extension HomeView {
    
    func setupOnAppear() {
        if viewModel.isAuthenticated {
            initializeUserData()
        } else {
            viewModel.checkAuthenticationStatus()
        }
        
        let hasSeenWelcome = UserDefaults.standard.bool(forKey: "hasSeenWelcome")
        isFirstTimeUser = !hasSeenWelcome
        if let newToken = UserDefaults.standard.string(forKey: "authToken") {
            tripViewModel.updateToken(newToken: newToken)
        }
        
        tripViewModel.fetchTrips()
        SpotlightSearchHelper.shared.indexPlacesForSearch(placesManager.places)
        
        if viewModel.profileLoadingError && !showingProfileError {
            showingProfileError = true
        }
    }
    
    func initializeUserData() {
        guard !hasInitialized else { return }
        hasInitialized = true
        
        if viewModel.name.isEmpty && !viewModel.isLoading {
            viewModel.fetchUserProfile()
        }
        
        if !viewModel.name.isEmpty && isFirstTimeUser {
            DispatchQueue.main.asyncAfter(deadline: .now() + 3.0) {
                UserDefaults.standard.set(true, forKey: "hasSeenWelcome")
                isFirstTimeUser = false
            }
        }
    }
    
    func refreshContent() async {
        await MainActor.run {
            if viewModel.isAuthenticated {
                viewModel.fetchUserProfile()
            }
            tripViewModel.fetchTrips()
        }
    }
    
    func handleSpotlightSearch(_ userActivity: NSUserActivity) {
        guard let placeId = userActivity.userInfo?["placeId"] as? String,
              let place = placesManager.places.first(where: { $0.id.uuidString == placeId }) else {
            return
        }
        showPlaceDetail(place)
    }
    
    func showPlaceDetail(_ place: PlaceModel) {
        selectedPlaceForDetail = place
        withAnimation(.easeInOut(duration: Constants.animationDuration)) {
            isShowingPlaceDetail = true
        }
    }
    
    func handlePlaceSelection(_ place: PlaceModel) {
        showingSuggestedPlaces = false
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            showPlaceDetail(place)
        }
    }
    
    func performSearch(query: String) {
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

struct NotificationBadge: View {
    let count: Int
    
    var body: some View {
        Text("\(min(count, 99))")
            .font(.system(size: 10, weight: .bold))
            .foregroundColor(.appWhite)
            .frame(minWidth: 16, minHeight: 16)
            .background(Color.appError)
            .clipShape(Circle())
            .offset(x: 8, y: -8)
    }
}

struct SearchBar: View {
    @Binding var text: String
    @Binding var isSearching: Bool
    let onSearchChanged: (String) -> Void
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .foregroundColor(.appDarkGray)
                .font(.system(size: 16, weight: .medium))
            
            TextField("Search destinations...", text: $text)
                .font(.appInputValueRegular)
                .foregroundColor(.appBlack)
                .textFieldStyle(.plain)
                .onChange(of: text) { _, newValue in
                    onSearchChanged(newValue)
                }
            
            if !text.isEmpty {
                Button(action: {
                    text = ""
                    isSearching = false
                }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.appDarkGray)
                        .font(.system(size: 16))
                }
                .accessibilityLabel("Clear search")
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.appWhite)
                .shadow(color: .black.opacity(0.05), radius: 2, x: 0, y: 1)
        )
    }
}

struct SearchResultsSection: View {
    let query: String
    let results: [PlaceModel]
    let onPlaceSelected: (PlaceModel) -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HomeSectionHeader(title: "Search Results")
            
            if results.isEmpty {
                EmptyStateView(
                    icon: "magnifyingglass",
                    title: "No results found",
                    subtitle: "Try searching with different keywords"
                )
            } else {
                LazyVStack(spacing: 12) {
                    ForEach(results) { place in
                        Button(action: { onPlaceSelected(place) }) {
                            PlaceRowCard(place: place)
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }
            }
        }
    }
}

struct SuggestedPlacesSection: View {
    let places: [PlaceModel]
    let onSeeAllTapped: () -> Void
    let onPlaceSelected: (PlaceModel) -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                HomeSectionHeader(title: "Suggested for you")
                
                Spacer()
                
                Button(action: onSeeAllTapped) {
                    Text("See All")
                        .font(.appInputValueSemibold)
                        .foregroundColor(.appSignup)
                }
                .accessibilityLabel("See all suggested places")
            }
            
            if places.isEmpty {
                EmptyStateView(
                    icon: "map",
                    title: "Loading suggestions...",
                    subtitle: "We're finding the best places for you"
                )
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 16) {
                        ForEach(places) { place in
                            Button(action: { onPlaceSelected(place) }) {
                                HomeSuggestedPlaceCard(place: place)
                            }
                            .buttonStyle(PlainButtonStyle())
                        }
                    }
                    .padding(.horizontal, 1)
                }
            }
        }
    }
}

struct UpcomingTripsSection: View {
    let trips: [Trip]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HomeSectionHeader(title: "Upcoming Trips")
            
            if trips.isEmpty {
                EmptyStateView(
                    icon: "suitcase",
                    title: "No upcoming trips",
                    subtitle: "Plan your next adventure"
                )
            } else {
                LazyVStack(spacing: 12) {
                    ForEach(trips) { trip in
                        TripCard(trip: trip)
                    }
                }
            }
        }
    }
}

struct HomeSectionHeader: View {
    let title: String
    
    var body: some View {
        Text(title)
            .font(.system(size: 22, weight: .bold, design: .default))
            .foregroundColor(.appBlack)
    }
}

struct EmptyStateView: View {
    let icon: String
    let title: String
    let subtitle: String
    
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 32))
                .foregroundColor(.appDarkGray)
            
            Text(title)
                .font(.appSecondaryTitleSemibold)
                .foregroundColor(.appBlack)
            
            Text(subtitle)
                .font(.appInputValueRegular)
                .foregroundColor(.appTextGray)
                .multilineTextAlignment(.center)
        }
        .padding(.vertical, 32)
        .frame(maxWidth: .infinity)
    }
}

struct HomeSuggestedPlaceCard: View {
    let place: PlaceModel
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Image(place.imageName)
                .resizable()
                .scaledToFill()
                .frame(width: 220, height: 140)
                .clipped()
            
            VStack(alignment: .leading, spacing: 8) {
                Text(place.name)
                    .font(.appInputValueSemibold)
                    .foregroundColor(.appBlack)
                    .lineLimit(1)
                
                HStack(spacing: 4) {
                    Image(systemName: place.category.icon)
                        .font(.system(size: 12))
                        .foregroundColor(.appTextGray)
                    
                    Text(place.category.rawValue)
                        .font(.appCaption)
                        .foregroundColor(.appTextGray)
                }
                
                HStack(spacing: 4) {
                    Image(systemName: "star.fill")
                        .font(.system(size: 10))
                        .foregroundColor(.appDarkYellow)
                    
                    Text(String(format: "%.1f", place.rating))
                        .font(.appCaption)
                        .foregroundColor(.appTextGray)
                }
            }
            .padding(12)
            .frame(width: 220, alignment: .leading)
        }
        .background(Color.appWhite)
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.08), radius: 8, x: 0, y: 4)
    }
}

struct PlaceRowCard: View {
    let place: PlaceModel
    
    var body: some View {
        HStack(spacing: 12) {
            Image(place.imageName)
                .resizable()
                .scaledToFill()
                .frame(width: 60, height: 60)
                .clipShape(RoundedRectangle(cornerRadius: 12))
            
            VStack(alignment: .leading, spacing: 4) {
                Text(place.name)
                    .font(.appInputValueSemibold)
                    .foregroundColor(.appBlack)
                    .lineLimit(1)
                
                Text("\(place.city), \(place.state)")
                    .font(.appCaption)
                    .foregroundColor(.appTextGray)
                
                HStack(spacing: 4) {
                    Image(systemName: "star.fill")
                        .font(.system(size: 10))
                        .foregroundColor(.appDarkYellow)
                    
                    Text(String(format: "%.1f", place.rating))
                        .font(.appCaption)
                        .foregroundColor(.appTextGray)
                    
                    if place.isPopular {
                        Text("• Popular")
                            .font(.appCaption)
                            .foregroundColor(.appSignup)
                    }
                }
            }
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.appDarkGray)
        }
        .padding(16)
        .background(Color.appWhite)
        .cornerRadius(12)
        .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
    }
}

struct TripCard: View {
    let trip: Trip
    
    var body: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                Text(dayText(for: trip.startDate))
                    .font(.appCaption)
                    .foregroundColor(.appSignup)
                
                Text(trip.tripName)
                    .font(.appSecondaryTitleSemibold)
                    .foregroundColor(.appBlack)
                    .lineLimit(1)
                
                Text(timeText(for: trip.startDate))
                    .font(.appInputValueRegular)
                    .foregroundColor(.appTextGray)
            }
            
            Spacer()
            
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.appSignup.opacity(0.1))
                .frame(width: 60, height: 60)
                .overlay(
                    Image(systemName: "suitcase.fill")
                        .font(.system(size: 24))
                        .foregroundColor(.appSignup)
                )
        }
        .padding(16)
        .background(Color.appWhite)
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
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

struct ProfileCompletionView: View {
    @EnvironmentObject var viewModel: AuthViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var tempLocation: String = ""
    @State private var showingLocationError = false
    
    var body: some View {
        NavigationView {
            VStack(spacing: 24) {
                VStack(spacing: 12) {
                    Image(systemName: "person.crop.circle.fill")
                        .font(.system(size: 60))
                        .foregroundColor(.appSignup)
                    
                    Text("Complete Your Profile")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundColor(.appBlack)
                    
                    Text("Help us personalize your experience with better location-based suggestions")
                        .font(.appInputValueRegular)
                        .foregroundColor(.appTextGray)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }
                
                VStack(spacing: 16) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Your Location")
                            .font(.appInputValueSemibold)
                            .foregroundColor(.appBlack)
                        
                        TextField("Enter your city", text: $tempLocation)
                            .textFieldStyle(RoundedBorderTextFieldStyle())
                            .onSubmit {
                                if !tempLocation.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                                    saveProfile()
                                }
                            }
                        
                        if showingLocationError {
                            Text("Please enter a valid location")
                                .font(.appCaption)
                                .foregroundColor(.red)
                        }
                    }
                    
                    Button(action: saveProfile) {
                        HStack {
                            if viewModel.isLoading {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                    .scaleEffect(0.8)
                            }
                            Text("Save Profile")
                        }
                        .font(.appInputValueSemibold)
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(
                            RoundedRectangle(cornerRadius: 12)
                                .fill(tempLocation.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? Color.appDarkGray : Color.appSignup)
                        )
                    }
                    .disabled(tempLocation.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || viewModel.isLoading)
                    
                    Button("Skip for now") {
                        dismiss()
                    }
                    .font(.appInputValueRegular)
                    .foregroundColor(.appTextGray)
                }
                
                Spacer()
            }
            .padding()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .disabled(viewModel.isLoading)
                }
            }
            .alert("Error", isPresented: Binding<Bool>(
                get: { viewModel.errorMessage != nil },
                set: { if !$0 { viewModel.errorMessage = nil } }
            )) {
                Button("OK") {
                    viewModel.errorMessage = nil
                }
            } message: {
                Text(viewModel.errorMessage ?? "")
            }
        }
        .onAppear {
            tempLocation = viewModel.location
        }
    }
    
    private func saveProfile() {
        let trimmedLocation = tempLocation.trimmingCharacters(in: .whitespacesAndNewlines)
        
        if trimmedLocation.isEmpty {
            showingLocationError = true
            return
        }
        
        showingLocationError = false
        viewModel.location = trimmedLocation
        viewModel.editProfile {
            if viewModel.errorMessage == nil {
                dismiss()
            }
        }
    }
}

struct PlaceDetailOverlay: View {
    let place: PlaceModel
    @ObservedObject var tripViewModel: TripViewModel
    @Binding var isPresented: Bool
    
    var body: some View {
        AttractionDetailView(
            place: place,
            tripViewModel: tripViewModel,
            isPresented: $isPresented
        )
    }
}

struct SuggestedPlacesOverlay: View {
    @Binding var isPresented: Bool
    @Binding var selectedTab: Int
    @EnvironmentObject var viewModel: AuthViewModel
    @EnvironmentObject var tripViewModel: TripViewModel
    
    var body: some View {
        NavigationView {
            SuggestedPlacesView(
                selectedTab: $selectedTab,
                isPresented: $isPresented
            )
            .environmentObject(viewModel)
            .environmentObject(tripViewModel)
            .navigationBarHidden(true)
        }
        .onDisappear {
            print("SuggestedPlacesOverlay dismissed, selectedTab: \(selectedTab)")
        }
    }
}
