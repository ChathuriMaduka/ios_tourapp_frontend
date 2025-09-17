//
//  Event.swift
//  Go_tour
//
//  Created by Chathuri Maduka on 2025-08-25.
//

import Foundation

struct Event: Identifiable {
    let id = UUID()
    let title: String
    let startDate: Date
    let endDate: Date
}
