import CoreData
import Foundation

// MARK: - Core Data Stack
class PersistenceController {
    static let shared = PersistenceController()

    lazy var container: NSPersistentContainer = {
        let container = NSPersistentContainer(name: "PlacesDataModel")
        container.loadPersistentStores(completionHandler: { (storeDescription, error) in
            if let error = error as NSError? {
                fatalError("Unresolved error \(error), \(error.userInfo)")
            }
        })
        return container
    }()

    init(inMemory: Bool = false) {
        if inMemory {
            container.persistentStoreDescriptions.first!.url = URL(fileURLWithPath: "/dev/null")
        }
    }

    func save() {
        let context = container.viewContext
        if context.hasChanges {
            do {
                try context.save()
            } catch {
                let nsError = error as NSError
                fatalError("Unresolved error \(nsError), \(nsError.userInfo)")
            }
        }
    }
}

// MARK: - Helper Extensions for PlaceEntity
extension PersistenceController {
    
    // Helper method to create PlaceEntity from PlaceModel
    static func createPlaceEntity(from place: PlaceModel, in context: NSManagedObjectContext) -> NSManagedObject {
        let entity = NSEntityDescription.entity(forEntityName: "PlaceEntity", in: context)!
        let placeEntity = NSManagedObject(entity: entity, insertInto: context)
        
        placeEntity.setValue(UUID(), forKey: "id")
        placeEntity.setValue(place.name, forKey: "name")
        placeEntity.setValue(place.category.rawValue, forKey: "category")
        placeEntity.setValue(place.description, forKey: "placeDescription")
        placeEntity.setValue(place.imageName, forKey: "imageName")
        placeEntity.setValue(place.coordinate.latitude, forKey: "latitude")
        placeEntity.setValue(place.coordinate.longitude, forKey: "longitude")
        placeEntity.setValue(place.city, forKey: "city")
        placeEntity.setValue(place.state, forKey: "state")
        placeEntity.setValue(place.rating, forKey: "rating")
        placeEntity.setValue(place.isPopular, forKey: "isPopular")
        
        return placeEntity
    }
    
    // Helper method to convert NSManagedObject to PlaceModel
    static func placeModel(from managedObject: NSManagedObject) -> PlaceModel {
        let name = managedObject.value(forKey: "name") as? String ?? ""
        let categoryString = managedObject.value(forKey: "category") as? String ?? "Museum"
        let category = PlaceCategory(rawValue: categoryString) ?? .museum
        let description = managedObject.value(forKey: "placeDescription") as? String ?? ""
        let imageName = managedObject.value(forKey: "imageName") as? String ?? ""
        let latitude = managedObject.value(forKey: "latitude") as? Double ?? 0.0
        let longitude = managedObject.value(forKey: "longitude") as? Double ?? 0.0
        let city = managedObject.value(forKey: "city") as? String ?? ""
        let state = managedObject.value(forKey: "state") as? String ?? ""
        let rating = managedObject.value(forKey: "rating") as? Double ?? 0.0
        let isPopular = managedObject.value(forKey: "isPopular") as? Bool ?? false
        
        return PlaceModel(
            name: name,
            category: category,
            description: description,
            imageName: imageName,
            coordinate: Coordinate(latitude: latitude, longitude: longitude),
            city: city,
            state: state,
            rating: rating,
            isPopular: isPopular
        )
    }
}
