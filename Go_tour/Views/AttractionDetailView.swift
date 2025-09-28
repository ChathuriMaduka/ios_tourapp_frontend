import SwiftUI
import MapKit
import CoreLocation

struct StarRatingView: View {
    let rating: Double
    
    var body: some View {
        HStack(spacing: 2) {
            ForEach(0..<5, id: \.self) { index in
                Image(systemName: index < Int(rating.rounded()) ? "star.fill" : "star")
                    .font(.caption)
                    .foregroundColor(.orange)
            }
        }
        .accessibilityLabel("Rating: \(String(format: "%.1f", rating)) stars")
    }
}

struct DetailRow: View {
    let icon: String
    let label: String
    let value: String
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .foregroundColor(.secondary)
                .frame(width: 20)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.subheadline)
                    .fontWeight(.medium)
                Text(value)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
        }
    }
}

struct ReviewBar: View {
    let rating: Int
    let percentage: Int
    
    var body: some View {
        HStack(spacing: 8) {
            Text("\(rating)")
                .font(.caption)
                .fontWeight(.medium)
                .frame(width: 12)
            
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 2)
                        .fill(Color(.systemGray4))
                        .frame(height: 6)
                    
                    RoundedRectangle(cornerRadius: 2)
                        .fill(Color.orange)
                        .frame(width: geometry.size.width * CGFloat(percentage) / 100, height: 6)
                }
            }
            .frame(height: 6)
            
            Text("\(percentage)%")
                .font(.caption)
                .foregroundColor(.secondary)
                .frame(width: 30, alignment: .trailing)
        }
    }
}

struct AddTripSheet: View {
    let place: PlaceModel
    @ObservedObject var tripViewModel: TripViewModel
    @Environment(\.dismiss) private var dismiss
    
    @State private var tripName = ""
    @State private var selectedStartDate = Date()
    @State private var selectedEndDate = Date().addingTimeInterval(86400)
    @State private var notes = ""
    @State private var showingSuccess = false
    @State private var isSaving = false
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Trip Details"), footer: Text("Plan your visit to \(place.name)")) {
                    TextField("Trip Name", text: $tripName)
                        .textFieldStyle(.plain)
                        .accessibilityLabel("Enter trip name")
                }
                
                Section(header: Text("Dates")) {
                    DatePicker("Start Date", selection: $selectedStartDate, displayedComponents: .date)
                        .accessibilityLabel("Select start date")
                    DatePicker("End Date", selection: $selectedEndDate, in: selectedStartDate..., displayedComponents: .date)
                        .accessibilityLabel("Select end date")
                }
                
                Section(header: Text("Notes"), footer: Text("Optional")) {
                    TextField("Add notes for your trip...", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
                        .textFieldStyle(.plain)
                        .accessibilityLabel("Enter trip notes")
                }
            }
            .navigationTitle("Add to Trip")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .accessibilityLabel("Cancel adding trip")
                    
                    
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(isSaving ? "Adding..." : "Add") {
                        saveTrip()
                    }
                    .disabled(tripName.isEmpty || isSaving)
                    .fontWeight(.semibold)
                    .accessibilityLabel("Add trip")
                }
            }
            .alert("Trip Added!", isPresented: $showingSuccess) {
                Button("OK") { dismiss() }
            } message: {
                Text("\(place.name) has been added to your trip!")
            }
            .onAppear {
                tripName = "Trip to \(place.name)"
            }
        }
    }
    
    private func saveTrip() {
        guard !tripName.isEmpty else { return }
        
        isSaving = true
        let planNote = notes.isEmpty ? "Visit \(place.name) at \(place.city), \(place.state)" : notes
        
        tripViewModel.addTrip(
            tripName: tripName,
            destination: place.name,
            startDate: selectedStartDate,
            endDate: selectedEndDate,
            planNote: planNote
        ) { success, newTrip in
            DispatchQueue.main.async {
                isSaving = false
                if success {
                    showingSuccess = true
                }
            }
        }
    }
}

struct ShareSheet: UIViewControllerRepresentable {
    let activityItems: [Any]
    
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }
    
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

struct NavigationService {
    static func openMaps(for place: PlaceModel) {
        let coordinate = CLLocationCoordinate2D(
            latitude: place.coordinate.latitude,
            longitude: place.coordinate.longitude
        )
        
        if isValidCoordinate(coordinate) {
            openMapsWithCoordinate(coordinate, place: place)
        } else {
            openMapsWithSearch(place: place)
        }
    }
    
    private static func isValidCoordinate(_ coordinate: CLLocationCoordinate2D) -> Bool {
        let lat = coordinate.latitude
        let lon = coordinate.longitude
        return lat != 0 && lon != 0 && lat.isFinite && lon.isFinite && abs(lat) <= 90 && abs(lon) <= 180
    }
    
    private static func openMapsWithCoordinate(_ coordinate: CLLocationCoordinate2D, place: PlaceModel) {
        let placemark = MKPlacemark(coordinate: coordinate)
        let mapItem = MKMapItem(placemark: placemark)
        mapItem.name = place.name
        mapItem.openInMaps(launchOptions: [MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDriving])
    }
    
    private static func openMapsWithSearch(place: PlaceModel) {
        let query = "\(place.name), \(place.city), \(place.state)"
        guard let encodedQuery = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed),
              let url = URL(string: "http://maps.apple.com/?q=\(encodedQuery)") else {
            return
        }
        UIApplication.shared.open(url)
    }
}

struct AttractionDetailView: View {
    let place: PlaceModel
    @ObservedObject var tripViewModel: TripViewModel
    @Binding var isPresented: Bool
    @State private var showingAddTrip = false
    @State private var showingShareSheet = false

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0) {
                heroImageSection
                contentSection
            }
        }
        .navigationTitle(place.name)
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button("Back") {
                    handleBackNavigation()
                }
                .foregroundColor(.appSignup)
            }
            
            ToolbarItem(placement: .navigationBarTrailing) {
                shareButton
            }
        }
        .sheet(isPresented: $showingAddTrip) {
            AddTripSheet(place: place, tripViewModel: tripViewModel)
        }
        .sheet(isPresented: $showingShareSheet) {
            ShareSheet(activityItems: ["\(place.name) - \(place.city), \(place.state)"])
        }
    }
    
    private var backButton: some View {
        Button(action: handleBackNavigation) {
            HStack(spacing: 4) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 16, weight: .medium))
                Text("Back")
                    .font(.system(size: 17))
            }
            .foregroundColor(.appSignup)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
        }
        .buttonStyle(PlainButtonStyle())
        .contentShape(Rectangle())
        .accessibilityLabel("Back to previous screen")
    }
    
    private var heroImageSection: some View {
        Image(place.imageName)
            .resizable()
            .aspectRatio(contentMode: .fill)
            .frame(height: 250)
            .clipped()
            .accessibilityLabel("Image of \(place.name)")
    }
    
    private var contentSection: some View {
        VStack(alignment: .leading, spacing: 20) {
            locationHeader
            if !place.description.isEmpty {
                descriptionSection
            }
            quickActionsSection
            detailsSection
            reviewsSection
            Spacer(minLength: 100)
        }
        .padding(.horizontal, 16)
        .padding(.top, 16)
    }
    
    private var locationHeader: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "location.fill")
                    .foregroundColor(.secondary)
                    .font(.subheadline)
                
                Text("\(place.city), \(place.state)")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                Spacer()
            }
            
            HStack(spacing: 4) {
                StarRatingView(rating: place.rating)
                Text(String(format: "%.1f", place.rating))
                    .font(.subheadline)
                    .fontWeight(.medium)
                Text("• 1,234 reviews")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                Spacer()
            }
        }
    }
    
    private var descriptionSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("About")
                .font(.headline)
                .fontWeight(.semibold)
            
            Text(place.description)
                .font(.body)
                .foregroundColor(.secondary)
        }
    }
    
    private var quickActionsSection: some View {
        HStack(spacing: 12) {
            Button(action: handleNavigateAction) {
                Label("Directions", systemImage: "location.fill")
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Color.appSignup)
                    .foregroundColor(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            .accessibilityLabel("Get directions to \(place.name)")
            
            Button(action: handleAddTripAction) {
                Label("Add Trip", systemImage: "plus.circle.fill")
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Color.appSignup)
                    .foregroundColor(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            }
            .accessibilityLabel("Add \(place.name) to trip")
        }
    }
    
    private var detailsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Information")
                .font(.headline)
                .fontWeight(.semibold)
            
            VStack(spacing: 12) {
                DetailRow(icon: "clock", label: "Hours", value: "Always open")
                DetailRow(icon: "location", label: "Address", value: "\(place.city), \(place.state)")
            }
            .padding(16)
            .background(Color(.systemGray6))
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }
    
    private var reviewsSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Reviews & Ratings")
                .font(.headline)
                .fontWeight(.semibold)
            
            VStack(spacing: 20) {
                HStack(spacing: 24) {
                    VStack(spacing: 4) {
                        Text(String(format: "%.1f", place.rating))
                            .font(.system(size: 36, weight: .bold, design: .rounded))
                        StarRatingView(rating: place.rating)
                        Text("1,234 reviews")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                    VStack(alignment: .leading, spacing: 4) {
                        ReviewBar(rating: 5, percentage: 40)
                        ReviewBar(rating: 4, percentage: 30)
                        ReviewBar(rating: 3, percentage: 15)
                        ReviewBar(rating: 2, percentage: 10)
                        ReviewBar(rating: 1, percentage: 5)
                    }
                }
            }
            .padding(16)
            .background(Color(.systemGray6))
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }
    
    private var shareButton: some View {
        Button(action: { showingShareSheet = true }) {
            Image(systemName: "square.and.arrow.up")
                .foregroundColor(.appSignup)
        }
        .accessibilityLabel("Share \(place.name)")
    }
    
    private func handleBackNavigation() {
        print("Back button tapped - closing overlay")
        withAnimation(.easeInOut(duration: 0.3)) {
            isPresented = false
        }
    }
    
    private func handleNavigateAction() {
        NavigationService.openMaps(for: place)
    }
    
    private func handleAddTripAction() {
        showingAddTrip = true
    }
}
