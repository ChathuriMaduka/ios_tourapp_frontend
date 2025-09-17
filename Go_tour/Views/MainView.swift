import SwiftUI

struct MainView: View {
    @StateObject private var authViewModel = AuthViewModel()
    @State private var selectedTab = 0
    @State private var navigationPath = NavigationPath()

    var body: some View {
        NavigationStack(path: $navigationPath) {
            ZStack {
                // Display the appropriate view based on selectedTab
                switch selectedTab {
                case 0:
                    HomeView(selectedTab: $selectedTab, navigationPath: $navigationPath)
                        .environmentObject(authViewModel)
                case 3:
                    TripView()
                        .environmentObject(authViewModel)
                case 4:
                    ProfileView(selectedTab: $selectedTab, navigationPath: $navigationPath)
                        .environmentObject(authViewModel)
                default:
                    Text("Coming Soon")
                        .font(.appMainTitleBold)
                        .foregroundColor(.appBlack)
                }
                
                // Bottom Tab Bar
                VStack {
                    Spacer()
                    CustomTabBar(selectedTab: $selectedTab, navigationPath: $navigationPath)
                        .padding(.horizontal, 16)
                        .padding(.bottom, max(16, getSafeAreaBottom()))
                        .background(Color.appWhite)
                        .shadow(color: .appSignup.opacity(0.2), radius: 10, x: 0, y: -5)
                }
            }
            .background(Color.appBackgroundGray)
            .navigationBarHidden(true)
        }
    }
    
    // Helper function to get safe area insets
    private func getSafeAreaBottom() -> CGFloat {
        guard let windowScene = UIApplication.shared.connectedScenes
            .first(where: { $0.activationState == .foregroundActive }) as? UIWindowScene,
              let window = windowScene.windows.first else {
            return 0
        }
        return window.safeAreaInsets.bottom
    }
}

#Preview {
    MainView() // Ensure this is a simple view return
}
