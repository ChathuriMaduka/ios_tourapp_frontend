import SwiftUI

struct ContentView: View {
    @StateObject private var authViewModel = AuthViewModel()
    
    var body: some View {
        NavigationView {
            if authViewModel.isAuthenticated {
                MainView()
                    .environmentObject(authViewModel)
            } else {
                VStack {
                    NavigationLink(destination: SignupView(viewModel: authViewModel)) {
                        Text("Sign Up")
                            .font(.appButtonTitle)
                            .foregroundColor(.appSignup)
                            .padding()
                            .background(Color.appSignup.opacity(0.15))
                            .cornerRadius(10)
                    }
                    NavigationLink(destination: SigninView(viewModel: authViewModel)) {
                        Text("Sign In")
                            .font(.appButtonTitle)
                            .foregroundColor(.appSignup)
                            .padding()
                            .background(Color.appSignup.opacity(0.15))
                            .cornerRadius(10)
                    }
                }
            }
        }
        .navigationViewStyle(.stack)
    }
}

#Preview {
    ContentView()
}
