import SwiftUI

enum NavigationDestination: Hashable {
    case faceIDView
}

struct ProfileView: View {
    @Environment(\.presentationMode) var presentationMode
    @EnvironmentObject var authViewModel: AuthViewModel
    @State private var showingEditProfile = false
    @State private var showingTripDiary = false
    @State private var showingSignOutAlert = false
    @State private var profileImageKey = UUID()
    @Binding var selectedTab: Int
    @Binding var navigationPath: NavigationPath

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 0) {
                    // Header
                    HStack {
                        Button(action: {
                            selectedTab = 0
                            navigationPath = NavigationPath()
                        }) {
                            Image(systemName: "chevron.left")
                                .foregroundColor(.appDarkGray)
                                .font(.system(size: 18, weight: .medium))
                        }
                        
                        Spacer()
                        
                        Text("Profile Details")
                            .font(.appMainTitleBold)
                            .foregroundColor(.appBlack)
                        
                        Spacer()
                        
                        Image(systemName: "chevron.left")
                            .foregroundColor(.clear)
                            .font(.system(size: 18, weight: .medium))
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 10)
                    .padding(.bottom, 20)
                    
                    // Debug info
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Debug Info:")
                            .font(.caption)
                            .foregroundColor(.gray)
                        Text("Name: '\(authViewModel.name)'")
                            .font(.caption)
                            .foregroundColor(.gray)
                        Text("Email: '\(authViewModel.email)'")
                            .font(.caption)
                            .foregroundColor(.gray)
                        Text("Location: '\(authViewModel.location)'")
                            .font(.caption)
                            .foregroundColor(.gray)
                        Text("Photo: '\(authViewModel.profilePhoto ?? "nil")'")
                            .font(.caption)
                            .foregroundColor(.gray)
                        Text("Is Authenticated: \(authViewModel.isAuthenticated)")
                            .font(.caption)
                            .foregroundColor(.gray)
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 20)
                    .opacity(0.7)
                    
                    // Profile Image and Info Section
                    VStack(spacing: 20) {
                        ZStack {
                            if let profilePhoto = authViewModel.profilePhoto, !profilePhoto.isEmpty {
                                let imageURL = "http://localhost:3000/uploads/\(profilePhoto)?cacheBuster=\(profileImageKey.uuidString)"
                                
                                AsyncImage(url: URL(string: imageURL)) { phase in
                                    switch phase {
                                    case .success(let image):
                                        image
                                            .resizable()
                                            .scaledToFill()
                                            .frame(width: 120, height: 120)
                                            .clipShape(Circle())
                                            .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: 5)
                                    case .failure(let error):
                                        Circle()
                                            .fill(Color.red.opacity(0.3))
                                            .frame(width: 120, height: 120)
                                            .overlay(
                                                VStack {
                                                    Image(systemName: "exclamationmark.triangle")
                                                        .foregroundColor(.red)
                                                    Text("Failed to load")
                                                        .font(.caption)
                                                        .foregroundColor(.red)
                                                }
                                            )
                                            .onAppear {
                                                print("❌ Failed to load image: \(error)")
                                                print("🔗 Image URL: \(imageURL)")
                                            }
                                    case .empty:
                                        Circle()
                                            .fill(Color.appLightGray)
                                            .frame(width: 120, height: 120)
                                            .overlay(
                                                ProgressView()
                                                    .foregroundColor(.appDarkGray)
                                            )
                                    @unknown default:
                                        EmptyView()
                                    }
                                }
                                .onAppear {
                                    print("🖼️ Loading image: \(imageURL)")
                                }
                            } else {
                                Circle()
                                    .fill(Color.appLightGray)
                                    .frame(width: 120, height: 120)
                                    .overlay(
                                        Image(systemName: "person.fill")
                                            .font(.system(size: 50))
                                            .foregroundColor(.appDarkGray)
                                    )
                                    .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: 5)
                                    .onAppear {
                                        print("📷 No profile photo, showing default")
                                    }
                            }
                            
                            VStack {
                                Spacer()
                                HStack {
                                    Spacer()
                                    Button(action: {
                                        showingEditProfile = true
                                    }) {
                                        ZStack {
                                            Circle()
                                                .fill(Color.appSignup)
                                                .frame(width: 36, height: 36)
                                                .shadow(color: .black.opacity(0.2), radius: 4, x: 0, y: 2)
                                            
                                            Image(systemName: "camera.fill")
                                                .font(.system(size: 16, weight: .medium))
                                                .foregroundColor(.white)
                                        }
                                    }
                                    .offset(x: -5, y: -5)
                                }
                            }
                        }
                        .frame(width: 120, height: 120)
                        
                        VStack(spacing: 8) {
                            Text(authViewModel.name.isEmpty ? "User Name" : authViewModel.name)
                                .font(.appMainTitleBold)
                                .foregroundColor(.appBlack)
                            
                            if !authViewModel.email.isEmpty {
                                Text(authViewModel.email)
                                    .font(.appInputValueRegular)
                                    .foregroundColor(.appTextGray)
                            }
                            
                            HStack(spacing: 4) {
                                Image(systemName: "location.fill")
                                    .font(.system(size: 12))
                                    .foregroundColor(.appTextGray)
                                
                                Text(authViewModel.location.isEmpty ? "Add your location" : authViewModel.location)
                                    .font(.appInputValueRegular)
                                    .foregroundColor(.appTextGray)
                            }
                        }
                    }
                    .padding(.bottom, 40)
                    
                    // Refresh button for debugging
                    Button("Refresh Profile Data") {
                        print("🔄 Manual profile refresh triggered")
                        authViewModel.fetchUserProfile()
                    }
                    .padding()
                    .background(Color.blue.opacity(0.1))
                    .cornerRadius(8)
                    .padding(.bottom, 20)
                    
                    // Menu Options
                    VStack(spacing: 20) {
                        ProfileMenuButton(
                            title: "Edit Profile",
                            icon: "person.crop.circle",
                            backgroundColor: Color.clear,
                            textColor: .appSignup,
                            borderColor: .appSignup
                        ) {
                            showingEditProfile = true
                        }
                        
                        NavigationLink(destination: TripView().navigationBarHidden(true)) {
                            HStack(spacing: 12) {
                                Image(systemName: "map")
                                    .font(.system(size: 18, weight: .medium))
                                    .foregroundColor(.appSignup)
                                    .frame(width: 24)
                                
                                Text("My Trips")
                                    .font(.appButtonTitle)
                                    .foregroundColor(.appSignup)
                                
                                Spacer()
                                
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundColor(.appSignup)
                            }
                            .padding(.vertical, 18)
                            .padding(.horizontal, 20)
                            .background(
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(Color.clear)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12)
                                            .stroke(Color.appSignup, lineWidth: 1.5)
                                    )
                            )
                        }
                        .buttonStyle(PlainButtonStyle())
                        
                        ProfileMenuButton(
                            title: "Trip Diary",
                            icon: "book",
                            backgroundColor: Color.clear,
                            textColor: .appSignup,
                            borderColor: .appSignup
                        ) {
                            showingTripDiary = true
                        }
                        
                        Button(action: {
                            showingSignOutAlert = true
                        }) {
                            HStack(spacing: 12) {
                                Image(systemName: "rectangle.portrait.and.arrow.right")
                                    .font(.system(size: 18, weight: .medium))
                                    .foregroundColor(.white)
                                    .frame(width: 24)
                                
                                Text("Sign Out")
                                    .font(.appButtonTitle)
                                    .foregroundColor(.white)
                                
                                Spacer()
                            }
                            .padding(.vertical, 18)
                            .padding(.horizontal, 20)
                            .background(
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(Color.appSignup)
                                    .shadow(color: Color.appSignup.opacity(0.3), radius: 8, x: 0, y: 4)
                            )
                        }
                    }
                    .padding(.horizontal, 24)
                    
                    Spacer()
                        .frame(height: 120)
                }
            }
            .background(Color.appWhite)
            .navigationBarHidden(true)
            .navigationDestination(for: NavigationDestination.self) { destination in
                switch destination {
                case .faceIDView:
                    FaceIDView()
                        .environmentObject(authViewModel)
                }
            }
            .sheet(isPresented: $showingEditProfile) {
                EditProfileView()
                    .environmentObject(authViewModel)
                    .onDisappear {
                        print("🔄 Edit profile dismissed, refreshing image")
                        profileImageKey = UUID()
                        URLCache.shared.removeAllCachedResponses()
                        // Fetch fresh profile data
                        authViewModel.fetchUserProfile()
                    }
            }
            .sheet(isPresented: $showingTripDiary) {
                TripDiaryView()
                    .environmentObject(authViewModel)
            }
            .alert("Sign Out", isPresented: $showingSignOutAlert) {
                Button("Cancel", role: .cancel) { }
                Button("Sign Out", role: .destructive) {
                    handleSignOut()
                }
            } message: {
                Text("Are you sure you want to sign out?")
            }
            .onChange(of: authViewModel.profilePhoto) { oldValue, newValue in
                print("🔄 Profile photo changed to: \(newValue ?? "nil")")
                profileImageKey = UUID()
            }
            .onAppear {
                print("👁️ ProfileView appeared")
                print("📊 Current data - Name: '\(authViewModel.name)', Photo: '\(authViewModel.profilePhoto ?? "nil")'")
                
                // If no data loaded, fetch it
                if authViewModel.name.isEmpty && authViewModel.isAuthenticated {
                    print("🔄 No profile data, fetching...")
                    authViewModel.fetchUserProfile()
                }
            }
        }
    }
    
    private func handleSignOut() {
        UserDefaults.standard.removeObject(forKey: "authToken")
        authViewModel.logout()
        navigationPath.append(NavigationDestination.faceIDView)
    }
}

struct ProfileMenuButton: View {
    let title: String
    let icon: String
    let backgroundColor: Color
    let textColor: Color
    let borderColor: Color
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .medium))
                    .foregroundColor(textColor)
                    .frame(width: 24)
                
                Text(title)
                    .font(.appButtonTitle)
                    .foregroundColor(textColor)
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(textColor.opacity(0.6))
            }
            .padding(.vertical, 18)
            .padding(.horizontal, 20)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(backgroundColor)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(borderColor, lineWidth: 1.5)
                    )
            )
        }
    }
}

struct ProfileView_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            ProfileView(selectedTab: .constant(4), navigationPath: .constant(NavigationPath()))
                .environmentObject(AuthViewModel())
                .previewDisplayName("Default State")
            
            ProfileView(selectedTab: .constant(4), navigationPath: .constant(NavigationPath()))
                .environmentObject({
                    let viewModel = AuthViewModel()
                    viewModel.isAuthenticated = true
                    viewModel.name = "Chathuri Maduka"
                    viewModel.profilePhoto = "sample.jpg"
                    return viewModel
                }())
                .previewDisplayName("Authenticated State")
        }
    }
}
