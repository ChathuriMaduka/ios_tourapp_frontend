import SwiftUI

struct MainView: View {
    @StateObject private var authViewModel = AuthViewModel()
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
                        MapView(selectedTab: $selectedTab, navigationPath: $navigationPath, tripViewModel: TripViewModel(token: UserDefaults.standard.string(forKey: "authToken") ?? ""))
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
                        Text("Coming Soon")
                            .font(.appMainTitleBold)
                            .foregroundColor(.appBlack)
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

#Preview {
    MainView()
}
