import SwiftUI
import MapKit

struct SuggestedPlacesView: View {
    @EnvironmentObject var viewModel: AuthViewModel
    @StateObject private var placesManager = PlacesDataManager()
    @State private var searchText = ""
    @State private var filteredPlaces: [PlaceModel] = []
    @Binding var selectedTab: Int
    @Binding var navigationPath: NavigationPath
    @Environment(\.presentationMode) var presentationMode
    
    var body: some View {
        VStack(spacing: 0) {
        HStack {
                Button(action: {
                selectedTab = 0
                   
                    if navigationPath.isEmpty {
                        presentationMode.wrappedValue.dismiss()
                    } else {
                       
                        navigationPath.removeLast()
                    }
                }) {
                    HStack(spacing: 4) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 18, weight: .semibold))
                        Text("Back")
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
                    Text("Back")
                }
                .opacity(0)
            }
            .padding(.horizontal, 20)
            .padding(.top, getSafeAreaTop() + 12)
            .padding(.bottom, 16)
            .background(Color.appWhite)
            .shadow(color: Color.black.opacity(0.05), radius: 2, x: 0, y: 2)
            
            // Search bar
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
                        // Suggested for you section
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
                                            // Navigate to place detail
                                            navigationPath.append(NavigationDestination.place(place))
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
                                  
                                    navigationPath.append(NavigationDestination.place(place))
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
                                       
                                        navigationPath.append(NavigationDestination.place(place))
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
        .background(Color.appBackgroundGray)
        .navigationBarHidden(true)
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


struct SuggestedPlaceCard: View {
    let place: PlaceModel
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Image(place.imageName)
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(width: 200, height: 120)
                .clipped()
                .cornerRadius(12, corners: [.topLeft, .topRight])
            
            VStack(alignment: .leading, spacing: 4) {
                Text(place.name)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.appBlack)
                    .lineLimit(2)
                
                Text(place.category.rawValue)
                    .font(.system(size: 13))
                    .foregroundColor(.appDarkGray)
                
                HStack {
                    Image(systemName: "star.fill")
                        .font(.system(size: 11))
                        .foregroundColor(.yellow)
                    
                    Text(String(format: "%.1f", place.rating))
                        .font(.system(size: 13))
                        .foregroundColor(.appDarkGray)
                }
            }
            .padding(12)
            .frame(width: 200, alignment: .leading)
            .background(Color.appWhite)
            .cornerRadius(12, corners: [.bottomLeft, .bottomRight])
        }
        .background(Color.appWhite)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.appSignup.opacity(0.3), lineWidth: 1.5)
        )
        .shadow(color: Color.black.opacity(0.08), radius: 6, x: 0, y: 3)
    }
}


struct PopularPlaceRow: View {
    let place: PlaceModel
    
    var body: some View {
        HStack {
            Image(place.imageName)
                .resizable()
                .aspectRatio(contentMode: .fill)
                .frame(width: 60, height: 60)
                .clipped()
                .cornerRadius(8)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(place.name)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.appBlack)
                    .lineLimit(1)
                
                Text(place.fullLocation)
                    .font(.system(size: 13))
                    .foregroundColor(.appDarkGray)
                
                HStack {
                    Image(systemName: "star.fill")
                        .font(.system(size: 11))
                        .foregroundColor(.yellow)
                    
                    Text(String(format: "%.1f", place.rating))
                        .font(.system(size: 12))
                        .foregroundColor(.appDarkGray)
                    
                    Spacer()
                    
                    Text(place.category.rawValue)
                        .font(.system(size: 11))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .background(Color.appSignup.opacity(0.1))
                        .cornerRadius(4)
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
        .shadow(color: Color.black.opacity(0.05), radius: 2, x: 0, y: 1)
    }
}


struct SuggestedPlacesView_Previews: PreviewProvider {
    static var previews: some View {
        NavigationStack {
            SuggestedPlacesView(selectedTab: .constant(0), navigationPath: .constant(NavigationPath()))
                .environmentObject(AuthViewModel())
        }
    }
}
