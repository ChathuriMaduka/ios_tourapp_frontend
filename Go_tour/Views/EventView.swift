//
//  EventView.swift
//  Go_tour
//
//  Created by Chathuri Maduka on 2025-08-25.
//

import SwiftUI
struct EventView: View {
    @StateObject private var viewModel = EventViewModel()
    
    var body: some View {
        NavigationView {
            VStack {
                if viewModel.isLoading {
                    ProgressView("Loading...")
                } else if let errorMessage = viewModel.errorMessage {
                    Text(errorMessage)
                        .foregroundColor(.red)
                        .padding()
                } else {
                    Form {
                        Section(header: Text("Add New Event")) {
                            TextField("Event Title", text: $viewModel.title)
                            DatePicker("Start Date", selection: $viewModel.startDate, displayedComponents: [.date, .hourAndMinute])
                            DatePicker("End Date", selection: $viewModel.endDate, displayedComponents: [.date, .hourAndMinute])
                            Button("Add Event") {
                                viewModel.addEvent()
                            }
                            .disabled(viewModel.title.isEmpty || viewModel.startDate >= viewModel.endDate)
                        }
                        
                        Section(header: Text("Upcoming Events")) {
                            List(viewModel.events) { event in
                                VStack(alignment: .leading) {
                                    Text(event.title)
                                        .font(.headline)
                                    Text("Start: \(event.startDate, formatter: dateFormatter)")
                                    Text("End: \(event.endDate, formatter: dateFormatter)")
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Trips Events")
            .onAppear {
                viewModel.requestAccess()
            }
        }
    }
}

private let dateFormatter: DateFormatter = {
    let formatter = DateFormatter()
    formatter.dateStyle = .medium
    formatter.timeStyle = .short
    return formatter
}()

struct EventView_Previews: PreviewProvider {
    static var previews: some View {
        EventView()
    }
}
