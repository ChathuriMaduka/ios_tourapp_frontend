import SwiftUI

struct ProfileView: View {
    @Environment(\.presentationMode) var presentationMode
    @EnvironmentObject var authViewModel: AuthViewModel
    @State private var showingEditProfile = false
    @State private var showingTripDiary = false
    @State private var showingTrips = false
    @State private var showingSignOutAlert = false
    @State private var profileImageKey = UUID()
    @State private var diaryViewModel: DiaryViewModel?
    @State private var hasLoadedProfile = false
    @Binding var selectedTab: Int
    @Binding var navigationPath: NavigationPath
    
    private enum Constants {
        static let profileImageSize: CGFloat = 120
        static let editButtonSize: CGFloat = 36
        static let horizontalPadding: CGFloat = 20
        static let verticalSpacing: CGFloat = 24
        static let bottomSpacing: CGFloat = 100
    }
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: Constants.verticalSpacing) {
                    navigationHeader
                    profileSection
                    menuSection
                    Spacer(minLength: Constants.bottomSpacing)
                }
                .padding(.horizontal, Constants.horizontalPadding)
            }
            .background(Color.appBackgroundGray.ignoresSafeArea())
            .navigationBarHidden(true)
            .sheet(isPresented: $showingEditProfile) {
                EditProfileView()
                    .environmentObject(authViewModel)
                    .onDisappear {
                        refreshProfileImage()
                    }
            }
            .sheet(isPresented: $showingTrips) {
                TripView()
                    .environmentObject(authViewModel)
            }
            .sheet(isPresented: $showingTripDiary) {
                TravelDiaryView(tripId: nil)
                    .environmentObject(authViewModel)
                    .environmentObject(diaryViewModel ?? DiaryViewModel(token: UserDefaults.standard.string(forKey: "authToken") ?? ""))
            }
            .navigationDestination(for: NavigationDestination.self) { destination in
                switch destination {
                case .faceIDView:
                    FaceIDView()
                        .environmentObject(authViewModel)
                case .map:
                    MapView(
                        selectedTab: $selectedTab,
                        navigationPath: $navigationPath,
                        tripViewModel: TripViewModel(token: UserDefaults.standard.string(forKey: "authToken") ?? "")
                    )
                    .environmentObject(authViewModel)
                default:
                    EmptyView()
                }
            }
            .alert("Sign Out", isPresented: $showingSignOutAlert) {
                Button("Cancel", role: .cancel) { }
                Button("Sign Out", role: .destructive) {
                    handleSignOut()
                }
            } message: {
                Text("Are you sure you want to sign out?")
            }
            .onAppear {
                handleViewAppear()
            }
            .onReceive(authViewModel.$isAuthenticated) { isAuthenticated in
                if isAuthenticated && !hasLoadedProfile {
                    loadProfileData()
                }
            }
            .onReceive(authViewModel.$name) { _ in
                profileImageKey = UUID()
            }
            .onReceive(authViewModel.$profilePhoto) { _ in
                profileImageKey = UUID()
            }
        }
    }
}

private extension ProfileView {
    var navigationHeader: some View {
        HStack {
            Spacer()
            Text("Profile Details")
                .font(.appMainTitleBold)
                .foregroundColor(.appBlack)
            Spacer()
            Image(systemName: "chevron.left")
                .foregroundColor(.clear)
                .font(.system(size: 18, weight: .medium))
        }
        .padding(.top, 10)
        .padding(.bottom, 20)
    }
    
    var profileSection: some View {
        VStack(spacing: 20) {
            profileImageView
            profileInfoView
        }
        .padding(.bottom, 20)
        .id("profileSection-\(profileImageKey)")
    }
    
    var profileImageView: some View {
        ZStack(alignment: .bottomTrailing) {
            ProfileImageView(
                profilePhoto: authViewModel.profilePhoto,
                imageKey: profileImageKey,
                size: Constants.profileImageSize
            )
            Button(action: { showingEditProfile = true }) {
                Image(systemName: "camera.fill")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(.white)
                    .frame(width: Constants.editButtonSize, height: Constants.editButtonSize)
                    .background(
                        Circle()
                            .fill(Color.appSignup)
                            .shadow(color: .black.opacity(0.2), radius: 4, x: 0, y: 2)
                    )
            }
            .accessibilityLabel("Edit profile picture")
            .offset(x: -5, y: -5)
        }
        .frame(width: Constants.profileImageSize, height: Constants.profileImageSize)
    }
    
    var profileInfoView: some View {
        VStack(spacing: 8) {
            Text(displayName)
                .font(.appMainTitleBold)
                .foregroundColor(.appBlack)
                .multilineTextAlignment(.center)
                .animation(.easeInOut(duration: 0.3), value: authViewModel.name)
            
            if !authViewModel.email.isEmpty {
                Text(authViewModel.email)
                    .font(.appInputValueRegular)
                    .foregroundColor(.appTextGray)
                    .multilineTextAlignment(.center)
                    .animation(.easeInOut(duration: 0.3), value: authViewModel.email)
            }
            
            LocationView(location: displayLocation)
                .animation(.easeInOut(duration: 0.3), value: authViewModel.location)
        }
    }
    
    var menuSection: some View {
        VStack(spacing: 16) {
            ProfileMenuButton(
                title: "Edit Profile",
                icon: "person.crop.circle",
                style: .outline,
                action: { showingEditProfile = true }
            )
            ProfileMenuButton(
                title: "My Trips",
                icon: "suitcase.fill",
                style: .outline,
                action: { showingTrips = true }
            )
            ProfileMenuButton(
                title: "My Diary",
                icon: "book",
                style: .outline,
                action: {
                    initializeDiaryViewModel()
                    showingTripDiary = true
                }
            )
            ProfileMenuButton(
                title: "Sign Out",
                icon: "rectangle.portrait.and.arrow.right",
                style: .filled,
                action: { showingSignOutAlert = true }
            )
        }
    }
}

private extension ProfileView {
    var displayName: String {
        authViewModel.name.isEmpty ? "User Name" : authViewModel.name
    }
    
    var displayLocation: String {
        authViewModel.location.isEmpty ? "Add your location" : authViewModel.location
    }
}

private extension ProfileView {
    func handleSignOut() {
        UserDefaults.standard.removeObject(forKey: "authToken")
        authViewModel.logout()
        diaryViewModel = nil
        hasLoadedProfile = false
        navigationPath.append(NavigationDestination.faceIDView)
    }
    
    func handleViewAppear() {
        initializeDiaryViewModel()
        
        if authViewModel.isAuthenticated {
            loadProfileData()
        } else {
            checkAuthenticationAndLoadProfile()
        }
    }
    
    func checkAuthenticationAndLoadProfile() {
        if UserDefaults.standard.string(forKey: "authToken") != nil {
            authViewModel.checkAuthenticationStatus()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                if authViewModel.isAuthenticated {
                    loadProfileData()
                }
            }
        }
    }
    
    func loadProfileData() {
        guard authViewModel.isAuthenticated else { return }
        
        if authViewModel.name.isEmpty || !hasLoadedProfile {
            authViewModel.fetchUserProfile()
            hasLoadedProfile = true
        }
    }
    
    func initializeDiaryViewModel() {
        if let token = UserDefaults.standard.string(forKey: "authToken"), !token.isEmpty {
            diaryViewModel = DiaryViewModel(token: token)
        }
    }
    
    func refreshProfileImage() {
        profileImageKey = UUID()
        URLCache.shared.removeAllCachedResponses()
        authViewModel.fetchUserProfile()
    }
}

struct ProfileImageView: View {
    let profilePhoto: String?
    let imageKey: UUID
    let size: CGFloat
    
    var body: some View {
        Group {
            if let profilePhoto = profilePhoto, !profilePhoto.isEmpty {
                AsyncImage(url: imageURL) { phase in
                    switch phase {
                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFill()
                            .frame(width: size, height: size)
                            .clipShape(Circle())
                            .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: 5)
                    case .failure:
                        errorImageView
                    case .empty:
                        loadingImageView
                    @unknown default:
                        placeholderImageView
                    }
                }
                .id("profileImage-\(imageKey)")
            } else {
                placeholderImageView
            }
        }
        .animation(.easeInOut(duration: 0.3), value: profilePhoto)
    }
    
    private var imageURL: URL? {
        guard let profilePhoto = profilePhoto else { return nil }
        return URL(string: "http://localhost:3000/uploads/\(profilePhoto)?cacheBuster=\(imageKey.uuidString)")
    }
    
    private var errorImageView: some View {
        Circle()
            .fill(Color.appError.opacity(0.1))
            .frame(width: size, height: size)
            .overlay(
                Image(systemName: "exclamationmark.triangle")
                    .foregroundColor(.appError)
                    .font(.system(size: size * 0.3))
            )
    }
    
    private var loadingImageView: some View {
        Circle()
            .fill(Color.appLightGray)
            .frame(width: size, height: size)
            .overlay(
                ProgressView()
                    .progressViewStyle(CircularProgressViewStyle(tint: .appDarkGray))
            )
    }
    
    private var placeholderImageView: some View {
        Circle()
            .fill(Color.appLightGray)
            .frame(width: size, height: size)
            .overlay(
                Image(systemName: "person.fill")
                    .font(.system(size: size * 0.4))
                    .foregroundColor(.appDarkGray)
            )
            .shadow(color: .black.opacity(0.1), radius: 10, x: 0, y: 5)
    }
}

struct LocationView: View {
    let location: String
    
    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "location.fill")
                .font(.system(size: 12))
                .foregroundColor(.appTextGray)
            Text(location)
                .font(.appInputValueRegular)
                .foregroundColor(.appTextGray)
                .multilineTextAlignment(.center)
        }
    }
}

struct ProfileMenuButton: View {
    enum Style {
        case outline
        case filled
    }
    
    let title: String
    let icon: String
    let style: Style
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 18, weight: .medium))
                    .foregroundColor(iconColor)
                    .frame(width: 24)
                Text(title)
                    .font(.appButtonTitle)
                    .foregroundColor(textColor)
                Spacer()
                if style == .outline {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(textColor.opacity(0.6))
                }
            }
            .padding(.vertical, 18)
            .padding(.horizontal, 20)
            .background(backgroundView)
        }
        .accessibilityLabel(title)
    }
    
    private var backgroundView: some View {
        RoundedRectangle(cornerRadius: 12)
            .fill(backgroundColor)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(borderColor, lineWidth: style == .outline ? 1.5 : 0)
            )
            .shadow(
                color: style == .filled ? Color.appSignup.opacity(0.3) : Color.clear,
                radius: 8,
                x: 0,
                y: 4
            )
    }
    
    private var backgroundColor: Color {
        style == .filled ? .appSignup : .clear
    }
    
    private var textColor: Color {
        style == .filled ? .white : .appSignup
    }
    
    private var iconColor: Color {
        style == .filled ? .white : .appSignup
    }
    
    private var borderColor: Color {
        style == .outline ? .appSignup : .clear
    }
}

struct ProfileView_Previews: PreviewProvider {
    static var previews: some View {
        ProfileView(
            selectedTab: .constant(4),
            navigationPath: .constant(NavigationPath())
        )
        .environmentObject(AuthViewModel())
        .preferredColorScheme(.light)
        
        ProfileView(
            selectedTab: .constant(4),
            navigationPath: .constant(NavigationPath())
        )
        .environmentObject(AuthViewModel())
        .preferredColorScheme(.dark)
    }
}
