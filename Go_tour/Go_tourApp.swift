import SwiftUI
import LocalAuthentication

@main
struct Go_tourApp: App {
    var body: some Scene {
        WindowGroup {
            SplashView()
        }
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        Group {
            SplashView()
                .previewDisplayName("Splash Screen")
            
            FaceIDView()
                .environmentObject(AuthViewModel())
                .previewDisplayName("Face ID Screen")
        }
    }
}
