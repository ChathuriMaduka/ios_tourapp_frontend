//
//  SiriKitSearchHelper.swift
//  Go_tour
//
//  Created by Chathuri Maduka on 2025-09-10.
//


import Foundation
import CoreSpotlight
import UniformTypeIdentifiers
import UIKit
class SpotlightSearchHelper {
    static let shared = SpotlightSearchHelper()
    private let searchableIndex = CSSearchableIndex.default()
    private let activityType = "com.Practiceapp.Gotour.place-search"
    
    private init() {}
    
    func indexPlacesForSearch(_ places: [PlaceModel]) {
        let searchableItems = places.map { place -> CSSearchableItem in
            let attributeSet = CSSearchableItemAttributeSet(itemContentType: UTType.item.identifier)
            attributeSet.title = place.name
            attributeSet.contentDescription = "\(place.city), \(place.state) - \(place.category.rawValue)"
            attributeSet.keywords = [place.name, place.city, place.state, place.category.rawValue, place.description]
            if let image = UIImage(named: place.imageName) {
                attributeSet.thumbnailData = image.jpegData(compressionQuality: 0.5)
            }
            
    
            let userActivity = NSUserActivity(activityType: activityType)
            userActivity.title = place.name
            userActivity.userInfo = ["placeId": place.id.uuidString]
            userActivity.isEligibleForSearch = true
            userActivity.isEligibleForPrediction = true
            userActivity.persistentIdentifier = place.id.uuidString // Use uuidString as a unique String
            
            let item = CSSearchableItem(
                uniqueIdentifier: place.id.uuidString,
                domainIdentifier: "places",
                attributeSet: attributeSet
            )
            
            item.expirationDate = Date.distantFuture
            
    
            
            return item
        }
        

        searchableIndex.indexSearchableItems(searchableItems, completionHandler: { error in
            if let error = error {
                print("Indexing error: \(error.localizedDescription)")
            } else {
                print("Successfully indexed \(places.count) places at \(Date())")
            }
        })
    }
    
    func deindexAllPlaces() {
        searchableIndex.deleteSearchableItems(withDomainIdentifiers: ["places"], completionHandler: { error in
            if let error = error {
                print("Deindexing error: \(error.localizedDescription)")
            }
        })
    }
}
