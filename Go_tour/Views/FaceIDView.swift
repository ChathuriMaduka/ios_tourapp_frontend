import SwiftUI
import LocalAuthentication

struct FaceIDView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @State private var isUnlocked = false
    @State private var errorMessage: String?
    @State private var isSkipped = false
    @State private var selectedTab = 0
    @State private var navigationPath = NavigationPath()
    
    var body: some View {
        NavigationStack(path: $navigationPath) {
            VStack(spacing: 20) {
                Text("Authenticate with Face ID")
                    .font(.title)
                    .padding()
                
                if let error = errorMessage {
                    Text(error)
                        .foregroundColor(.red)
                        .padding()
                }
                
                Spacer()
                
                Button(action: authenticate) {
                    Image(systemName: "faceid")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 50, height: 50)
                        .foregroundColor(.black)
                }
                .disabled(isUnlocked || isSkipped)
                
                Spacer()
                
                if isUnlocked || isSkipped {
                    Text("Redirecting...")
                        .foregroundColor(.blue)
                }
                
                Spacer()
                
                Button(action: {
                    isSkipped = true
                    print("Skip button pressed, isSkipped: \(isSkipped)")
                }) {
                    HStack {
                        Text("Skip")
                            .font(.headline)
                            .foregroundColor(.blue)
                        Image(systemName: "arrow.right")
                            .foregroundColor(.blue)
                    }
                    .padding()
                    .frame(maxWidth: .infinity)
                    .cornerRadius(10)
                }
                .disabled(isUnlocked || isSkipped)
                .padding(.bottom, 20)
            }
            .navigationDestination(isPresented: $isSkipped) {
                SigninView(viewModel: authViewModel)
            }
            .navigationDestination(isPresented: $isUnlocked) {
                MainTabView()
                    .environmentObject(authViewModel)
            }
            .onAppear {
                print("FaceIDView appeared")
                checkForStoredAuth()
            }
            .onChange(of: isUnlocked) { _, newValue in
                print("isUnlocked changed to: \(newValue)")
            }
            .onChange(of: isSkipped) { _, newValue in
                print("isSkipped changed to: \(newValue)")
            }
        }
    }
    
    private func checkForStoredAuth() {
        // Check if there's a stored authentication token
        if let token = UserDefaults.standard.string(forKey: "authToken"), !token.isEmpty {
            print("Found stored auth token: \(token.prefix(20))...")
            // If token exists, can auto-authenticate after Face ID
        } else {
            print("No stored auth token found")
        }
    }
    
    private func authenticate() {
        let context = LAContext()
        var authError: NSError?
        
        if context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &authError) {
            let reason = "Unlock app with Face ID"
            context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: reason) { success, error in
                DispatchQueue.main.async {
                    if success {
                        print("Face ID authentication successful")
                        self.handleSuccessfulFaceID()
                    } else {
                        self.errorMessage = error?.localizedDescription ?? "Authentication failed"
                        print("Face ID authentication failed: \(self.errorMessage ?? "Unknown error")")
                    }
                }
            }
        } else {
            errorMessage = authError?.localizedDescription ?? "Face ID not available"
            print("Face ID not available: \(errorMessage ?? "Unknown error")")
        }
    }
    
    private func handleSuccessfulFaceID() {
        // After successful Face ID, always proceed to main app
        if let token = UserDefaults.standard.string(forKey: "authToken"), !token.isEmpty {
            print("Restoring user session with token: \(token.prefix(20))...")
            
            authViewModel.saveToken(token)
            authViewModel.isAuthenticated = true
            authViewModel.fetchUserProfile()
        } else {
            print("No stored token found, but Face ID successful - setting authenticated state")
            authViewModel.isAuthenticated = true
        }
        isUnlocked = true
    }
}

struct MainTabView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @State private var selectedTab = 0
    @State private var navigationPath = NavigationPath()
    
    var body: some View {
        NavigationStack(path: $navigationPath) {
            ZStack {
                
                Color.appBackgroundGray
                    .ignoresSafeArea(.all)
    
                Group {
                    switch selectedTab {
                    case 0:
                        HomeView(selectedTab: $selectedTab, navigationPath: $navigationPath)
                            .environmentObject(authViewModel)
                    case 1:
                        MapView(
                            selectedTab: $selectedTab,
                            navigationPath: $navigationPath,
                            tripViewModel: TripViewModel(token: UserDefaults.standard.string(forKey: "authToken") ?? "")
                        )
                        .environmentObject(authViewModel)
                    case 2:
                    
                        ExploreScreen(selectedTab: $selectedTab, navigationPath: $navigationPath)
                            .environmentObject(authViewModel)
                    case 3:
                        TripView()
                            .environmentObject(authViewModel)
                    case 4:
                        ProfileView(selectedTab: $selectedTab, navigationPath: $navigationPath)
                            .environmentObject(authViewModel)
                    default:
                        HomeView(selectedTab: $selectedTab, navigationPath: $navigationPath)
                            .environmentObject(authViewModel)
                    }
                }
                
                VStack(spacing: 0) {
                    Spacer()
                    
                    VStack(spacing: 0) {
                        CustomTabBar(selectedTab: $selectedTab, navigationPath: $navigationPath)
                            .padding(.horizontal, 16)
                            .padding(.top, 16)
                            .padding(.bottom, 16)
                            .background(Color.appWhite)
                            .shadow(color: Color.appSignup.opacity(0.2), radius: 10, x: 0, y: -5)
                        if getSafeAreaBottom() > 0 {
                            Color.appWhite
                                .frame(height: getSafeAreaBottom())
                        }
                    }
                }
                .ignoresSafeArea(.container, edges: .bottom)
            }
            .navigationBarHidden(true)
            .onAppear {
                print("MainTabView appeared")
                if authViewModel.isAuthenticated && authViewModel.name.isEmpty && !authViewModel.isLoading {
                    print("MainTabView triggering profile fetch")
                    authViewModel.fetchUserProfile()
                }
            }
        }
    }
    
    private func getSafeAreaBottom() -> CGFloat {
        guard let windowScene = UIApplication.shared.connectedScenes
            .first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene,
              let window = windowScene.windows.first else {
            return 0
        }
        return window.safeAreaInsets.bottom
    }
}
