import SwiftUI
import MapKit

struct MapView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @StateObject private var placesManager = PlacesDataManager()
    @ObservedObject var tripViewModel: TripViewModel
    @Binding var selectedTab: Int
    @Binding var navigationPath: NavigationPath
    @State private var searchText = ""
    @State private var searchResults: [PlaceModel] = []
    @State private var isSearching = false
    @State private var region = MKCoordinateRegion(
        center: CLLocationCoordinate2D(latitude: 37.7749, longitude: -122.4194),
        span: MKCoordinateSpan(latitudeDelta: 0.1, longitudeDelta: 0.1)
    )
    @State private var cameraPosition: MapCameraPosition = .region(
        MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: 37.7749, longitude: -122.4194),
            span: MKCoordinateSpan(latitudeDelta: 0.1, longitudeDelta: 0.1)
        )
    )
    
    init(selectedTab: Binding<Int>, navigationPath: Binding<NavigationPath>, tripViewModel: TripViewModel) {
        self._selectedTab = selectedTab
        self._navigationPath = navigationPath
        self.tripViewModel = tripViewModel
    }
    
    var body: some View {
        ZStack {
            Color.appBackgroundGray
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Search Bar
                searchBarSection
                    .padding(.horizontal, 20)
                    .padding(.top, getSafeAreaTop() + 16)
                    .padding(.bottom, 16)
                    .background(Color.appWhite)
                
               
                Map(position: $cameraPosition) {
                    ForEach(annotations, id: \.id) { place in
                        Annotation(place.name, coordinate: CLLocationCoordinate2D(latitude: place.coordinate.latitude, longitude: place.coordinate.longitude)) {
                            Button(action: {
                                navigationPath.append(place)
                            }) {
                                VStack {
                                    Image(systemName: "mappin.circle.fill")
                                        .resizable()
                                        .scaledToFit()
                                        .frame(width: 30, height: 30)
                                        .foregroundColor(.appSignup)
                                    Text(place.name)
                                        .font(.caption)
                                        .foregroundColor(.appBlack)
                                        .lineLimit(1)
                                        .frame(maxWidth: 100)
                                }
                            }
                        }
                    }
                }
                .ignoresSafeArea()
            }
        }
        .navigationBarHidden(true)
        .navigationDestination(for: PlaceModel.self) { place in
            AttractionDetailView(place: place, tripViewModel: tripViewModel)
                .environmentObject(authViewModel)
        }
        .onAppear {
            
            updateMapRegion()
           
            searchResults = placesManager.places
        }
        .onChange(of: searchText) { _, newValue in
            performSearch(query: newValue)
        }
    }
    
    private var annotations: [PlaceModel] {
        isSearching && !searchText.isEmpty ? searchResults : placesManager.places
    }
    
    private var searchBarSection: some View {
        HStack(spacing: 12) {
            Image(systemName: "magnifyingglass")
                .foregroundColor(.appSignup)
                .font(.system(size: 18))
            
            TextField("Search destinations...", text: $searchText)
                .font(.system(size: 16))
                .foregroundColor(.appBlack)
            
            if !searchText.isEmpty {
                Button(action: {
                    searchText = ""
                    isSearching = false
                    searchResults = placesManager.places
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
    
    private func performSearch(query: String) {
        if query.isEmpty {
            isSearching = false
            searchResults = placesManager.places
        } else {
            isSearching = true
            searchResults = placesManager.places.filter { place in
                place.name.localizedCaseInsensitiveContains(query) ||
                place.city.localizedCaseInsensitiveContains(query) ||
                place.state.localizedCaseInsensitiveContains(query) ||
                place.category.rawValue.localizedCaseInsensitiveContains(query)
            }
        }
        updateMapRegion()
    }
    
    private func updateMapRegion() {
        let places = isSearching && !searchText.isEmpty ? searchResults : placesManager.places
        guard !places.isEmpty else { return }
        
        let coordinates = places.map { CLLocationCoordinate2D(latitude: $0.coordinate.latitude, longitude: $0.coordinate.longitude) }
        let latitudes = coordinates.map { $0.latitude }
        let longitudes = coordinates.map { $0.longitude }
        
        guard let minLat = latitudes.min(), let maxLat = latitudes.max(),
              let minLon = longitudes.min(), let maxLon = longitudes.max() else { return }
        
        let centerLat = (minLat + maxLat) / 2
        let centerLon = (minLon + maxLon) / 2
        let latDelta = (maxLat - minLat) * 1.5
        let lonDelta = (maxLon - minLon) * 1.5
        
        let newRegion = MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: centerLat, longitude: centerLon),
            span: MKCoordinateSpan(latitudeDelta: max(latDelta, 0.1), longitudeDelta: max(lonDelta, 0.1))
        )
        
        // Update both region and camera position
        region = newRegion
        cameraPosition = .region(newRegion)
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

#Preview {
    MapView(
        selectedTab: .constant(0),
        navigationPath: .constant(NavigationPath()),
        tripViewModel: TripViewModel(token: "")
    )
        .environmentObject(AuthViewModel())
}
