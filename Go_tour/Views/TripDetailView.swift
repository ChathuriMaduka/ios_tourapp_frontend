import SwiftUI

struct TripDetailView: View {
    @ObservedObject var viewModel: TripViewModel
    var trip: Trip
    @State private var isEditing = false
    @State private var editedTripName = ""
    @State private var editedDestination = ""
    @State private var editedStartDate = Date()
    @State private var editedEndDate = Date()
    @State private var editedPlanNote = ""
    @State private var showingDeleteConfirmation = false
    @State private var showingStartDatePicker = false
    @State private var showingEndDatePicker = false
    @Environment(\.presentationMode) var presentationMode

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button(action: {
                    presentationMode.wrappedValue.dismiss()
                }) {
                    Image(systemName: "chevron.left")
                        .foregroundColor(.gray)
                        .font(.system(size: 18, weight: .medium))
                }
                
                Spacer()
                
                Text(isEditing ? "Edit Trip" : "Trip Details")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.black)
                
                Spacer()
                
                if isEditing {
                    Button(action: {
                        saveEdits()
                    }) {
                        Text("Save")
                            .font(.headline)
                            .foregroundColor(.blue)
                    }
                } else {
                    Image(systemName: "chevron.left")
                        .foregroundColor(.clear)
                        .font(.system(size: 18, weight: .medium))
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, 20)

            ScrollView {
                VStack(spacing: 16) {
                    if isEditing {
                        // Use the shared components with different names
                        SharedCustomTextField(placeholder: "Trip Name", text: $editedTripName)
                        
                        SharedCustomTextField(placeholder: "Destination", text: $editedDestination)
                        
                        SharedCustomDateField(placeholder: "Start Date", date: editedStartDate, showingPicker: $showingStartDatePicker)
                        
                        SharedCustomDateField(placeholder: "End Date", date: editedEndDate, showingPicker: $showingEndDatePicker)
                        
                        SharedCustomTextArea(placeholder: "Any initial plan or note", text: $editedPlanNote)
                    } else {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(trip.tripName)
                                .font(.title2)
                                .fontWeight(.bold)
                                .foregroundColor(.black)
                            Text(trip.destination)
                                .font(.body)
                                .foregroundColor(.gray)
                            Text(formatTimeRange(start: trip.startDate, end: trip.endDate))
                                .font(.body)
                                .foregroundColor(.gray)
                            if !trip.planNote.isEmpty {
                                Text(trip.planNote)
                                    .font(.body)
                                    .foregroundColor(.black)
                            }
                        }
                        .padding(.horizontal, 16)
                    }

                    if !isEditing {
                        Button(action: {
                            isEditing = true
                        }) {
                            Text("Edit")
                                .font(.headline)
                                .foregroundColor(.blue)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.blue.opacity(0.15))
                                .cornerRadius(12)
                        }
                        .padding(.horizontal, 16)

                        Button(action: {
                            showingDeleteConfirmation = true
                        }) {
                            Text("Delete")
                                .font(.headline)
                                .foregroundColor(.red)
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.red.opacity(0.15))
                                .cornerRadius(12)
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 8)
                    }
                }
                .padding(.bottom, 100)
            }

            Spacer()
        }
        .background(Color.white)
        .navigationBarHidden(true)
        .alert(isPresented: $showingDeleteConfirmation) {
            Alert(
                title: Text("Confirm Delete"),
                message: Text("Are you sure you want to delete \(trip.tripName)?"),
                primaryButton: .destructive(Text("Delete")) {
                    print("Initiating delete for trip ID: \(trip.id)")
                    viewModel.deleteTrip(tripId: trip.id) { success in
                        DispatchQueue.main.async {
                            if success {
                                print("Trip deleted, dismissing view")
                                presentationMode.wrappedValue.dismiss()
                            } else {
                                print("Delete failed: \(String(describing: viewModel.errorMessage))")
                            }
                        }
                    }
                },
                secondaryButton: .cancel()
            )
        }
        .sheet(isPresented: $showingStartDatePicker) {
            SharedDatePickerSheet(
                title: "Start Date",
                selectedDate: $editedStartDate,
                isPresented: $showingStartDatePicker
            )
        }
        .sheet(isPresented: $showingEndDatePicker) {
            SharedDatePickerSheet(
                title: "End Date",
                selectedDate: $editedEndDate,
                isPresented: $showingEndDatePicker
            )
        }
        .onAppear {
            editedTripName = trip.tripName
            editedDestination = trip.destination
            editedStartDate = trip.startDate
            editedEndDate = trip.endDate
            editedPlanNote = trip.planNote
        }
        .onDisappear {
            DispatchQueue.main.async {
                viewModel.fetchTrips()
            }
        }
    }

    private func formatTimeRange(start: Date, end: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a, MMM d, yyyy"
        return "\(formatter.string(from: start)) - \(formatter.string(from: end))"
    }

    private func saveEdits() {
        guard !editedTripName.isEmpty, !editedDestination.isEmpty else {
            viewModel.errorMessage = "Please fill all required fields"
            print("Edit validation failed - tripName: '\(editedTripName)', destination: '\(editedDestination)'")
            return
        }
        
        print("Saving edits for trip ID: \(trip.id)")
        let tripInput = TripInput(tripName: editedTripName, destination: editedDestination, startDate: editedStartDate, endDate: editedEndDate, planNote: editedPlanNote)
        viewModel.updateTrip(tripId: trip.id, trip: tripInput) { success in
            DispatchQueue.main.async {
                if success {
                    print("Trip updated successfully, dismissing view")
                    isEditing = false
                    presentationMode.wrappedValue.dismiss()
                } else {
                    print("Update failed: \(String(describing: viewModel.errorMessage))")
                }
            }
        }
    }
}
