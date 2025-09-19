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
    
  
    @Binding var selectedTab: Int
    
    @Environment(\.dismiss) private var dismiss

    
    init(viewModel: TripViewModel, trip: Trip, selectedTab: Binding<Int> = .constant(0)) {
        self.viewModel = viewModel
        self.trip = trip
        self._selectedTab = selectedTab
    }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button(action: {
                    print("TripDetailView back button tapped - forcing navigation to HomeView")
                    forceNavigateToHome()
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
        .navigationBarBackButtonHidden(true)
        .alert(isPresented: $showingDeleteConfirmation) {
            Alert(
                title: Text("Confirm Delete"),
                message: Text("Are you sure you want to delete \(trip.tripName)?"),
                primaryButton: .destructive(Text("Delete")) {
                    print("Initiating delete for trip ID: \(trip.id)")
                    viewModel.deleteTrip(tripId: trip.id) { success in
                        DispatchQueue.main.async {
                            if success {
                                print("Trip deleted, navigating to home")
                                forceNavigateToHome()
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
    
   
    private func forceNavigateToHome() {
        print("Forcing navigation to HomeView by setting selectedTab to 0")
        
        
        selectedTab = 0
        
        
        DispatchQueue.main.async {
            NotificationCenter.default.post(name: NSNotification.Name("ForceNavigateHome"), object: nil)
            NotificationCenter.default.post(name: NSNotification.Name("NavigateToHome"), object: nil)
            NotificationCenter.default.post(name: NSNotification.Name("ResetToHome"), object: nil)
        }
        
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            dismiss()
        }
        
       
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
               let window = windowScene.windows.first,
               let tabBarController = window.rootViewController as? UITabBarController {
                tabBarController.selectedIndex = 0
                if let navController = tabBarController.selectedViewController as? UINavigationController {
                    navController.popToRootViewController(animated: true)
                }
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
                    print("Trip updated successfully, navigating to home")
                    isEditing = false
                    forceNavigateToHome()
                } else {
                    print("Update failed: \(String(describing: viewModel.errorMessage))")
                }
            }
        }
    }
}

