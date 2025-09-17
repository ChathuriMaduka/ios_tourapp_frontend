//
//  EventViewModel.swift
//  Go_tour
//
//  Created by Chathuri Maduka on 2025-08-25.
//

import SwiftUI
import EventKit

class EventViewModel: ObservableObject {
    @Published var events: [Event] = []
    @Published var title: String = ""
    @Published var startDate = Date()
    @Published var endDate = Date().addingTimeInterval(3600)
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let eventStore = EKEventStore()
    
    func requestAccess() {
        isLoading = true
        eventStore.requestFullAccessToEvents { [weak self] granted, error in
            guard let self = self else { return }
            DispatchQueue.main.async {
                self.isLoading = false
                if granted {
                    self.fetchEvents()
                } else if let error = error {
                    self.errorMessage = error.localizedDescription
                }
            }
        }
    }
    
    func addEvent() {
        guard !title.isEmpty, startDate < endDate else {
            errorMessage = "Please enter a valid title and ensure start date is before end date."
            return
        }
        
        isLoading = true
        let event = EKEvent(eventStore: eventStore)
        event.title = title
        event.startDate = startDate
        event.endDate = endDate
        event.calendar = eventStore.defaultCalendarForNewEvents
        
        do {
            try eventStore.save(event, span: .thisEvent)
            fetchEvents()
            DispatchQueue.main.async { [weak self] in
                self?.title = ""
                self?.startDate = Date()
                self?.endDate = Date().addingTimeInterval(3600)
                self?.errorMessage = nil
            }
        } catch {
            DispatchQueue.main.async { [weak self] in
                self?.errorMessage = error.localizedDescription
            }
        }
        isLoading = false
    }
    
    func fetchEvents() {
        let startDate = Calendar.current.startOfDay(for: Date())
        let endDate = Calendar.current.date(byAdding: .month, value: 1, to: startDate)!
        let predicate = eventStore.predicateForEvents(withStart: startDate, end: endDate, calendars: nil)
        let ekEvents = eventStore.events(matching: predicate)
        DispatchQueue.main.async { [weak self] in
            self?.events = ekEvents.map { Event(title: $0.title, startDate: $0.startDate, endDate: $0.endDate) }
        }
    }
}

