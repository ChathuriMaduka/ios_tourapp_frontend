import SwiftUI
import MapKit
import CoreLocation
import Contacts
import UIKit

struct PlaceDetailView: View {
    let place: PlaceModel
    @ObservedObject var tripViewModel: TripViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var showingAddTrip = false
    @State private var scrollOffset: CGFloat = 0
    
    private let headerImageHeight: CGFloat = 300
    
    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(spacing: 0) {
                    ZStack(alignment: .bottom) {
                        AsyncImage(url: URL(string: place.imageName)) { image in
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                        } placeholder: {
                            Image(place.imageName)
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                        }
                        .frame(
                            width: geometry.size.width,
                            height: headerImageHeight + max(0, -scrollOffset)
                        )
                        .clipped()
                        .offset(y: scrollOffset > 0 ? -scrollOffset * 0.5 : 0)
                        LinearGradient(
                            colors: [Color.clear, Color.black.opacity(0.3)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    }
                    .frame(height: headerImageHeight)
                    
                    VStack(spacing: 0) {
                        VStack(alignment: .leading, spacing: 16) {
                            Text(place.name)
                                .font(.largeTitle)
                                .fontWeight(.bold)
                                .foregroundColor(.appBlack)
                            
                            HStack(spacing: 16) {
                                HStack(spacing: 4) {
                                    Image(systemName: "star.fill")
                                        .foregroundColor(.appDarkYellow)
                                        .font(.system(size: 14))
                                    Text(String(format: "%.1f", place.rating))
                                        .font(.subheadline)
                                        .fontWeight(.medium)
                                        .foregroundColor(.appBlack)
                                    Text("(1,234)")
                                        .font(.caption)
                                        .foregroundColor(.appTextGray)
                                }
                                
                                Divider()
                                    .frame(height: 16)
                                    .background(Color.appBorderGray)
                                HStack(spacing: 4) {
                                    Image(systemName: "location.fill")
                                        .foregroundColor(.appSignup)
                                        .font(.system(size: 14))
                                    Text("\(place.city), \(place.state)")
                                        .font(.subheadline)
                                        .foregroundColor(.appTextGray)
                                }
                                
                                Spacer()
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, 24)
                        HStack(spacing: 12) {
                            Button(action: { openMaps() }) {
                                HStack(spacing: 8) {
                                    Image(systemName: "location.circle.fill")
                                        .font(.system(size: 16))
                                    Text("Directions")
                                        .fontWeight(.semibold)
                                }
                                .foregroundColor(.appWhite)
                                .frame(maxWidth: .infinity)
                                .frame(height: 44)
                                .background(Color.appSignup)
                                .cornerRadius(22)
                            }
                            
                            Button(action: { showingAddTrip = true }) {
                                HStack(spacing: 8) {
                                    Image(systemName: "plus.circle.fill")
                                        .font(.system(size: 16))
                                    Text("Add Trip")
                                        .fontWeight(.semibold)
                                }
                                .foregroundColor(.appSignup)
                                .frame(maxWidth: .infinity)
                                .frame(height: 44)
                                .background(Color.appSignup.opacity(0.1))
                                .cornerRadius(22)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 22)
                                        .stroke(Color.appSignup, lineWidth: 1.5)
                                )
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, 20)
                        
                        Divider()
                            .padding(.horizontal, 20)
                            .padding(.vertical, 24)
                            .background(Color.appBorderGray)
                    
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Text("About")
                                    .font(.title2)
                                    .fontWeight(.semibold)
                                    .foregroundColor(.appBlack)
                                Spacer()
                            }
                            
                            Text(place.description)
                                .font(.body)
                                .foregroundColor(.appTextGray)
                                .lineSpacing(4)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(.horizontal, 20)
                        
                        Divider()
                            .padding(.horizontal, 20)
                            .padding(.vertical, 24)
                            .background(Color.appBorderGray)
                        
                        VStack(alignment: .leading, spacing: 16) {
                            HStack {
                                Text("Details")
                                    .font(.title2)
                                    .fontWeight(.semibold)
                                    .foregroundColor(.appBlack)
                                Spacer()
                            }
                            
                            VStack(spacing: 16) {
                                AttractionDetailRow(
                                    icon: "clock.fill",
                                    title: "Hours",
                                    value: "Always open",
                                    iconColor: .appSignup
                                )
                                
                                AttractionDetailRow(
                                    icon: "location.fill",
                                    title: "Location",
                                    value: "\(place.city), \(place.state)",
                                    iconColor: .appSignup
                                )
                            }
                        }
                        .padding(.horizontal, 20)
                        
                        Divider()
                            .padding(.horizontal, 20)
                            .padding(.vertical, 24)
                            .background(Color.appBorderGray)
                        
                        VStack(alignment: .leading, spacing: 16) {
                            HStack {
                                Text("Reviews")
                                    .font(.title2)
                                    .fontWeight(.semibold)
                                    .foregroundColor(.appBlack)
                                Spacer()
                            }
                            
                            HStack(alignment: .top, spacing: 24) {
                                VStack(spacing: 8) {
                                    Text(String(format: "%.1f", place.rating))
                                        .font(.system(size: 48, weight: .bold, design: .rounded))
                                        .foregroundColor(.appSignup)
                                    
                                    HStack(spacing: 2) {
                                        ForEach(0..<5) { index in
                                            Image(systemName: index < Int(place.rating) ? "star.fill" : "star")
                                                .font(.system(size: 12))
                                                .foregroundColor(.appDarkYellow)
                                        }
                                    }
                                    
                                    Text("1,234 reviews")
                                        .font(.caption)
                                        .foregroundColor(.appTextGray)
                                        .multilineTextAlignment(.center)
                                }
                                .frame(maxWidth: .infinity, alignment: .center)
                                
                                VStack(spacing: 8) {
                                    AttractionReviewBar(rating: 5, percentage: 40)
                                    AttractionReviewBar(rating: 4, percentage: 30)
                                    AttractionReviewBar(rating: 3, percentage: 15)
                                    AttractionReviewBar(rating: 2, percentage: 10)
                                    AttractionReviewBar(rating: 1, percentage: 5)
                                }
                                .frame(maxWidth: .infinity)
                            }
                        }
                        .padding(.horizontal, 20)
                        
                        Color.clear
                            .frame(height: 100)
                    }
                    .background(Color.appWhite)
                }
            }
            .scrollIndicators(.hidden)
            .background(Color.appBackgroundGray)
            .coordinateSpace(name: "scroll")
            .onPreferenceChange(PlaceScrollOffsetPreferenceKey.self) { value in
                scrollOffset = value
            }
        }
        .navigationTitle(place.name)
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button(action: { dismiss() }) {
                    HStack(spacing: 4) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 16, weight: .medium))
                        Text("Back")
                    }
                    .foregroundColor(.appSignup)
                }
            }
            
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: { showingAddTrip = true }) {
                    Image(systemName: "plus")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundColor(.appSignup)
                }
            }
        }
        .sheet(isPresented: $showingAddTrip) {
            PlaceAddTripSheet(place: place, tripViewModel: tripViewModel)
        }
    }
    
    private func openMaps() {
        let coordinate = CLLocationCoordinate2D(
            latitude: place.coordinate.latitude,
            longitude: place.coordinate.longitude
        )
        
        if coordinate.latitude != 0 && coordinate.longitude != 0 {
            let placemark = MKPlacemark(coordinate: coordinate)
            let mapItem = MKMapItem(placemark: placemark)
            mapItem.name = place.name
            
            let launchOptions = [
                MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDriving
            ]
            
            mapItem.openInMaps(launchOptions: launchOptions)
        } else {
            let query = "\(place.name), \(place.city), \(place.state)"
            if let url = URL(string: "http://maps.apple.com/?q=\(query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")") {
                UIApplication.shared.open(url)
            }
        }
    }
}

struct AttractionDetailRow: View {
    let icon: String
    let title: String
    let value: String
    let iconColor: Color
    
    var body: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(iconColor.opacity(0.1))
                    .frame(width: 32, height: 32)
                
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(iconColor)
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(.appBlack)
                
                Text(value)
                    .font(.subheadline)
                    .foregroundColor(.appTextGray)
            }
            
            Spacer()
        }
    }
}

struct AttractionReviewBar: View {
    let rating: Int
    let percentage: Int
    
    var body: some View {
        HStack(spacing: 8) {
            Text("\(rating)")
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(.appBlack)
                .frame(width: 12)
            
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(Color.appLightGray)
                        .frame(height: 4)
                    
                    RoundedRectangle(cornerRadius: 2)
                        .fill(Color.appSignup)
                        .frame(
                            width: geometry.size.width * CGFloat(percentage) / 100,
                            height: 4
                        )
                }
            }
            .frame(height: 4)
            
            Text("\(percentage)%")
                .font(.caption)
                .foregroundColor(.appTextGray)
                .frame(width: 30, alignment: .trailing)
        }
    }
}

struct PlaceScrollOffsetPreferenceKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = nextValue()
    }
}

struct PlaceScrollOffsetReader: View {
    var body: some View {
        GeometryReader { proxy in
            Color.clear
                .preference(
                    key: PlaceScrollOffsetPreferenceKey.self,
                    value: proxy.frame(in: .named("scroll")).minY
                )
        }
        .frame(height: 0)
    }
}

struct PlaceAddTripSheet: View {
    let place: PlaceModel
    @ObservedObject var tripViewModel: TripViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var tripName = ""
    @State private var selectedStartDate = Date()
    @State private var selectedEndDate = Date().addingTimeInterval(86400)
    @State private var notes = ""
    @State private var showingSuccess = false
    @State private var isSaving = false
    @FocusState private var focusedField: AddTripField?
    
    enum AddTripField: Hashable {
        case tripName
        case notes
    }
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Trip Details") {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Trip Name")
                            .font(.subheadline)
                            .foregroundColor(.appTextGray)
                        
                        TextField("Enter trip name", text: $tripName)
                            .textFieldStyle(.plain)
                            .font(.body)
                            .foregroundColor(.appBlack)
                            .focused($focusedField, equals: .tripName)
                    }
                    .padding(.vertical, 4)
                }
                .listRowBackground(Color.appWhite)
                
                Section("Dates") {
                    DatePicker(
                        "Start Date",
                        selection: $selectedStartDate,
                        displayedComponents: [.date, .hourAndMinute]
                    )
                    .datePickerStyle(.compact)
                    .tint(.appSignup)
                    
                    DatePicker(
                        "End Date",
                        selection: $selectedEndDate,
                        in: selectedStartDate...,
                        displayedComponents: [.date, .hourAndMinute]
                    )
                    .datePickerStyle(.compact)
                    .tint(.appSignup)
                }
                .listRowBackground(Color.appWhite)
                
                Section("Notes") {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Additional Notes (Optional)")
                            .font(.subheadline)
                            .foregroundColor(.appTextGray)
                        
                        ZStack(alignment: .topLeading) {
                            if notes.isEmpty {
                                Text("Add details about your visit...")
                                    .foregroundColor(.appDarkGray)
                                    .padding(.horizontal, 4)
                                    .padding(.vertical, 8)
                            }
                            
                            TextEditor(text: $notes)
                                .frame(minHeight: 80)
                                .scrollContentBackground(.hidden)
                                .foregroundColor(.appBlack)
                                .focused($focusedField, equals: .notes)
                        }
                        .background(Color.appLightGray)
                        .cornerRadius(8)
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(Color.appBorderGray, lineWidth: 1)
                        )
                    }
                    .padding(.vertical, 4)
                }
                .listRowBackground(Color.appWhite)
            }
            .background(Color.appBackgroundGray)
            .scrollContentBackground(.hidden)
            .navigationTitle("Add to Trip")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .foregroundColor(.appSignup)
                }
                
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        saveTrip()
                    } label: {
                        if isSaving {
                            HStack(spacing: 6) {
                                ProgressView()
                                    .scaleEffect(0.8)
                                    .tint(.appWhite)
                                Text("Adding...")
                                    .foregroundColor(.appWhite)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Color.appSignup.opacity(0.7))
                            .cornerRadius(16)
                        } else {
                            Text("Add")
                                .fontWeight(.semibold)
                                .foregroundColor(.appWhite)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(tripName.isEmpty ? Color.appDarkGray : Color.appSignup)
                                .cornerRadius(16)
                        }
                    }
                    .disabled(tripName.isEmpty || isSaving)
                }
            }
        }
        .alert("Trip Added!", isPresented: $showingSuccess) {
            Button("OK") {
                dismiss()
            }
            .foregroundColor(.appSignup)
        } message: {
            Text("\(place.name) has been added to your trip!")
                .foregroundColor(.appTextGray)
        }
        .onAppear {
            tripName = "Trip to \(place.name)"
            selectedEndDate = Calendar.current.date(byAdding: .hour, value: 2, to: selectedStartDate) ?? selectedStartDate
            
            // Auto-focus on trip name field
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                focusedField = .tripName
            }
        }
    }
    
    private func saveTrip() {
        guard !tripName.isEmpty else { return }
        
        isSaving = true
        
        let impactFeedback = UIImpactFeedbackGenerator(style: .medium)
        impactFeedback.impactOccurred()
        
        tripViewModel.addTrip(
            tripName: tripName,
            destination: place.name,
            startDate: selectedStartDate,
            endDate: selectedEndDate,
            planNote: notes.isEmpty ? "Visit \(place.name) at \(place.city), \(place.state)" : notes
        ) { success, newTrip in
            DispatchQueue.main.async {
                isSaving = false
                if success {
                    let successFeedback = UINotificationFeedbackGenerator()
                    successFeedback.notificationOccurred(.success)
                    showingSuccess = true
                } else {
                    let errorFeedback = UINotificationFeedbackGenerator()
                    errorFeedback.notificationOccurred(.error)
                    print("Failed to add trip: \(tripViewModel.errorMessage ?? "Unknown error")")
                }
            }
        }
    }
}
