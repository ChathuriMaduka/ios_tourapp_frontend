import SwiftUI
import MapKit
import CoreLocation
import Contacts // For CNPostalAddress keys
import UIKit

struct AttractionDetailView: View {
    let place: PlaceModel
    @ObservedObject var tripViewModel: TripViewModel
    @Environment(\.dismiss) private var dismiss
    @Environment(\.presentationMode) var presentationMode
    @State private var showingAddTrip = false
    
    var body: some View {
        VStack(spacing: 0) {
        
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                   
                    ZStack(alignment: .topLeading) {
                        AsyncImage(url: URL(string: place.imageName)) { image in
                            image
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                        } placeholder: {
                            Image(place.imageName)
                                .resizable()
                                .aspectRatio(contentMode: .fill)
                        }
                        .frame(height: 250)
                        .frame(maxWidth: .infinity)
                        .clipped()
                        .cornerRadius(0)
                        
                
                        Button(action: {
                            print("Back button tapped from AttractionDetailView")
                            print("Attempting to dismiss...")
                            
                            if presentationMode.wrappedValue.isPresented {
                                presentationMode.wrappedValue.dismiss()
                            } else {
                                dismiss()
                            }
                        }) {
                            Image(systemName: "arrow.left")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundColor(.black)
                                .frame(width: 40, height: 40)
                                .background(Color.white)
                                .clipShape(Circle())
                                .shadow(color: .black.opacity(0.2), radius: 4, x: 0, y: 2)
                        }
                        .padding(.top, getSafeAreaTop() + 8)
                        .padding(.leading, 16)
                    }
                
                    
                    VStack(alignment: .leading, spacing: 24) {
                    
                        Text(place.name)
                            .font(.system(size: 24, weight: .bold))
                            .foregroundColor(.black)
                            .padding(.top, 24)
                            .frame(maxWidth: .infinity, alignment: .leading)
                   
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Description")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundColor(.black)
                            
                            Text(place.description)
                                .font(.system(size: 14))
                                .foregroundColor(.gray)
                                .lineSpacing(4)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        
                
                        VStack(alignment: .leading, spacing: 12) {
                            HStack(alignment: .top) {
                                Text("Open Hours :")
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundColor(.black)
                                    .frame(width: 100, alignment: .leading)
                                Text("Always open")
                                    .font(.system(size: 14))
                                    .foregroundColor(.gray)
                                Spacer()
                            }
                            
                            HStack(alignment: .top) {
                                Text("Location :")
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundColor(.black)
                                    .frame(width: 100, alignment: .leading)
                                Text("\(place.city), \(place.state)")
                                    .font(.system(size: 14))
                                    .foregroundColor(.gray)
                                Spacer()
                            }
                        }
                        
                      
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Reviews")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundColor(.black)
                            
                            HStack(alignment: .top, spacing: 30) {
                              
                                VStack(spacing: 6) {
                                    Text(String(format: "%.1f", place.rating))
                                        .font(.system(size: 42, weight: .bold))
                                        .foregroundColor(.black)
                                    
                                    
                                    HStack(spacing: 2) {
                                        ForEach(0..<5) { index in
                                            Image(systemName: index < Int(place.rating) ? "star.fill" : "star")
                                                .font(.system(size: 14))
                                                .foregroundColor(.yellow)
                                        }
                                    }
                                    
                                    Text("1234")
                                        .font(.system(size: 12, weight: .medium))
                                        .foregroundColor(.gray)
                                    
                                    Text("reviews")
                                        .font(.system(size: 12))
                                        .foregroundColor(.gray)
                                }
                                
                             
                                VStack(spacing: 6) {
                                    ReviewBar(rating: 5, percentage: 40)
                                    ReviewBar(rating: 4, percentage: 30)
                                    ReviewBar(rating: 3, percentage: 15)
                                    ReviewBar(rating: 2, percentage: 10)
                                    ReviewBar(rating: 1, percentage: 5)
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 20)
                }
            }
            
            
            VStack(spacing: 0) {
              
                LinearGradient(
                    colors: [Color.clear, Color.white.opacity(0.5), Color.white],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 20)
                
              
                HStack(spacing: 12) {
                    Button(action: {
                        openMaps()
                    }) {
                        Text("Navigate")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 50)
                            .background(Color(red: 0.2, green: 0.8, blue: 0.8))
                            .cornerRadius(25)
                    }
                    
                    Button(action: {
                        showingAddTrip = true
                    }) {
                        Text("Add Trip")
                            .font(.system(size: 16, weight: .semibold))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .frame(height: 50)
                            .background(Color(red: 0.2, green: 0.8, blue: 0.8))
                            .cornerRadius(25)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, getSafeAreaBottom() + CGFloat.customTabBarHeight + 20)

                .background(Color.white)
            }
        }
        .navigationBarHidden(true)
        .navigationBarBackButtonHidden(true)
        .ignoresSafeArea(edges: .top)
        .background(Color.white)
        .sheet(isPresented: $showingAddTrip) {
            AddTripSheet(place: place, tripViewModel: tripViewModel)
        }
    }
    
    private func getSafeAreaTop() -> CGFloat {
        guard let windowScene = UIApplication.shared.connectedScenes
            .first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene,
              let window = windowScene.windows.first else {
            return 8
        }
        return window.safeAreaInsets.top
    }
    
    private func getSafeAreaBottom() -> CGFloat {
        guard let windowScene = UIApplication.shared.connectedScenes
            .first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene,
              let window = windowScene.windows.first else {
            return 0
        }
        return window.safeAreaInsets.bottom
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

    
    private func debugCoordinates() {
        print("Coordinate Debug Info:")
        print("   - Latitude: \(place.coordinate.latitude) (isFinite: \(place.coordinate.latitude.isFinite))")
        print("   - Longitude: \(place.coordinate.longitude) (isFinite: \(place.coordinate.longitude.isFinite))")
        print("   - Latitude == 0: \(place.coordinate.latitude == 0)")
        print("   - Longitude == 0: \(place.coordinate.longitude == 0)")
    }

    private func hasValidCoordinates() -> Bool {
        let lat = place.coordinate.latitude
        let lon = place.coordinate.longitude
        
        let isValid = lat != 0 && lon != 0 &&
                      lat.isFinite && lon.isFinite &&
                      abs(lat) <= 90 && abs(lon) <= 180
        
        print("Coordinates valid: \(isValid)")
        return isValid
    }

    private func openMapsWithCoordinates() {
        print("Attempting coordinate-based navigation...")
        
        let coordinate = CLLocationCoordinate2D(
            latitude: place.coordinate.latitude,
            longitude: place.coordinate.longitude
        )
        
        let placemark = MKPlacemark(
            coordinate: coordinate,
            addressDictionary: [
                CNPostalAddressStreetKey: place.name,
                CNPostalAddressCityKey: place.city,
                CNPostalAddressStateKey: place.state,
                "Name": place.name
            ]
        )
        
        let mapItem = MKMapItem(placemark: placemark)
        mapItem.name = place.name
        mapItem.phoneNumber = nil
        
        let launchOptions: [String: Any] = [
            MKLaunchOptionsDirectionsModeKey: MKLaunchOptionsDirectionsModeDriving,
            MKLaunchOptionsMapTypeKey: MKMapType.standard.rawValue,
            MKLaunchOptionsShowsTrafficKey: true
        ]
        
        print("Opening Maps with MKMapItem...")
        mapItem.openInMaps(launchOptions: launchOptions)
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            self.verifyMapsOpened()
        }
    }

    private func verifyMapsOpened() {
        let mapsURL = URL(string: "maps://")!
        if UIApplication.shared.canOpenURL(mapsURL) {
            print("Maps app is available")
        } else {
            print("Maps app not available, trying URL scheme...")
            openMapsWithUrlScheme()
        }
    }

    private func openMapsWithUrlScheme() {
        let lat = place.coordinate.latitude
        let lon = place.coordinate.longitude
        let name = place.name.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        
        let urlSchemes = [
            "http://maps.apple.com/?q=\(name)&ll=\(lat),\(lon)&z=15",
            "http://maps.apple.com/?ll=\(lat),\(lon)&z=15&q=\(name)",
            "maps://?q=\(name)&ll=\(lat),\(lon)",
            "maps://?q=\(name)"
        ]
        
        tryUrlSchemes(urlSchemes, index: 0)
    }

    private func openMapsWithSearch() {
        print("Using search-based navigation...")
        
        let searchQuery = "\(place.name), \(place.city), \(place.state)"
        let encodedQuery = searchQuery.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        
        let urlStrings = [
            place.coordinate.latitude != 0 && place.coordinate.longitude != 0
                ? "http://maps.apple.com/?q=\(encodedQuery)&ll=\(place.coordinate.latitude),\(place.coordinate.longitude)&z=15"
                : "http://maps.apple.com/?q=\(encodedQuery)",
            "http://maps.apple.com/?q=\(encodedQuery)",
            "maps://?q=\(encodedQuery)"
        ]
        
        tryOpeningUrls(urlStrings, currentIndex: 0)
    }

    private func tryUrlSchemes(_ schemes: [String], index: Int) {
        guard index < schemes.count else {
            print("All URL schemes failed")
            showNavigationError()
            return
        }
        
        let urlString = schemes[index]
        print("Trying URL scheme \(index + 1): \(urlString)")
        
        guard let url = URL(string: urlString) else {
            tryUrlSchemes(schemes, index: index + 1)
            return
        }
        
        if UIApplication.shared.canOpenURL(url) {
            UIApplication.shared.open(url, options: [:]) { success in
                if success {
                    print("Successfully opened with URL scheme \(index + 1)")
                } else {
                    print("URL scheme \(index + 1) failed, trying next...")
                    self.tryUrlSchemes(schemes, index: index + 1)
                }
            }
        } else {
            print("Cannot open URL scheme \(index + 1), trying next...")
            tryUrlSchemes(schemes, index: index + 1)
        }
    }

    private func tryOpeningUrls(_ urls: [String], currentIndex: Int) {
        guard currentIndex < urls.count else {
            print("All URL schemes failed")
            showMapError()
            return
        }
        
        let urlString = urls[currentIndex]
        print("Trying URL: \(urlString)")
        
        guard let url = URL(string: urlString) else {
            print("Invalid URL: \(urlString)")
            tryOpeningUrls(urls, currentIndex: currentIndex + 1)
            return
        }
        
        if UIApplication.shared.canOpenURL(url) {
            UIApplication.shared.open(url, options: [:]) { success in
                if success {
                    print("Successfully opened Maps with URL: \(urlString)")
                } else {
                    print("Failed to open URL: \(urlString), trying next...")
                    self.tryOpeningUrls(urls, currentIndex: currentIndex + 1)
                }
            }
        } else {
            print("Cannot open URL: \(urlString), trying next...")
            tryOpeningUrls(urls, currentIndex: currentIndex + 1)
        }
    }

    private func showNavigationError() {
        print("Navigation failed completely")
    }

    private func showMapError() {
        print("Unable to open Maps app. Please check if Maps is installed.")
    }
}

struct ReviewBar: View {
    let rating: Int
    let percentage: Int
    
    var body: some View {
        HStack(spacing: 12) {
            Text("\(rating)")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.black)
                .frame(width: 12)
            
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.gray.opacity(0.3))
                        .frame(height: 8)
                    
                    RoundedRectangle(cornerRadius: 4)
                        .fill(Color.black)
                        .frame(width: geometry.size.width * CGFloat(percentage) / 100, height: 8)
                }
            }
            .frame(height: 8)
            
            Text("\(percentage)%")
                .font(.system(size: 14))
                .foregroundColor(.gray)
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
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Add to Trip")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundColor(.black)
                    
                    Text("Plan your visit to \(place.name)")
                        .font(.system(size: 16))
                        .foregroundColor(.gray)
                }
                .padding(.top, 20)
                
                VStack(alignment: .leading, spacing: 12) {
                    Text("Trip Name")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(.black)
                    
                    TextField("Enter trip name", text: $tripName)
                        .textFieldStyle(.roundedBorder)
                }
                
                VStack(alignment: .leading, spacing: 12) {
                    Text("Start Date")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(.black)
                    
                    DatePicker("Start Date", selection: $selectedStartDate, displayedComponents: .date)
                        .datePickerStyle(.compact)
                        .labelsHidden()
                }
                
                VStack(alignment: .leading, spacing: 12) {
                    Text("End Date")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(.black)
                    
                    DatePicker("End Date", selection: $selectedEndDate, in: selectedStartDate..., displayedComponents: .date)
                        .datePickerStyle(.compact)
                        .labelsHidden()
                }
                
                VStack(alignment: .leading, spacing: 12) {
                    Text("Notes (Optional)")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(.black)
                    
                    TextField("Add any notes for your trip...", text: $notes, axis: .vertical)
                        .textFieldStyle(.roundedBorder)
                        .lineLimit(3...6)
                }
                
                Spacer()
                
                Button(action: {
                    saveTrip()
                }) {
                    Text(isSaving ? "Adding..." : "Add to Trip")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 50)
                        .background(Color(red: 0.2, green: 0.8, blue: 0.8))
                        .cornerRadius(25)
                }
                .disabled(tripName.isEmpty || isSaving)
            }
            .padding(.horizontal, 20)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Cancel") {
                        dismiss()
                    }
                    .foregroundColor(Color(red: 0.2, green: 0.8, blue: 0.8))
                }
            }
        }
        .alert("Success!", isPresented: $showingSuccess) {
            Button("OK") {
                dismiss()
            }
        } message: {
            Text("\(place.name) has been added to your trip!")
        }
        .onAppear {
            tripName = "Trip to \(place.name)"
        }
    }
    
    private func saveTrip() {
        guard !tripName.isEmpty else { return }
        
        isSaving = true
        
        tripViewModel.addTrip(
            tripName: tripName,
            destination: place.name,
            startDate: selectedStartDate,
            endDate: selectedEndDate,
            planNote: notes.isEmpty ? "Visit \(place.name) at \(place.city), \(place.state)" : notes
        ) { success in
            DispatchQueue.main.async {
                isSaving = false
                if success {
                    showingSuccess = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                        dismiss()
                    }
                } else {
                    print("Failed to add trip: \(tripViewModel.errorMessage ?? "Unknown error")")
                }
            }
        }
    }
}
