import SwiftUI
import MapKit


struct SuggestedPlacesView: View {
    @StateObject private var placesManager = PlacesDataManager()
    @State private var searchText = ""
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Header
                VStack(alignment: .leading, spacing: 16) {
                    HStack {
                        VStack(alignment: .leading) {
                            Text("Good Evening! Explorer")
                                .font(.title2)
                                .fontWeight(.medium)
                        }
                        
                        Spacer()
                        
                        // Profile and notification icons
                        HStack(spacing: 12) {
                            Button(action: {
                                // Profile action
                            }) {
                                Image(systemName: "person.circle.fill")
                                    .font(.title2)
                                    .foregroundColor(.gray)
                            }
                            
                            Button(action: {
                                // Notification action
                            }) {
                                Image(systemName: "bell")
                                    .font(.title2)
                                    .foregroundColor(.black)
                            }
                        }
                    }
                    
                    // Search bar
                    HStack {
                        Image(systemName: "magnifyingglass")
                            .foregroundColor(.gray)
                        
                        TextField("Search places...", text: $searchText)
                            .textFieldStyle(PlainTextFieldStyle())
                    }
                    .padding()
                    .background(Color.gray.opacity(0.1))
                    .cornerRadius(12)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(Color.cyan, lineWidth: 2)
                    )
                }
                .padding(.horizontal)
                .padding(.top)
                
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 20) {
                        // Suggested for you section
                        VStack(alignment: .leading, spacing: 16) {
                            HStack {
                                Text("Suggested for you")
                                    .font(.title2)
                                    .fontWeight(.semibold)
                                
                                Spacer()
                                
                                Button("Refresh") {
                                    placesManager.refreshSuggestions()
                                }
                                .font(.caption)
                                .foregroundColor(.cyan)
                            }
                            
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 16) {
                                    ForEach(placesManager.suggestedPlaces.prefix(4)) { place in
                                        SuggestedPlaceCard(place: place)
                                    }
                                }
                                .padding(.horizontal)
                            }
                        }
                        
                        // Categories section
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Explore by Category")
                                .font(.title2)
                                .fontWeight(.semibold)
                                .padding(.horizontal)
                            
                            LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 2), spacing: 16) {
                                ForEach(PlaceCategory.allCases, id: \.self) { category in
                                    CategoryCard(
                                        category: category,
                                        places: placesManager.getPlaces(by: category)
                                    )
                                }
                            }
                            .padding(.horizontal)
                        }
                        
                        // Popular destinations
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Popular Destinations")
                                .font(.title2)
                                .fontWeight(.semibold)
                                .padding(.horizontal)
                            
                            ForEach(placesManager.places.filter { $0.isPopular }.prefix(5)) { place in
                                PopularPlaceRow(place: place)
                                    .padding(.horizontal)
                            }
                        }
                    }
                    .padding(.vertical)
                }
                
                Spacer()
                
                // Bottom navigation
                HStack {
                    SharedTabBarButton(icon: "house.fill", title: "Home", isSelected: true) { }
                    SharedTabBarButton(icon: "magnifyingglass", title: "Explore", isSelected: false) { }
                    SharedTabBarButton(icon: "map", title: "Map", isSelected: false) { }
                    SharedTabBarButton(icon: "calendar", title: "Trips", isSelected: false) { }
                    SharedTabBarButton(icon: "person", title: "Profile", isSelected: false) { }
                }
                .padding()
                .background(Color.white)
            }
            .background(Color(.systemGroupedBackground))
        }
    }
}

struct SuggestedPlaceCard: View {
    let place: PlaceModel
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Real image from assets
            Image(place.imageName)
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(width: 200, height: 120)
                .clipped()
                .cornerRadius(12)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(place.name)
                    .font(.headline)
                    .lineLimit(2)
                
                Text(place.category.rawValue)
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                HStack {
                    Image(systemName: "star.fill")
                        .font(.caption)
                        .foregroundColor(.yellow)
                    
                    Text(String(format: "%.1f", place.rating))
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .frame(width: 200)
        .padding()
        .background(Color.white)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.cyan, lineWidth: 1)
        )
    }
}

struct PopularPlaceRow: View {
    let place: PlaceModel
    
    var body: some View {
        HStack {
            // Real image from assets
            Image(place.imageName)
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(width: 60, height: 60)
                .clipped()
                .cornerRadius(8)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(place.name)
                    .font(.headline)
                    .lineLimit(1)
                
                Text(place.fullLocation)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                HStack {
                    Image(systemName: "star.fill")
                        .font(.caption)
                        .foregroundColor(.yellow)
                    
                    Text(String(format: "%.1f", place.rating))
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Spacer()
                    
                    Text(place.category.rawValue)
                        .font(.caption)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(Color.blue.opacity(0.1))
                        .cornerRadius(4)
                }
            }
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundColor(.gray)
        }
        .padding()
        .background(Color.white)
        .cornerRadius(12)
    }
}

// MARK: - Preview
struct SuggestedPlacesView_Previews: PreviewProvider {
    static var previews: some View {
        SuggestedPlacesView()
    }
}
