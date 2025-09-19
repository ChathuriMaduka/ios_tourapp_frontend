//
//  SiriKitSearchHelper.swift
//  Go_tour
//
//  Created by Chathuri Maduka on 2025-09-10.
//

import Foundation
import CoreSpotlight
import MobileCoreServices
import Intents



class SiriKitSearchHelper {
    static let shared = SiriKitSearchHelper()
    
    
    func indexPlacesForSearch(_ places: [PlaceModel]) {
        var searchableItems: [CSSearchableItem] = []
        
        for place in places {
            let attributeSet = CSSearchableItemAttributeSet(contentType: .content)
            attributeSet.title = place.name
            attributeSet.contentDescription = "\(place.description)\n\(place.city), \(place.state)"
            attributeSet.keywords = [place.category.rawValue, place.city, place.state, "tourism", "travel"]
            attributeSet.rating = NSNumber(value: place.rating)
            
            attributeSet.city = place.city
            attributeSet.stateOrProvince = place.state
            attributeSet.country = "Sri Lanka"
            
           
            let searchableItem = CSSearchableItem(
                uniqueIdentifier: place.id.uuidString,
                domainIdentifier: "com.yourapp.places",
                attributeSet: attributeSet
            )
            
            searchableItems.append(searchableItem)
        }
        
    CSSearchableIndex.default().indexSearchableItems(searchableItems) { error in
            if let error = error {
                print("Error indexing places: \(error.localizedDescription)")
            } else {
                print("Successfully indexed \(searchableItems.count) places for search")
            }
        }
    }
    

    func donateSearchActivity(for place: PlaceModel) {
        let activity = NSUserActivity(activityType: "com.yourapp.viewPlace")
        activity.title = "View \(place.name)"
        activity.userInfo = ["placeId": place.id.uuidString]
        activity.isEligibleForSearch = true
        activity.isEligibleForPrediction = true
        activity.persistentIdentifier = place.id.uuidString
        
        let attributes = CSSearchableItemAttributeSet(contentType: .content)
        attributes.title = place.name
        attributes.contentDescription = place.description
        attributes.keywords = [place.category.rawValue, place.city]
        
        activity.contentAttributeSet = attributes
        activity.becomeCurrent()
    }
    
    func handleSearchContinuation(userActivity: NSUserActivity) -> String? {
        guard userActivity.activityType == CSSearchableItemActionType,
              let uniqueIdentifier = userActivity.userInfo?[CSSearchableItemActivityIdentifier] as? String else {
            return nil
        }
        return uniqueIdentifier
    }
}
