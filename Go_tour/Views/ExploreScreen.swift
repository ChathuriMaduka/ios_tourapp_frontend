import SwiftUI

struct ExploreScreen: View {
    @Binding var selectedTab: Int
    @Binding var navigationPath: NavigationPath
    @StateObject private var dataManager = PlacesDataManager()
    @State private var searchText = ""
    @State private var selectedView = "List"
    @State private var selectedFilters: Set<String> = []
    @State private var selectedSort: Set<String> = []
    
    let filterOptions = ["Category", "Distance", "Popularity"]
    let sortOptions = ["User Rating", "Distance", "Price"]
    
    var filteredPlaces: [PlaceModel] {
        var results = dataManager.places
        
        // Apply search filter
        if !searchText.isEmpty {
            results = dataManager.searchPlaces(query: searchText)
        }
        
        if selectedFilters.contains("Category") {
           
        }
        if selectedFilters.contains("Distance") {
    
            results.sort { $0.coordinate.latitude < $1.coordinate.latitude }
        }
        if selectedFilters.contains("Popularity") {
            results = results.filter { $0.isPopular }
        }
        
        if let sort = selectedSort.first {
            switch sort {
            case "User Rating":
                results.sort { $0.rating > $1.rating }
            case "Distance":
                results.sort { $0.coordinate.latitude < $1.coordinate.latitude } // Simplified
            case "Price":
                
                results.sort { $0.rating > $1.rating } // Fallback
            default:
                break
            }
        }
        
        return results
    }

    var body: some View {
        VStack(spacing: 0) {
            
            HStack {
                Button(action: {
                    
                    if !navigationPath.isEmpty {
                        navigationPath.removeLast()
                    } else if selectedTab > 0 {
                        selectedTab = selectedTab - 1
                    }
                }) {
                    Image(systemName: "chevron.left")
                        .font(.appMainTitleBold)
                        .foregroundColor(.appBlack)
                }
                
                Spacer()
                
                Text("Explore")
                    .font(.appMainTitleBold)
                
                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 16)
            .background(Color.appBackgroundGray)
            
            
            ScrollView {
                VStack(spacing: 20) {
                   
                    HStack {
                        Image(systemName: "magnifyingglass")
                            .foregroundColor(.appSignup)
                            .font(.appSecondaryTitleSemibold)
                        
                        TextField("Search...", text: $searchText)
                            .font(.appSecondaryTitleRegular)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 16)
                    .background(Color.appLightGray)
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(Color.appSignup, lineWidth: 2)
                    )
                    .cornerRadius(16)
                    
                    HStack(spacing: 12) {
                        ForEach(filterOptions, id: \.self) { filter in
                            FilterButton(title: filter, isSelected: selectedFilters.contains(filter)) {
                                if selectedFilters.contains(filter) {
                                    selectedFilters.remove(filter)
                                } else {
                                    selectedFilters.insert(filter)
                                }
                            }
                        }
                        Spacer()
                    }
                    
                  
                    HStack(spacing: 0) {
                        ViewToggleButton(title: "List", isSelected: selectedView == "List") {
                            selectedView = "List"
                        }
                        
                        ViewToggleButton(title: "Map", isSelected: selectedView == "Map") {
                            selectedView = "Map"
                        }
                    }
                    .background(Color.appSignup.opacity(0.3))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(Color.appSignup, lineWidth: 2)
                    )
                    .cornerRadius(16)
                    
                   
                    VStack(alignment: .leading, spacing: 16) {
                        HStack {
                            Text("Sort by")
                                .font(.appMainTitleBold)
                            Spacer()
                        }
                        
                        HStack(spacing: 12) {
                            ForEach(sortOptions, id: \.self) { sort in
                                SortButton(title: sort, isSelected: selectedSort.contains(sort)) {
                                    selectedSort.removeAll()
                                    selectedSort.insert(sort)
                                }
                            }
                            Spacer()
                        }
                    }
                    
            
                    if selectedView == "List" {
                        ForEach(filteredPlaces, id: \.id) { place in
                            ResultCard(
                                title: place.name,
                                rating: "Rating: \(place.rating) (\(place.rating >= 4.5 ? "120" : "0") reviews)"
                            ) {
                              
                                navigationPath.append(place)
                            }
                        }
                    } else {
                      
                        Text("Map View Placeholder")
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .background(Color.appLightGray)
                    }
                    
                    Spacer(minLength: 100)
                }
                .padding(.horizontal, 20)
                .padding(.top, 20)
            }
            .background(Color.appBackgroundGray)
        }
        .navigationBarHidden(true)
        .overlay(
            // Bottom Navigation
            VStack {
                Spacer()
                BottomNavigationView(selectedTab: $selectedTab)
            }
        )
    }
}


struct FilterButton: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.appButtonTitle)
                .foregroundColor(.appBlack)
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .background(Color.appSignup.opacity(0.3))
                .cornerRadius(20)
        }
    }
}

struct ViewToggleButton: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.appButtonTitle)
                .foregroundColor(.appBlack)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 16)
                .background(isSelected ? Color.appWhite : Color.clear)
        }
    }
}

struct SortButton: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.appButtonTitle)
                .foregroundColor(.appBlack)
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .background(Color.appSignup.opacity(0.3))
                .cornerRadius(20)
        }
    }
}

struct ResultCard: View {
    let title: String
    let rating: String
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                Text(title)
                    .font(.appMainTitleBold)
                    .foregroundColor(.appBlack)
                
                Text(rating)
                    .font(.appSecondaryTitleRegular)
                    .foregroundColor(.appTextGray)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(20)
            .background(Color.appSignup.opacity(0.3))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.appSignup, lineWidth: 2)
            )
            .cornerRadius(16)
        }
    }
}

struct BottomNavigationView: View {
    @Binding var selectedTab: Int
    
    var body: some View {
        HStack {
            SharedTabBarButton(icon: "house", title: "Home", isSelected: selectedTab == 0) {
                selectedTab = 0
            }
            SharedTabBarButton(icon: "magnifyingglass", title: "Search", isSelected: selectedTab == 1) {
                selectedTab = 1
            }
            SharedTabBarButton(icon: "safari", title: "Explore", isSelected: selectedTab == 2) {
                selectedTab = 2
            }
            SharedTabBarButton(icon: "airplane", title: "Trips", isSelected: selectedTab == 3) {
                selectedTab = 3
            }
            SharedTabBarButton(icon: "person", title: "Profile", isSelected: selectedTab == 4) {
                selectedTab = 4
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
        .background(Color.appWhite)
        .shadow(color: .appBlack.opacity(0.1), radius: 10, x: 0, y: -5)
    }
}


struct ExploreScreen_Previews: PreviewProvider {
    static var previews: some View {
        ExploreScreen(selectedTab: .constant(2), navigationPath: .constant(NavigationPath()))
            .preferredColorScheme(.light)
    }
}
