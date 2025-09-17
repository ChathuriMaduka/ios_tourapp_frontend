import SwiftUI

struct HomeView: View {
    @EnvironmentObject var viewModel: AuthViewModel
    @StateObject private var placesManager = PlacesDataManager()
    @State private var searchText = ""
    @State private var showingNotifications = false
    @Binding var selectedTab: Int
    @Binding var navigationPath: NavigationPath
    
    var body: some View {
        ZStack {
            Color.appBackgroundGray
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Custom Header with greeting and icons
                VStack(spacing: 0) {
                    HStack {
                        // Greeting
                        VStack(alignment: .leading, spacing: 4) {
                            let hour = Calendar.current.component(.hour, from: Date())
                            let greeting = hour < 12 ? "Good Morning!" : hour < 17 ? "Good Afternoon!" : "Good Evening!"
                            Text("\(greeting) \(viewModel.name.isEmpty ? "User" : viewModel.name)")
                                .font(.appMainTitleBold)
                                .foregroundColor(.appBlack)
                        }
                        
                        Spacer()
                        
                        // Profile and Notification Icons
                        HStack(spacing: 12) {
                            // Profile Picture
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
                                            .font(.system(size: 14))
                                    )
                            }
                            .frame(width: 35, height: 35)
                            .clipShape(Circle())
                            
                            // Notification Button
                            Button(action: {
                                showingNotifications = true
                            }) {
                                ZStack {
                                    Image(systemName: "bell.fill")
                                        .foregroundColor(.appBlack)
                                        .font(.system(size: 20))
                                    
                                    // Red notification dot
                                    Circle()
                                        .fill(Color.red)
                                        .frame(width: 12, height: 12)
                                        .offset(x: 8, y: -8)
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, getSafeAreaTop() + 8)
                    .padding(.bottom, 20)
                    .background(Color.appWhite)
                }
                
                // Scrollable Content
                ScrollView {
                    VStack(alignment: .leading, spacing: 24) {
                        searchBar
                        dynamicSuggestedSection
                        categoriesSection
                        upcomingSection
                        Spacer(minLength: 100) // Minimum space for tab bar
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 20)
                }
                .background(Color.appBackgroundGray)
            }
        }
        .navigationBarHidden(true)
        .sheet(isPresented: $showingNotifications) {
            NotificationView()
        }
        .onAppear {
            // Fetch user profile when view appears to ensure we have the latest user data
            if viewModel.name.isEmpty {
                viewModel.fetchUserProfile()
            }
        }
    }
    
    // Helper function to get safe area insets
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
    
    // MARK: - Search Bar
    private var searchBar: some View {
        HStack {
            Image(systemName: "magnifyingglass")
                .foregroundColor(.appSignup)
                .font(.system(size: 18))
            TextField("Search destinations...", text: $searchText)
                .font(.appInputValueRegular)
                .foregroundColor(.appTextGray)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color.appWhite)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.appSignup, lineWidth: 2)
        )
        .cornerRadius(12)
    }
    
    // MARK: - Dynamic Suggested Section with Navigation
    private var dynamicSuggestedSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Suggested for you")
                    .font(.appMainTitleBold)
                    .foregroundColor(.appBlack)
                
                Spacer()
                
                Button("Refresh") {
                    placesManager.refreshSuggestions()
                }
                .font(.appCaption)
                .foregroundColor(.appSignup)
            }
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 16) {
                    ForEach(placesManager.suggestedPlaces.prefix(3)) { place in
                        NavigationLink(destination: AttractionDetailView(place: place)) {
                            DynamicSuggestedCard(place: place)
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }
                .padding(.horizontal, 2)
            }
        }
    }
    
    // MARK: - Categories Section
    private var categoriesSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Explore by Category")
                .font(.appMainTitleBold)
                .foregroundColor(.appBlack)
            
            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 16) {
                ForEach(PlaceCategory.allCases.prefix(4), id: \.self) { category in
                    CategoryCard(
                        category: category,
                        places: placesManager.getPlaces(by: category)
                    )
                }
            }
        }
    }
    
    // MARK: - Upcoming Section
    private var upcomingSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Upcoming")
                .font(.appMainTitleBold)
                .foregroundColor(.appBlack)
            UpcomingEventCard()
        }
    }
}

// MARK: - Updated Dynamic Suggested Card with Navigation and Improved Image Loading
struct DynamicSuggestedCard: View {
    let place: PlaceModel
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Image container with improved loading
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(backgroundColorForCategory(place.category))
                    .frame(width: 160, height: 120)
                
                // Load image from the "Image" folder in Assets.xcassets
                Image(place.imageName)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: 160, height: 120)
                    .clipped()
                    .cornerRadius(12)
                    .onAppear {
                        print("Loading image: place.imageName for \(place.name)")
                    }
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(place.name)
                    .font(.appSecondaryTitleSemibold)
                    .foregroundColor(.appBlack)
                    .lineLimit(2)
                Text(place.category.rawValue)
                    .font(.appCaption)
                    .foregroundColor(.appSignup)
                HStack {
                    Image(systemName: "star.fill")
                        .font(.caption)
                        .foregroundColor(.yellow)
                    Text(String(format: "%.1f", place.rating))
                        .font(.appCaption)
                        .foregroundColor(.appTextGray)
                }
            }
        }
        .padding(12)
        .background(Color.appWhite)
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.appSignup.opacity(0.3), lineWidth: 1)
        )
        .shadow(color: .appSignup.opacity(0.1), radius: 8, x: 0, y: 4)
    }
    
    private func backgroundColorForCategory(_ category: PlaceCategory) -> Color {
        switch category {
        case .museum: return .appLightBlue.opacity(0.2)
        case .nature, .park: return .appSuccess.opacity(0.2)
        case .landmark, .entertainment: return .appWarning.opacity(0.2)
        case .restaurant: return .orange.opacity(0.2)
        case .shopping: return .purple.opacity(0.2)
        case .beach: return .cyan.opacity(0.2)
        }
    }
}

// MARK: - Category Card Component
struct CategoryCard: View {
    let category: PlaceCategory
    let places: [PlaceModel]
    
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: category.icon)
                .font(.title)
                .foregroundColor(colorForCategory(category))
                .frame(width: 50, height: 50)
                .background(colorForCategory(category).opacity(0.1))
                .cornerRadius(10)
            
            Text(category.rawValue)
                .font(.appSecondaryTitleSemibold)
                .foregroundColor(.appBlack)
                .multilineTextAlignment(.center)
            
            Text("\(places.count) places")
                .font(.appCaption)
                .foregroundColor(.appTextGray)
        }
        .frame(maxWidth: .infinity, minHeight: 120)
        .padding()
        .background(Color.appWhite)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.appSignup.opacity(0.3), lineWidth: 1)
        )
        .shadow(color: .appSignup.opacity(0.1), radius: 4, x: 0, y: 2)
    }
    
    private func colorForCategory(_ category: PlaceCategory) -> Color {
        switch category {
        case .museum: return .appLightBlue
        case .nature, .park: return .appSuccess
        case .landmark, .entertainment: return .appWarning
        case .restaurant: return .orange
        case .shopping: return .purple
        case .beach: return .cyan
        }
    }
}

// MARK: - Notification View
struct NotificationView: View {
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                // Sample notifications - you can replace this with actual notification data
                ScrollView {
                    VStack(spacing: 16) {
                        NotificationItem(
                            title: "Welcome to the app!",
                            message: "Start exploring amazing destinations near you.",
                            time: "2 hours ago",
                            isRead: false
                        )
                        
                        NotificationItem(
                            title: "New event nearby",
                            message: "Kandy Esala Perahera is starting soon. Don't miss it!",
                            time: "5 hours ago",
                            isRead: true
                        )
                        
                        NotificationItem(
                            title: "Trip reminder",
                            message: "Your trip to Sigiriya is scheduled for tomorrow.",
                            time: "1 day ago",
                            isRead: true
                        )
                    }
                    .padding(.horizontal, 16)
                }
                
                Spacer()
            }
            .navigationTitle("Notifications")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .foregroundColor(.appSignup)
                }
            }
        }
    }
}

// MARK: - Notification Item Component
struct NotificationItem: View {
    let title: String
    let message: String
    let time: String
    let isRead: Bool
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            // Notification indicator
            Circle()
                .fill(isRead ? Color.appLightGray : Color.appSignup)
                .frame(width: 8, height: 8)
                .padding(.top, 8)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.appSecondaryTitleSemibold)
                    .foregroundColor(.appBlack)
                
                Text(message)
                    .font(.appInputValueRegular)
                    .foregroundColor(.appTextGray)
                    .multilineTextAlignment(.leading)
                
                Text(time)
                    .font(.appCaption)
                    .foregroundColor(.appDarkGray)
            }
            
            Spacer()
        }
        .padding(16)
        .background(isRead ? Color.appWhite : Color.appLightBlue.opacity(0.1))
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.appSignup.opacity(0.2), lineWidth: 1)
        )
    }
}

// MARK: - Upcoming Event Card Component
struct UpcomingEventCard: View {
    var body: some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Today")
                    .font(.appCaption)
                    .foregroundColor(.appSignup)
                Text("Kandy Esala Perahera")
                    .font(.appSecondaryTitleBold)
                    .foregroundColor(.appBlack)
                Text("7:00 PM")
                    .font(.appInputValueRegular)
                    .foregroundColor(.appTextGray)
            }
            Spacer()
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.appWarning.opacity(0.3))
                .frame(width: 80, height: 60)
                .overlay(
                    Image(systemName: "calendar")
                        .font(.system(size: 24))
                        .foregroundColor(.appWarning)
                )
        }
        .padding(16)
        .background(Color.appWhite)
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.appSignup.opacity(0.3), lineWidth: 1)
        )
        .shadow(color: .appSignup.opacity(0.1), radius: 8, x: 0, y: 4)
    }
}

// MARK: - Bottom Tab Bar
struct CustomTabBar: View {
    @Binding var selectedTab: Int
    @Binding var navigationPath: NavigationPath
    
    var body: some View {
        HStack {
            TabBarButton(icon: "house.fill", title: "Home", isSelected: selectedTab == 0) {
                selectedTab = 0
                navigationPath = NavigationPath() // Reset path for Home
            }
            TabBarButton(icon: "magnifyingglass", title: "Explore", isSelected: selectedTab == 1) {
                selectedTab = 1
                navigationPath = NavigationPath() // Reset path for Explore
            }
            TabBarButton(icon: "map.fill", title: "Map", isSelected: selectedTab == 2) {
                selectedTab = 2
                navigationPath = NavigationPath() // Reset path for Map
            }
            TabBarButton(icon: "briefcase.fill", title: "Trips", isSelected: selectedTab == 3) {
                selectedTab = 3
                navigationPath = NavigationPath() // Reset path for Trips
            }
            TabBarButton(icon: "person.fill", title: "Profile", isSelected: selectedTab == 4) {
                selectedTab = 4
                navigationPath = NavigationPath() // Reset path for Profile
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(Color.appWhite)
        .cornerRadius(20)
        .shadow(color: .appSignup.opacity(0.2), radius: 10, x: 0, y: -5)
    }
}

struct TabBarButton: View {
    let icon: String
    let title: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 20))
                    .foregroundColor(isSelected ? .appSignup : .appDarkGray)
                Text(title)
                    .font(.appCaption)
                    .foregroundColor(isSelected ? .appSignup : .appDarkGray)
            }
        }
        .frame(maxWidth: .infinity)
    }
}

#Preview {
    HomeView(selectedTab: .constant(0), navigationPath: .constant(NavigationPath()))
        .environmentObject(AuthViewModel())
}
