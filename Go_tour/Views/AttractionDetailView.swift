import SwiftUI

struct AttractionDetailView: View {
    let place: PlaceModel
    @Environment(\.dismiss) private var dismiss
    @State private var showingAddTrip = false
    
    var body: some View {
        ZStack {
            Color.white.ignoresSafeArea()
            
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    // Hero Image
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
                        
                        // Back Button
                        Button(action: {
                            dismiss()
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
                
                    // Content
                    VStack(alignment: .leading, spacing: 24) {
                        // Title
                        Text(place.name)
                            .font(.system(size: 24, weight: .bold))
                            .foregroundColor(.black)
                            .padding(.top, 24)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        
                        // Description Section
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
                        
                        // Info Section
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
                        
                        // Reviews Section
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Reviews")
                                .font(.system(size: 18, weight: .semibold))
                                .foregroundColor(.black)
                            
                            HStack(alignment: .top, spacing: 30) {
                                // Rating Display
                                VStack(spacing: 6) {
                                    Text(String(format: "%.1f", place.rating))
                                        .font(.system(size: 42, weight: .bold))
                                        .foregroundColor(.black)
                                    
                                    // Stars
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
                                
                                // Rating Bars
                                VStack(spacing: 6) {
                                    ReviewBar(rating: 5, percentage: 40)
                                    ReviewBar(rating: 4, percentage: 30)
                                    ReviewBar(rating: 3, percentage: 15)
                                    ReviewBar(rating: 2, percentage: 10)
                                    ReviewBar(rating: 1, percentage: 5)
                                }
                            }
                        }
                        
                        // Bottom spacing for buttons
                        Spacer(minLength: 100)
                    }
                    .padding(.horizontal, 20)
                }
            }
        }
        .navigationBarHidden(true)
        .ignoresSafeArea(edges: .top)
        .overlay(alignment: .bottom) {
            // Bottom Buttons
            VStack(spacing: 0) {
                // Gradient overlay
                LinearGradient(
                    colors: [Color.clear, Color.white.opacity(0.8), Color.white],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: 40)
                
                // Buttons container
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
                .padding(.bottom, getSafeAreaBottom() + 12)
                .background(Color.white)
            }
        }
        .sheet(isPresented: $showingAddTrip) {
            AddTripSheet(place: place)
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
        let coordinate = place.coordinate
        let urlString = "http://maps.apple.com/?ll=\(coordinate.latitude),\(coordinate.longitude)&q=\(place.name.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? "")"
        
        if let url = URL(string: urlString) {
            UIApplication.shared.open(url)
        }
    }
}

// MARK: - Review Bar Component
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

// MARK: - Add Trip Sheet
struct AddTripSheet: View {
    let place: PlaceModel
    @Environment(\.dismiss) private var dismiss
    @State private var selectedDate = Date()
    @State private var notes = ""
    @State private var showingSuccess = false
    
    var body: some View {
        NavigationView {
            VStack(alignment: .leading, spacing: 24) {
                // Header
                VStack(alignment: .leading, spacing: 8) {
                    Text("Add to Trip")
                        .font(.system(size: 24, weight: .bold))
                        .foregroundColor(.black)
                    
                    Text("Plan your visit to \(place.name)")
                        .font(.system(size: 16))
                        .foregroundColor(.gray)
                }
                .padding(.top, 20)
                
                // Date Selection
                VStack(alignment: .leading, spacing: 12) {
                    Text("Select Date")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(.black)
                    
                    DatePicker("Visit Date", selection: $selectedDate, displayedComponents: .date)
                        .datePickerStyle(.compact)
                }
                
                // Notes
                VStack(alignment: .leading, spacing: 12) {
                    Text("Notes (Optional)")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundColor(.black)
                    
                    TextField("Add any notes for your trip...", text: $notes, axis: .vertical)
                        .textFieldStyle(.roundedBorder)
                        .lineLimit(3...6)
                }
                
                Spacer()
                
                // Add Button
                Button(action: {
                    // Add trip logic here
                    showingSuccess = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                        dismiss()
                    }
                }) {
                    Text("Add to Trip")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 50)
                        .background(Color(red: 0.2, green: 0.8, blue: 0.8))
                        .cornerRadius(25)
                }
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
            Button("OK") { }
        } message: {
            Text("\(place.name) has been added to your trip!")
        }
    }
}

// MARK: - Updated DynamicSuggestedCard with Navigation
struct NavigableDynamicSuggestedCard: View {
    let place: PlaceModel
    
    var body: some View {
        NavigationLink(destination: AttractionDetailView(place: place)) {
            VStack(alignment: .leading, spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(backgroundColorForCategory(place.category))
                        .frame(width: 160, height: 120)
                    
                    Image(place.imageName)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .frame(width: 160, height: 120)
                        .clipped()
                        .cornerRadius(12)
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(place.name)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.black)
                        .lineLimit(2)
                    Text(place.category.rawValue)
                        .font(.system(size: 12))
                        .foregroundColor(Color(red: 0.2, green: 0.8, blue: 0.8))
                    HStack {
                        Image(systemName: "star.fill")
                            .font(.caption)
                            .foregroundColor(.yellow)
                        Text(String(format: "%.1f", place.rating))
                            .font(.system(size: 12))
                            .foregroundColor(.gray)
                    }
                }
            }
            .padding(12)
            .background(Color.white)
            .cornerRadius(16)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color(red: 0.2, green: 0.8, blue: 0.8).opacity(0.3), lineWidth: 1)
            )
            .shadow(color: Color(red: 0.2, green: 0.8, blue: 0.8).opacity(0.1), radius: 8, x: 0, y: 4)
        }
        .buttonStyle(PlainButtonStyle())
    }
    
    private func backgroundColorForCategory(_ category: PlaceCategory) -> Color {
        switch category {
        case .museum: return .blue.opacity(0.2)
        case .nature, .park: return .green.opacity(0.2)
        case .landmark, .entertainment: return .orange.opacity(0.2)
        case .restaurant: return .orange.opacity(0.2)
        case .shopping: return .purple.opacity(0.2)
        case .beach: return .cyan.opacity(0.2)
        }
    }
}
