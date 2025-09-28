import SwiftUI

struct ExploreScreen: View {
    @Binding var selectedTab: Int
    @Binding var navigationPath: NavigationPath
    @StateObject private var dataManager = PlacesDataManager()
    @State private var searchText = ""
    @State private var selectedView = "List"
    @State private var selectedFilters: Set<String> = []
    @State private var selectedSort = "User Rating"
    @State private var showingFilters = false
    
    let filterOptions = ["Category", "Distance", "Popularity"]
    let sortOptions = ["User Rating", "Distance", "Price"]
    
    var filteredPlaces: [PlaceModel] {
        var results = dataManager.places
        
        // Apply search filter
        if !searchText.isEmpty {
            results = dataManager.searchPlaces(query: searchText)
        }
        
        if selectedFilters.contains("Distance") {
            results.sort { $0.coordinate.latitude < $1.coordinate.latitude }
        }
        if selectedFilters.contains("Popularity") {
            results = results.filter { $0.isPopular }
        }
        
        // Apply sorting
        switch selectedSort {
        case "User Rating":
            results.sort { $0.rating > $1.rating }
        case "Distance":
            results.sort { $0.coordinate.latitude < $1.coordinate.latitude }
        case "Price":
            results.sort { $0.rating > $1.rating } // Fallback
        default:
            break
        }
        
        return results
    }
    
    var favoritePlaces: [PlaceModel] {
        var results = dataManager.places.filter { dataManager.favoritePlaceIds.contains($0.id) }
        
        // Apply search filter to favorites
        if !searchText.isEmpty {
            results = results.filter { place in
                place.name.localizedCaseInsensitiveContains(searchText) ||
                place.city.localizedCaseInsensitiveContains(searchText) ||
                place.state.localizedCaseInsensitiveContains(searchText)
            }
        }
        
        // Apply sorting to favorites
        switch selectedSort {
        case "User Rating":
            results.sort { $0.rating > $1.rating }
        case "Distance":
            results.sort { $0.coordinate.latitude < $1.coordinate.latitude }
        case "Price":
            results.sort { $0.rating > $1.rating } // Fallback
        default:
            break
        }
        
        return results
    }

    var body: some View {
        ZStack {
            Color.appBackgroundGray
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                headerSection
        
                VStack(spacing: 16) {
                    searchBar
                    filterSection
                    viewToggleSection
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 16)
                .background(Color.appWhite)
                
                if selectedView == "List" {
                    listView
                } else if selectedView == "Favorites" {
                    favoritesView
                }
            }
        }
        .navigationBarHidden(true)
        .sheet(isPresented: $showingFilters) {
            FilterSheet(
                selectedFilters: $selectedFilters,
                selectedSort: $selectedSort,
                filterOptions: filterOptions,
                sortOptions: sortOptions
            )
        }
    }
    private var headerSection: some View {
        HStack {
            Text("Explore")
                .font(.system(size: 32, weight: .bold))
                .foregroundColor(.appBlack)
            
            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.top, safeAreaTop + 16)
        .padding(.bottom, 16)
        .background(Color.appWhite)
    }
    
    private var searchBar: some View {
        HStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .foregroundColor(.appDarkGray)
                .font(.system(size: 16, weight: .medium))
            
            TextField(selectedView == "Favorites" ? "Search favorites..." : "Search places...", text: $searchText)
                .textFieldStyle(.plain)
                .font(.appInputValueRegular)
                .foregroundColor(.appBlack)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.appLightGray)
                .shadow(color: .black.opacity(0.05), radius: 2, x: 0, y: 1)
        )
    }
    
    private var filterSection: some View {
        HStack(spacing: 12) {
        
            Button(action: {
                showingFilters = true
            }) {
                HStack(spacing: 6) {
                    Image(systemName: "line.3.horizontal.decrease.circle")
                        .font(.system(size: 14, weight: .semibold))
                    Text("Filters")
                        .font(.system(size: 14, weight: .semibold))
                }
                .foregroundColor(.appWhite)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 20)
                        .fill(Color.appSignup)
                )
            }
            .shadow(color: Color.appSignup.opacity(0.25), radius: 2, x: 0, y: 1)
            
            if !selectedFilters.isEmpty || selectedSort != "User Rating" {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(Array(selectedFilters), id: \.self) { filter in
                            FilterChip(title: filter) {
                                selectedFilters.remove(filter)
                            }
                        }
                        
                        if selectedSort != "User Rating" {
                            FilterChip(title: "Sort: \(selectedSort)", isSort: true) {
                                selectedSort = "User Rating"
                            }
                        }
                    }
                    .padding(.horizontal, 1)
                }
            }
            
            Spacer()
        }
    }
    
    private var viewToggleSection: some View {
        HStack(spacing: 0) {
            Button(action: {
                selectedView = "List"
            }) {
                Text("List")
                    .font(.appInputValueSemibold)
                    .foregroundColor(selectedView == "List" ? .appBlack : .appDarkGray)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(selectedView == "List" ? Color.appWhite : Color.clear)
            }
            
            Button(action: {
                selectedView = "Favorites"
            }) {
                Text("Favorites")
                    .font(.appInputValueSemibold)
                    .foregroundColor(selectedView == "Favorites" ? .appBlack : .appDarkGray)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(selectedView == "Favorites" ? Color.appWhite : Color.clear)
            }
        }
        .background(Color.appLightGray)
        .cornerRadius(12)
    }
    
    private var listView: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                ForEach(filteredPlaces, id: \.id) { place in
                    PlaceListItem(
                        place: place,
                        showFavoriteButton: true,
                        isFavorite: dataManager.favoritePlaceIds.contains(place.id),
                        onFavoriteToggle: {
                            dataManager.toggleFavorite(place.id)
                        },
                        onTap: {
                            navigationPath.append(place)
                        }
                    )
                }
                
                Color.clear
                    .frame(height: 100)
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
        }
        .background(Color.appBackgroundGray)
    }
    
    private var favoritesView: some View {
        ScrollView {
            if favoritePlaces.isEmpty {
                VStack(spacing: 20) {
                    Spacer()
                    
                    ZStack {
                        Circle()
                            .fill(Color.appSignup.opacity(0.1))
                            .frame(width: 80, height: 80)
                        
                        Image(systemName: "heart")
                            .font(.system(size: 32))
                            .foregroundColor(.appSignup)
                    }
                    
                    VStack(spacing: 8) {
                        Text(searchText.isEmpty ? "No Favorites Yet" : "No Matching Favorites")
                            .font(.appSecondaryTitleSemibold)
                            .foregroundColor(.appBlack)
                        
                        Text(searchText.isEmpty ? "Start exploring and add places to your favorites!" : "Try adjusting your search terms.")
                            .font(.appInputValueRegular)
                            .foregroundColor(.appTextGray)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 40)
                    }
                    
                    if searchText.isEmpty {
                        Button("Explore Places") {
                            selectedView = "List"
                        }
                        .font(.appInputValueSemibold)
                        .foregroundColor(.appWhite)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 12)
                        .background(
                            RoundedRectangle(cornerRadius: 25)
                                .fill(Color.appSignup)
                        )
                        .shadow(color: Color.appSignup.opacity(0.25), radius: 4, x: 0, y: 2)
                    }
                    
                    Spacer()
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Color.appBackgroundGray)
            } else {
                LazyVStack(spacing: 16) {
                    ForEach(favoritePlaces, id: \.id) { place in
                        PlaceListItem(
                            place: place,
                            showFavoriteButton: true,
                            isFavorite: true,
                            onFavoriteToggle: {
                                dataManager.toggleFavorite(place.id)
                            },
                            onTap: {
                                navigationPath.append(place)
                            }
                        )
                    }
                    
                    Color.clear
                        .frame(height: 100)
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)
            }
        }
        .background(Color.appBackgroundGray)
    }
    
    private var safeAreaTop: CGFloat {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first?.windows.first?.safeAreaInsets.top ?? 0
    }
}

struct FilterChip: View {
    let title: String
    var isSort: Bool = false
    let onRemove: () -> Void
    
    var body: some View {
        HStack(spacing: 6) {
            Text(title)
                .font(.system(size: 12, weight: .medium))
            
            Button(action: onRemove) {
                Image(systemName: "xmark")
                    .font(.system(size: 10, weight: .medium))
            }
        }
        .foregroundColor(.appWhite)
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(isSort ? Color.appDarkYellow : Color.appSignup)
        )
    }
}

struct PlaceListItem: View {
    let place: PlaceModel
    var showFavoriteButton: Bool = false
    var isFavorite: Bool = false
    var onFavoriteToggle: (() -> Void)? = nil
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 12) {
                Image(place.imageName)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .frame(width: 72, height: 72)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
    
                VStack(alignment: .leading, spacing: 6) {
                    Text(place.name)
                        .font(.appInputValueSemibold)
                        .foregroundColor(.appBlack)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    
                    Text("\(place.city), \(place.state)")
                        .font(.appCaption)
                        .foregroundColor(.appTextGray)
                        .lineLimit(1)
                    
                    HStack(spacing: 8) {
                        HStack(spacing: 4) {
                            Image(systemName: "star.fill")
                                .font(.system(size: 12))
                                .foregroundColor(.appDarkYellow)
                            
                            Text(String(format: "%.1f", place.rating))
                                .font(.appCaption)
                                .fontWeight(.medium)
                                .foregroundColor(.appBlack)
                        }
                        
                        Text("(120 reviews)")
                            .font(.appCaption)
                            .foregroundColor(.appTextGray)
                        
                        if place.isPopular {
                            Text("• Popular")
                                .font(.appCaption)
                                .foregroundColor(.appSignup)
                                .fontWeight(.medium)
                        }
                        
                        Spacer()
                    }
                }
                
                HStack(spacing: 8) {
                    if showFavoriteButton {
                        Button(action: {
                            onFavoriteToggle?()
                        }) {
                            Image(systemName: isFavorite ? "heart.fill" : "heart")
                                .font(.system(size: 16, weight: .medium))
                                .foregroundColor(isFavorite ? .red : .appDarkGray)
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                    
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.appDarkGray)
                }
            }
            .padding(16)
        }
        .buttonStyle(PlainButtonStyle())
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.appWhite)
                .shadow(color: .black.opacity(0.05), radius: 4, x: 0, y: 2)
        )
    }
}

struct FilterSheet: View {
    @Binding var selectedFilters: Set<String>
    @Binding var selectedSort: String
    let filterOptions: [String]
    let sortOptions: [String]
    
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                HStack {
                    Button("Cancel") {
                        dismiss()
                    }
                    .foregroundColor(.appSignup)
                    
                    Spacer()
                    
                    Text("Filters & Sort")
                        .font(.appSecondaryTitleSemibold)
                        .foregroundColor(.appBlack)
                    
                    Spacer()
                    
                    Button("Done") {
                        dismiss()
                    }
                    .font(.appInputValueSemibold)
                    .foregroundColor(.appSignup)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
                .background(Color.appWhite)
                
                ScrollView {
                    VStack(spacing: 24) {
                        VStack(alignment: .leading, spacing: 16) {
                            HStack {
                                Text("Filters")
                                    .font(.appSecondaryTitleSemibold)
                                    .foregroundColor(.appBlack)
                                Spacer()
                            }
                            
                            VStack(spacing: 12) {
                                ForEach(filterOptions, id: \.self) { filter in
                                    FilterOptionRow(
                                        title: filter,
                                        isSelected: selectedFilters.contains(filter)
                                    ) {
                                        if selectedFilters.contains(filter) {
                                            selectedFilters.remove(filter)
                                        } else {
                                            selectedFilters.insert(filter)
                                        }
                                    }
                                }
                            }
                        }
                        .padding(20)
                        .background(Color.appWhite)
                        .cornerRadius(16)
                        VStack(alignment: .leading, spacing: 16) {
                            HStack {
                                Text("Sort By")
                                    .font(.appSecondaryTitleSemibold)
                                    .foregroundColor(.appBlack)
                                Spacer()
                            }
                            
                            VStack(spacing: 12) {
                                ForEach(sortOptions, id: \.self) { sort in
                                    FilterOptionRow(
                                        title: sort,
                                        isSelected: selectedSort == sort
                                    ) {
                                        selectedSort = sort
                                    }
                                }
                            }
                        }
                        .padding(20)
                        .background(Color.appWhite)
                        .cornerRadius(16)
                        Button("Clear All Filters") {
                            selectedFilters.removeAll()
                            selectedSort = "User Rating"
                        }
                        .font(.appInputValueSemibold)
                        .foregroundColor(.appError)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Color.appWhite)
                        .cornerRadius(16)
                        Color.clear
                            .frame(height: 50)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 20)
                }
                .background(Color.appBackgroundGray)
            }
        }
    }
}

struct FilterOptionRow: View {
    let title: String
    let isSelected: Bool
    let onTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            HStack {
                Text(title)
                    .font(.appInputValueRegular)
                    .foregroundColor(.appBlack)
                
                Spacer()
                
                if isSelected {
                    Image(systemName: "checkmark")
                        .foregroundColor(.appSignup)
                        .font(.system(size: 16, weight: .semibold))
                }
            }
            .padding(.vertical, 8)
            .contentShape(Rectangle())
        }
        .buttonStyle(PlainButtonStyle())
    }
}

struct ExploreScreen_Previews: PreviewProvider {
    static var previews: some View {
        ExploreScreen(selectedTab: .constant(2), navigationPath: .constant(NavigationPath()))
            .preferredColorScheme(.light)
    }
}
