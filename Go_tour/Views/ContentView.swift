import SwiftUI

struct ContentView: View {
    @StateObject private var authViewModel = AuthViewModel() // Ensure view model is initialized
    
    var body: some View {
        NavigationView {
            if authViewModel.isAuthenticated {
                Text("Welcome, \(authViewModel.name)!") // Replace with your home view
            } else {
                VStack {
                    NavigationLink(destination: SignupView(viewModel: authViewModel)) {
                        Text("Sign Up")
                    }
                    NavigationLink(destination: SigninView(viewModel: authViewModel)) {
                        Text("Sign In")
                    }
                }
            }
        }
    }
}

#Preview {
    ContentView()
}
