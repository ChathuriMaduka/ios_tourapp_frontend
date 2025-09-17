import SwiftUI

struct SigninView: View {
    @ObservedObject var viewModel: AuthViewModel
    @State private var navigateToSignup = false // State to trigger navigation to SignupView
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Text("GoTour")
                    .font(.largeTitle)
                    .padding()
                
                // Name TextField with Icon
                HStack {
                    Image("user")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 20, height: 20)
                        .foregroundColor(.gray)
                    TextField("Enter Your Name", text: $viewModel.name)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                }
                .padding(.horizontal)
                
                // Password SecureField with Icon
                HStack {
                    Image("password")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 20, height: 20)
                        .foregroundColor(.gray)
                    SecureField("Enter Your Password", text: $viewModel.password)
                        .textFieldStyle(RoundedBorderTextFieldStyle())
                }
                .padding(.horizontal)
                
                if let error = viewModel.errorMessage {
                    Text(error)
                        .foregroundColor(.appError)
                        .padding()
                }
                
                if viewModel.isLoading {
                    ProgressView()
                } else {
                    Button("Sign In") {
                        viewModel.login()
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(.teal)
                    .foregroundColor(.appWhite)
                    .cornerRadius(10)
                    .padding()
                    .disabled(viewModel.name.isEmpty || viewModel.password.isEmpty)
                }
                
                // Navigation to SignupView
                Text("Create New Account")
                    .foregroundColor(.appSignup)
                    .padding()
                    .onTapGesture {
                        navigateToSignup = true
                        print("Navigating to SignupView")
                    }
            }
            .navigationDestination(isPresented: $viewModel.isAuthenticated) {
                MainView()
                    .environmentObject(viewModel)
            }
            .navigationDestination(isPresented: $navigateToSignup) {
                SignupView(viewModel: viewModel)
            }
        }
        .onAppear {
            print("SigninView appeared")
        }
    }
}

#Preview {
    SigninView(viewModel: AuthViewModel())
}
