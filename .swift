//
//  Place+CoreDataProperties.swift
//  Go_tour
//
//  Created by Chathuri Maduka on 2025-08-27.
//
//

import Foundation
import CoreData


extension Place {

    @nonobjc public class func fetchRequest() -> NSFetchRequest<Place> {
        return NSFetchRequest<Place>(entityName: "Place")
    }

    @NSManaged public var name: String?
    @NSManaged public var category: String?
    @NSManaged public var location: String?

}

extension Place : Identifiable {

}
