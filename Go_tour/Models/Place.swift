//
//  Event.swift
//  Go_tour
//
//  Created by Chathuri Maduka on 2025-08-25.
//

import Foundation
import CoreLocation


struct PlaceModel: Codable, Identifiable, Hashable {
    let id = UUID()
    let name: String
    let category: PlaceCategory
    let description: String
    let imageName: String
    let coordinate: Coordinate
    let city: String
    let state: String
    let rating: Double
    let isPopular: Bool
    
    private enum CodingKeys: String, CodingKey {
        case name, category, description, imageName, coordinate, city, state, rating, isPopular
    }
    
   
    func hash(into hasher: inout Hasher) {
        hasher.combine(name)
        hasher.combine(city)
        hasher.combine(state)
    }
    
    static func == (lhs: PlaceModel, rhs: PlaceModel) -> Bool {
        return lhs.name == rhs.name && lhs.city == rhs.city && lhs.state == rhs.state
    }
}


struct Coordinate: Codable {
    let latitude: Double
    let longitude: Double
    
    var clLocationCoordinate2D: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

enum PlaceCategory: String, Codable, CaseIterable {
    case museum = "Museum"
    case park = "Park"
    case restaurant = "Restaurant"
    case landmark = "Landmark"
    case shopping = "Shopping"
    case entertainment = "Entertainment"
    case beach = "Beach"
    case nature = "Nature"
    
    var icon: String {
        switch self {
        case .museum: return "building.columns"
        case .park: return "tree"
        case .restaurant: return "fork.knife"
        case .landmark: return "location"
        case .shopping: return "bag"
        case .entertainment: return "theatermasks"
        case .beach: return "sun.max"
        case .nature: return "leaf"
        }
    }
    
    var color: String {
        switch self {
        case .museum: return "blue"
        case .park: return "green"
        case .restaurant: return "orange"
        case .landmark: return "red"
        case .shopping: return "purple"
        case .entertainment: return "pink"
        case .beach: return "cyan"
        case .nature: return "mint"
        }
    }
}


extension PlaceModel {
    var fullLocation: String {
        return "\(city), \(state)"
    }
    
    var clLocation: CLLocation {
        return CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
    }
}
