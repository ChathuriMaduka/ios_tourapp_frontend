import Foundation
import CoreData
import UIKit

//coredata
class PlacesDataManager: ObservableObject {
    private let persistenceController = PersistenceController.shared
    @Published var places: [PlaceModel] = []
    @Published var suggestedPlaces: [PlaceModel] = []
    @Published var favoritePlaceIds: Set<UUID> = []
    
    private var context: NSManagedObjectContext {
        persistenceController.container.viewContext
    }
    
    init() {
        loadFavoritesFromUserDefaults()
        loadPlacesFromCoreData()
        if places.isEmpty {
            seedInitialData()
        }
        generateSuggestedPlaces()
    }
    
    
    private func findImageName(for baseName: String) -> String {
        let possibleNames = [
            baseName,
            "Image/\(baseName)",
            baseName.lowercased(),
            baseName.uppercased(),
            baseName.replacingOccurrences(of: " ", with: "_"),
            baseName.replacingOccurrences(of: " ", with: "-"),
            baseName.replacingOccurrences(of: " ", with: "")
        ]
        
        for name in possibleNames {
            if UIImage(named: name) != nil {
                print("Found image: \(name) for \(baseName)")
                return name
            }
        }
        
        print("Image not found for: \(baseName), using fallback")
        return "images"
    }
    
    //operation of core data
    
    func loadPlacesFromCoreData() {
        let request = NSFetchRequest<NSManagedObject>(entityName: "PlaceEntity")
        request.sortDescriptors = [NSSortDescriptor(key: "name", ascending: true)]
        
        do {
            let placeEntities = try context.fetch(request)
            places = placeEntities.map { PersistenceController.placeModel(from: $0) }
        } catch {
            print("Error loading places: \(error)")
            // If Core Data fails, use in-memory data
            places = createInitialUSAPlaces()
        }
    }
    
    func savePlace(_ place: PlaceModel) {
        _ = PersistenceController.createPlaceEntity(from: place, in: context)
        saveContext()
        loadPlacesFromCoreData()
        generateSuggestedPlaces()
    }
    
    func deletePlace(_ place: PlaceModel) {
        let request = NSFetchRequest<NSManagedObject>(entityName: "PlaceEntity")
        request.predicate = NSPredicate(format: "name == %@", place.name)
        
        do {
            let placeEntities = try context.fetch(request)
            for entity in placeEntities {
                context.delete(entity)
            }
            saveContext()
            loadPlacesFromCoreData()
            generateSuggestedPlaces()
        } catch {
            print("Error deleting place: \(error)")
        }
    }
    
    private func saveContext() {
        do {
            try context.save()
        } catch {
            print("Error saving context: \(error)")
        }
    }
    
    // Favorites Management
    
    func toggleFavorite(_ placeId: UUID) {
        if favoritePlaceIds.contains(placeId) {
            favoritePlaceIds.remove(placeId)
        } else {
            favoritePlaceIds.insert(placeId)
        }
        saveFavoritesToUserDefaults()
    }
    
    func isFavorite(_ placeId: UUID) -> Bool {
        return favoritePlaceIds.contains(placeId)
    }
    
    func addToFavorites(_ placeId: UUID) {
        favoritePlaceIds.insert(placeId)
        saveFavoritesToUserDefaults()
    }
    
    func removeFromFavorites(_ placeId: UUID) {
        favoritePlaceIds.remove(placeId)
        saveFavoritesToUserDefaults()
    }
    
    func getFavoritePlaces() -> [PlaceModel] {
        return places.filter { favoritePlaceIds.contains($0.id) }
    }
    
    private func saveFavoritesToUserDefaults() {
        let favoriteStrings = favoritePlaceIds.map { $0.uuidString }
        UserDefaults.standard.set(favoriteStrings, forKey: "FavoritePlaces")
    }
    
    private func loadFavoritesFromUserDefaults() {
        if let favoriteStrings = UserDefaults.standard.array(forKey: "FavoritePlaces") as? [String] {
            favoritePlaceIds = Set(favoriteStrings.compactMap { UUID(uuidString: $0) })
        }
    }
    
    // suggected places
    
    private func generateSuggestedPlaces() {
        let popularPlaces = places.filter { $0.isPopular }
        let highRatedPlaces = places.filter { $0.rating >= 4.7 }
        
        var suggested = Set<PlaceModel>()
        suggested.formUnion(Array(popularPlaces.prefix(4)))
        suggested.formUnion(Array(highRatedPlaces.prefix(3)))
        
        suggestedPlaces = Array(suggested).shuffled().prefix(6).map { $0 }
    }
    //search
    func getPlaces(by category: PlaceCategory) -> [PlaceModel] {
        return places.filter { $0.category == category }
    }
    
    func getPlaces(in state: String) -> [PlaceModel] {
        return places.filter { $0.state.lowercased() == state.lowercased() }
    }
    
    func searchPlaces(query: String) -> [PlaceModel] {
        guard !query.isEmpty else { return places }
        
        return places.filter { place in
            place.name.lowercased().contains(query.lowercased()) ||
            place.city.lowercased().contains(query.lowercased()) ||
            place.state.lowercased().contains(query.lowercased()) ||
            place.description.lowercased().contains(query.lowercased())
        }
    }
    //refesh
    func refreshSuggestions() {
        generateSuggestedPlaces()
    }
    
    private func seedInitialData() {
        let initialPlaces = createInitialUSAPlaces()
        
        for place in initialPlaces {
            _ = PersistenceController.createPlaceEntity(from: place, in: context)
        }
        
        saveContext()
        loadPlacesFromCoreData()
    }
    
    private func createInitialUSAPlaces() -> [PlaceModel] {
        return [
            PlaceModel(
                name: "Statue of Liberty",
                category: .landmark,
                description: "Iconic symbol of freedom and democracy",
                imageName: findImageName(for: "statue_liberty"),
                coordinate: Coordinate(latitude: 40.6892, longitude: -74.0445),
                city: "New York",
                state: "NY",
                rating: 4.8,
                isPopular: true
            ),
            PlaceModel(
                name: "Golden Gate Bridge",
                category: .landmark,
                description: "Iconic suspension bridge in San Francisco",
                imageName: findImageName(for: "golden_gate"),
                coordinate: Coordinate(latitude: 37.8199, longitude: -122.4783),
                city: "San Francisco",
                state: "CA",
                rating: 4.8,
                isPopular: true
            ),
            PlaceModel(
                name: "Grand Canyon National Park",
                category: .nature,
                description: "One of the world's most famous natural wonders",
                imageName: findImageName(for: "grand_canyon"),
                coordinate: Coordinate(latitude: 36.1069, longitude: -112.1129),
                city: "Grand Canyon",
                state: "AZ",
                rating: 4.9,
                isPopular: true
            ),
            PlaceModel(
                name: "Central Park",
                category: .park,
                description: "Large public park in Manhattan",
                imageName: findImageName(for: "central_park"),
                coordinate: Coordinate(latitude: 40.7829, longitude: -73.9654),
                city: "New York",
                state: "NY",
                rating: 4.7,
                isPopular: true
            ),
            PlaceModel(
                name: "Metropolitan Museum of Art",
                category: .museum,
                description: "World-renowned art museum",
                imageName: findImageName(for: "metropolitan_museum"),
                coordinate: Coordinate(latitude: 40.7794, longitude: -73.9632),
                city: "New York",
                state: "NY",
                rating: 4.9,
                isPopular: true
            ),
            PlaceModel(
                name: "Hollywood Walk of Fame",
                category: .entertainment,
                description: "Famous sidewalk with celebrity stars",
                imageName: findImageName(for: "hollywood_walk"),
                coordinate: Coordinate(latitude: 34.1016, longitude: -118.3267),
                city: "Los Angeles",
                state: "CA",
                rating: 4.2,
                isPopular: true
            ),
            PlaceModel(
                name: "Yosemite National Park",
                category: .nature,
                description: "Famous national park with waterfalls and granite cliffs",
                imageName: findImageName(for: "yosemite_park"),
                coordinate: Coordinate(latitude: 37.8651, longitude: -119.5383),
                city: "Yosemite Valley",
                state: "CA",
                rating: 4.9,
                isPopular: true
            ),
            PlaceModel(
                name: "Times Square",
                category: .entertainment,
                description: "Bright lights and Broadway shows",
                imageName: findImageName(for: "times_square"),
                coordinate: Coordinate(latitude: 40.7580, longitude: -73.9855),
                city: "New York",
                state: "NY",
                rating: 4.3,
                isPopular: true
            )
        ]
    }
}
