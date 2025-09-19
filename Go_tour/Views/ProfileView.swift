import SwiftUI

struct ProfileView: View {
    @Environment(\.presentationMode) var presentationMode
    @EnvironmentObject var authViewModel: AuthViewModel
    @State private var showingEditProfile = false
    @State private var showingTripDiary = false
    @State private var showingTrips = false  // Add this line
    @State private var showingSignOutAlert = false
    @State private var profileImageKey = UUID()
    @Binding var selectedTab: Int
    @Binding var navigationPath: NavigationPath

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 0) {
                   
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
                                    case .failure:
                                        Circle()
                                            .fill(Color.red.opacity(0.3))
                                            .frame(width: 120, height: 120)
                                            .overlay(
                                                Image(systemName: "exclamationmark.triangle")
                                                    .foregroundColor(.red)
                                            )
                                    case .empty:
                                        Circle()
                                            .fill(Color.appLightGray)
                                            .frame(width: 120, height: 120)
                                            .overlay(ProgressView().foregroundColor(.appDarkGray))
                                    @unknown default:
                                        EmptyView()
                                    }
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
                        
                        ProfileMenuButton(
                            title: "My Trips",
                            icon: "suitcase.fill",
                            backgroundColor: Color.clear,
                            textColor: .appSignup,
                            borderColor: .appSignup
                        ) {
                            showingTrips = true
                        }
                        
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
                case .map:
                    MapView(selectedTab: $selectedTab, navigationPath: $navigationPath, tripViewModel: TripViewModel(token: ""))
                        .environmentObject(authViewModel)
               
                default:
                    EmptyView()
                }
            }
            .sheet(isPresented: $showingEditProfile) {
                EditProfileView()
                    .environmentObject(authViewModel)
                    .onDisappear {
                        profileImageKey = UUID()
                        URLCache.shared.removeAllCachedResponses()
                        authViewModel.fetchUserProfile()
                    }
            }
            .sheet(isPresented: $showingTrips) {
                TripView()
                    .environmentObject(authViewModel)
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
            .onChange(of: authViewModel.profilePhoto) { _, _ in
                profileImageKey = UUID()
            }
            .onAppear {
                if authViewModel.name.isEmpty && authViewModel.isAuthenticated {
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
        ProfileView(selectedTab: .constant(4), navigationPath: .constant(NavigationPath()))
            .environmentObject(AuthViewModel())
    }
}
