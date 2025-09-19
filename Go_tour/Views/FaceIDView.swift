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
        NavigationStack {
            VStack(spacing: 20) {
                Text("Authenticate with Face ID")
                    .font(.title)
                    .padding()
                
                if let error = errorMessage {
                    Text(error)
                        .foregroundColor(.appRed)
                        .padding()
                }
                
                Spacer()
                
                Button(action: authenticate) {
                    Image(systemName: "faceid")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 50, height: 50)
                        .foregroundColor(.appBlack)
                }
                .disabled(isUnlocked || isSkipped)
                
                Spacer()
                
                if isUnlocked || isSkipped {
                    Text("Redirecting...")
                        .foregroundColor(.appSignup)
                }
                
                Spacer()
                
                Button(action: {
                    isSkipped = true
                    print("Skip button pressed, isSkipped: \(isSkipped)")
                }) {
                    HStack {
                        Text("Skip")
                            .font(.headline)
                            .foregroundColor(.appSignup)
                        Image(systemName: "arrow.right")
                            .foregroundColor(.appSignup)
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
                HomeView(selectedTab: $selectedTab, navigationPath: $navigationPath)
                    .environmentObject(authViewModel) // Pass authViewModel to HomeView
            }
        }
        .onAppear {
            print("FaceIDView appeared")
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
                        handleSuccess()
                    } else {
                        handleFailure(error)
                    }
                }
            }
        } else {
            errorMessage = authError?.localizedDescription ?? "Face ID not available"
            print("Face ID not available: \(errorMessage ?? "Unknown error")")
        }
    }
    
    private func handleSuccess() {
        print("Authentication successful")
        if let token = UserDefaults.standard.string(forKey: "authToken") {
            authViewModel.saveToken(token)
            authViewModel.isAuthenticated = true
        }
        // Trigger navigation to home
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            self.isUnlocked = true
        }
    }
    
    private func handleFailure(_ error: Error?) {
        errorMessage = error?.localizedDescription ?? "Authentication failed"
        print("Authentication failed: \(errorMessage ?? "Unknown error")")
    }
}

#Preview {
    FaceIDView()
        .environmentObject(AuthViewModel())
}
