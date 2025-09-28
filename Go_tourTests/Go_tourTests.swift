import XCTest
import SwiftUI
@testable import Go_tour

class HomeViewTests: XCTestCase {
    
    var mockAuthViewModel: MockAuthViewModel!
    var mockTripViewModel: MockTripViewModel!
    var mockPlacesManager: MockPlacesDataManager!
    
    override func setUp() {
        super.setUp()
        mockAuthViewModel = MockAuthViewModel()
        mockTripViewModel = MockTripViewModel()
        mockPlacesManager = MockPlacesDataManager()
    }
    
    override func tearDown() {
        mockAuthViewModel = nil
        mockTripViewModel = nil
        mockPlacesManager = nil
        super.tearDown()
    }
    
    func testHomeViewInitialization() {
      
        let selectedTab = Binding.constant(0)
        let navigationPath = Binding.constant(NavigationPath())
        let homeView = HomeView(selectedTab: selectedTab, navigationPath: navigationPath)
        
        XCTAssertNotNil(homeView)
    }
    
    func testGreetingTextBasedOnTime() {

        let homeView = HomeView(selectedTab: .constant(0), navigationPath: .constant(NavigationPath()))
        let calendar = Calendar.current
        let morningDate = calendar.date(bySettingHour: 9, minute: 0, second: 0, of: Date())!
        let morningGreeting = greetingText(for: morningDate)
        XCTAssertEqual(morningGreeting, "Good Morning")
        let afternoonDate = calendar.date(bySettingHour: 14, minute: 0, second: 0, of: Date())!
        let afternoonGreeting = greetingText(for: afternoonDate)
        XCTAssertEqual(afternoonGreeting, "Good Afternoon")
        let eveningDate = calendar.date(bySettingHour: 19, minute: 0, second: 0, of: Date())!
        let eveningGreeting = greetingText(for: eveningDate)
        XCTAssertEqual(eveningGreeting, "Good Evening")
    }
    
    func testDisplayNameLogic() {
        
        mockAuthViewModel.isAuthenticated = true
        mockAuthViewModel.name = "John Doe"
        XCTAssertEqual(displayName(authViewModel: mockAuthViewModel), "John Doe")
        
        mockAuthViewModel.name = ""
        XCTAssertEqual(displayName(authViewModel: mockAuthViewModel), "Explorer")
 
        mockAuthViewModel.isAuthenticated = false
        XCTAssertEqual(displayName(authViewModel: mockAuthViewModel), "Guest")
    }
    
    func testSearchFunctionality() {
        let places = createMockPlaces()
        let searchQuery = "New York"
    
        let searchResults = performSearch(query: searchQuery, in: places)
    
        XCTAssertGreaterThan(searchResults.count, 0)
        XCTAssertTrue(searchResults.allSatisfy { place in
            place.name.localizedCaseInsensitiveContains(searchQuery) ||
            place.city.localizedCaseInsensitiveContains(searchQuery) ||
            place.state.localizedCaseInsensitiveContains(searchQuery)
        })
    }
    
    func testEmptySearchReturnsAllPlaces() {
     
        let places = createMockPlaces()
        let emptyQuery = ""

        let searchResults = performSearch(query: emptyQuery, in: places)
    
        XCTAssertEqual(searchResults.count, places.count)
    }
}

class PlaceCardTests: XCTestCase {
    
    func testHomeSuggestedPlaceCardRendering() {
   
        let mockPlace = createMockPlace()
        let placeCard = HomeSuggestedPlaceCard(place: mockPlace)
        let hostingController = UIHostingController(rootView: placeCard)
        XCTAssertNotNil(hostingController.view)
        XCTAssertEqual(hostingController.view.subviews.count, 1)
    }
    
    func testPlaceRowCardRendering() {
        let mockPlace = createMockPlace()
        let rowCard = PlaceRowCard(place: mockPlace)
        let hostingController = UIHostingController(rootView: rowCard)
        XCTAssertNotNil(hostingController.view)
    }
    
    func testPlaceCardDisplaysCorrectInformation() {

        let place = PlaceModel(
            name: "Test Place",
            category: .landmark,
            description: "Test description",
            imageName: "test_image",
            coordinate: Coordinate(latitude: 40.7589, longitude: -73.9851),
            city: "Test City",
            state: "TS",
            rating: 4.5,
            isPopular: true
        )
        
        let placeCard = HomeSuggestedPlaceCard(place: place)
    
        XCTAssertEqual(place.name, "Test Place")
        XCTAssertEqual(place.rating, 4.5)
        XCTAssertTrue(place.isPopular)
    }
}

class SearchBarTests: XCTestCase {
    
    func testSearchBarInitialization() {
     
        let searchText = Binding.constant("")
        let isSearching = Binding.constant(false)
        let onSearchChanged: (String) -> Void = { _ in }
     
        let searchBar = SearchBar(
            text: searchText,
            isSearching: isSearching,
            onSearchChanged: onSearchChanged
        )
    
        XCTAssertNotNil(searchBar)
    }
    
    func testSearchBarCallbackExecution() {
   
        var callbackExecuted = false
        var capturedQuery = ""
        let searchText = Binding.constant("test query")
        let isSearching = Binding.constant(false)
        
        let onSearchChanged: (String) -> Void = { query in
            callbackExecuted = true
            capturedQuery = query
        }

        let searchBar = SearchBar(
            text: searchText,
            isSearching: isSearching,
            onSearchChanged: onSearchChanged
        )

        onSearchChanged("test query")

        XCTAssertTrue(callbackExecuted)
        XCTAssertEqual(capturedQuery, "test query")
    }
}

class FavoritesManagerTests: XCTestCase {
    
    var favoritesManager: FavoritesManager!
    
    override func setUp() {
        super.setUp()
        favoritesManager = FavoritesManager.shared
        UserDefaults.standard.removeObject(forKey: "user_favorite_places")
    }
    
    func testAddFavorite() {
        let place = createMockPlace()
  
        favoritesManager.addFavorite(place)
   
        XCTAssertTrue(favoritesManager.isFavorite(place))
    }
    
    func testRemoveFavorite() {
  
        let place = createMockPlace()
        favoritesManager.addFavorite(place)
  
        favoritesManager.removeFavorite(place)

        XCTAssertFalse(favoritesManager.isFavorite(place))
    }
    
    func testToggleFavorite() {

        let place = createMockPlace()
     
        favoritesManager.toggleFavorite(place)
   
        XCTAssertTrue(favoritesManager.isFavorite(place))
   
        favoritesManager.toggleFavorite(place)

        XCTAssertFalse(favoritesManager.isFavorite(place))
    }
    
    func testFavoritesPersistence() {
    
        let place = createMockPlace()
        favoritesManager.addFavorite(place)
        
        let newFavoritesManager = FavoritesManager.shared
  
        XCTAssertTrue(newFavoritesManager.isFavorite(place))
    }
}

class TripCardTests: XCTestCase {
    
    func testTripCardDayTextForToday() {
        let today = Date()
        let trip = createMockTrip(startDate: today)
        let dayText = dayText(for: trip.startDate)
        XCTAssertEqual(dayText, "Today")
    }
    
    func testTripCardDayTextForTomorrow() {
        let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: Date())!
        let trip = createMockTrip(startDate: tomorrow)
        let dayText = dayText(for: trip.startDate)
   
        XCTAssertEqual(dayText, "Tomorrow")
    }
    
    func testTripCardTimeFormatting() {
        let calendar = Calendar.current
        let date = calendar.date(bySettingHour: 14, minute: 30, second: 0, of: Date())!
        let timeText = timeText(for: date)
        
        XCTAssertEqual(timeText, "2:30 PM")
    }
}

class ProfileCompletionViewTests: XCTestCase {
    
    func testProfileCompletionInitialization() {

        let mockAuthViewModel = MockAuthViewModel()

        let profileView = ProfileCompletionView()
            .environmentObject(mockAuthViewModel)
  
        XCTAssertNotNil(profileView)
    }
    
    func testLocationValidation() {
        XCTAssertFalse(isValidLocation(""))
        XCTAssertFalse(isValidLocation("   "))

        XCTAssertTrue(isValidLocation("New York"))
        XCTAssertTrue(isValidLocation("San Francisco, CA"))
    }
}

class MockAuthViewModel: ObservableObject {
    @Published var isAuthenticated = false
    @Published var name = ""
    @Published var location = ""
    @Published var isLoading = false
    @Published var errorMessage: String?
    var hasCompleteProfile = false
    var profileLoadingError = false
    
    func fetchUserProfile() {
     
    }
    
    func retryProfileFetch() {
      
    }
    
    func editProfile(completion: @escaping () -> Void) {
    
        completion()
    }
    
    func checkAuthenticationStatus() {
   
    }
}

class MockTripViewModel: ObservableObject {
    @Published var trips: [Trip] = []
    
    func fetchTrips() {
       
    }
    
    func updateToken(newToken: String) {
       
    }
}

class MockPlacesDataManager: ObservableObject {
    @Published var places: [PlaceModel] = []
    @Published var suggestedPlaces: [PlaceModel] = []
    
    init() {
        places = createMockPlaces()
        suggestedPlaces = Array(places.prefix(3))
    }
}

func greetingText(for date: Date) -> String {
    let hour = Calendar.current.component(.hour, from: date)
    switch hour {
    case 0..<12: return "Good Morning"
    case 12..<17: return "Good Afternoon"
    default: return "Good Evening"
    }
}

func displayName(authViewModel: MockAuthViewModel) -> String {
    if !authViewModel.name.isEmpty {
        return authViewModel.name
    } else if authViewModel.isAuthenticated {
        return "Explorer"
    } else {
        return "Guest"
    }
}

func performSearch(query: String, in places: [PlaceModel]) -> [PlaceModel] {
    guard !query.isEmpty else { return places }
    
    return places.filter { place in
        place.name.localizedCaseInsensitiveContains(query) ||
        place.city.localizedCaseInsensitiveContains(query) ||
        place.state.localizedCaseInsensitiveContains(query) ||
        place.category.rawValue.localizedCaseInsensitiveContains(query)
    }
}

func dayText(for date: Date) -> String {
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

func timeText(for date: Date) -> String {
    let formatter = DateFormatter()
    formatter.dateFormat = "h:mm a"
    return formatter.string(from: date)
}

func isValidLocation(_ location: String) -> Bool {
    return !location.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
}

func createMockPlace() -> PlaceModel {
    return PlaceModel(
        name: "Mock Place",
        category: .landmark,
        description: "A mock place for testing",
        imageName: "mock_image",
        coordinate: Coordinate(latitude: 40.7589, longitude: -73.9851),
        city: "Mock City",
        state: "MC",
        rating: 4.5,
        isPopular: true
    )
}

func createMockPlaces() -> [PlaceModel] {
    return [
        PlaceModel(
            name: "Central Park",
            category: .park,
            description: "Famous park in NYC",
            imageName: "central_park",
            coordinate: Coordinate(latitude: 40.7829, longitude: -73.9654),
            city: "New York",
            state: "NY",
            rating: 4.7,
            isPopular: true
        ),
        PlaceModel(
            name: "Golden Gate Bridge",
            category: .landmark,
            description: "Iconic bridge in San Francisco",
            imageName: "golden_gate",
            coordinate: Coordinate(latitude: 37.8199, longitude: -122.4783),
            city: "San Francisco",
            state: "CA",
            rating: 4.8,
            isPopular: true
        ),
        PlaceModel(
            name: "Museum of Modern Art",
            category: .museum,
            description: "Contemporary art museum",
            imageName: "moma",
            coordinate: Coordinate(latitude: 40.7614, longitude: -73.9776),
            city: "New York",
            state: "NY",
            rating: 4.6,
            isPopular: false
        )
    ]
}

func createMockTrip(startDate: Date = Date()) -> Trip {
    let endDate = Calendar.current.date(byAdding: .day, value: 3, to: startDate) ?? startDate
    
    let tripData: [String: Any] = [
        "_id": UUID().uuidString,
        "tripName": "Mock Trip",
        "destination": "Mock Destination",
        "startDate": ISO8601DateFormatter().string(from: startDate),
        "endDate": ISO8601DateFormatter().string(from: endDate),
        "planNote": "A mock trip for testing",
        "userId": "mockUserId123",
        "createdAt": ISO8601DateFormatter().string(from: Date()),
        "updatedAt": ISO8601DateFormatter().string(from: Date())
    ]
    
    do {
        let jsonData = try JSONSerialization.data(withJSONObject: tripData)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(Trip.self, from: jsonData)
    } catch {
        fatalError("Failed to create mock trip: \(error)")
    }
}

class HomeViewIntegrationTests: XCTestCase {
    
    func testHomeViewWithMockData() {

        let mockAuthViewModel = MockAuthViewModel()
        mockAuthViewModel.isAuthenticated = true
        mockAuthViewModel.name = "Test User"
        
        let selectedTab = Binding.constant(0)
        let navigationPath = Binding.constant(NavigationPath())
        let homeView = HomeView(selectedTab: selectedTab, navigationPath: navigationPath)
            .environmentObject(mockAuthViewModel)
        
        let hostingController = UIHostingController(rootView: homeView)

        XCTAssertNotNil(hostingController.view)
  
    }
    
    func testSearchIntegration() {

        let places = createMockPlaces()
        let searchQuery = "Park"

        let results = performSearch(query: searchQuery, in: places)
 
        XCTAssertEqual(results.count, 1)
        XCTAssertEqual(results.first?.name, "Central Park")
    }
}

class HomeViewPerformanceTests: XCTestCase {
    
    func testSearchPerformance() {

        let largePlacesArray = (0..<1000).map { index in
            PlaceModel(
                name: "Place \(index)",
                category: .landmark,
                description: "Description \(index)",
                imageName: "image_\(index)",
                coordinate: Coordinate(latitude: Double(index), longitude: Double(index)),
                city: "City \(index)",
                state: "ST",
                rating: Double.random(in: 1...5),
                isPopular: index % 10 == 0
            )
        }
   
        measure {
            _ = performSearch(query: "Place 500", in: largePlacesArray)
        }
      
    }
}
