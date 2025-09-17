import SwiftUI
import LocalAuthentication

struct FaceIDView: View {
    @EnvironmentObject var authViewModel: AuthViewModel
    @State private var isUnlocked = false
    @State private var errorMessage: String?
    @State private var isSkipped = false // State for skip action
    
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
                
                Spacer() // Push the button to the center vertically
                
                Button(action: authenticate) {
                    Image(systemName: "faceid")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 50, height: 50)
                        .foregroundColor(.appBlack)
                }
                .disabled(isUnlocked || isSkipped)
                
                Spacer() // Push the button to the center vertically
                
                if isUnlocked || isSkipped {
                    Text("Redirecting...")
                        .foregroundColor(.appSignup) // Use appSignup
                }
                
                Spacer() // Push the Skip button to the bottom
                
                Button(action: {
                    isSkipped = true
                    print("Skip button pressed, isSkipped: \(isSkipped)") // Debug log
                }) {
                    HStack {
                        Text("Skip")
                            .font(.headline)
                            .foregroundColor(.appSignup) // Use appSignup
                        Image(systemName: "arrow.right")
                            .foregroundColor(.appSignup) // Use appSignup
                    }
                    .padding()
                    .frame(maxWidth: .infinity)
                    .cornerRadius(10)
                }
                .disabled(isUnlocked || isSkipped)
                .padding(.bottom, 20)
            }
            
            // Navigate to SigninView when isSkipped is true
            .navigationDestination(isPresented: $isSkipped) {
                SigninView(viewModel: authViewModel)
            }
            // Navigate to ContentView when isUnlocked is true
            .navigationDestination(isPresented: $isUnlocked) {
                ContentView()
            }
        }
        .onAppear {
            print("FaceIDView appeared") // Debug log
        }
    }
    
    private func authenticate() {
        let context = LAContext()
        let reason = "Unlock app with Face ID"
        
        context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, localizedReason: reason) { success, error in
            DispatchQueue.main.async {
                if success {
                    isUnlocked = true
                    print("Authentication successful, isUnlocked: \(isUnlocked)") // Debug log
                    if let token = UserDefaults.standard.string(forKey: "authToken") {
                        authViewModel.saveToken(token)
                        authViewModel.isAuthenticated = true
                    }
                } else {
                    errorMessage = error?.localizedDescription ?? "Authentication failed"
                    print("Authentication failed: \(errorMessage ?? "Unknown error")") // Debug log
                }
            }
        }
    }
}

#Preview {
    FaceIDView()
        .environmentObject(AuthViewModel())
}
