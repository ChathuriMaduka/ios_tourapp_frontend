import SwiftUI

struct SignupView: View {
    @ObservedObject var viewModel: AuthViewModel
    @State private var navigateToSignin = false // State to trigger navigation to SigninView
    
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
                
                // Re-enter Password SecureField with Icon
                HStack {
                    Image("password")
                        .resizable()
                        .scaledToFit()
                        .frame(width: 20, height: 20)
                        .foregroundColor(.gray)
                    SecureField("Re-enter Your Password", text: Binding(
                        get: { viewModel.reenterPassword ?? "" },
                        set: { viewModel.reenterPassword = $0 }
                    ))
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                }
                .padding(.horizontal)
                
                if let error = viewModel.errorMessage {
                    Text(error)
                        .foregroundColor(.appError)
                        .padding(.horizontal)
                }
                
                if viewModel.isLoading {
                    ProgressView()
                        .padding(.horizontal)
                } else {
                    Button("Sign Up") {
                        viewModel.signup()
                        print("Signup initiated")
                    }
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.teal)
                    .foregroundColor(.appWhite)
                    .cornerRadius(10)
                    .padding(.horizontal)
                    .disabled(viewModel.name.isEmpty || viewModel.password.isEmpty || (viewModel.reenterPassword ?? "").isEmpty)
                }
                
                // Navigation to SigninView
                HStack {
                    Text("Already Have Account? ")
                        .foregroundColor(.black)
                    Text("Sign In")
                        .foregroundColor(.appSkipButton)
                        .onTapGesture {
                            navigateToSignin = true
                            print("Navigating to SigninView")
                        }
                }
                .padding(.horizontal)
            }
            .navigationDestination(isPresented: $viewModel.isAuthenticated) {
                MainView()
                    .environmentObject(viewModel)
            }
            .navigationDestination(isPresented: $navigateToSignin) {
                SigninView(viewModel: viewModel)
            }
        }
    }
}

#Preview {
    SignupView(viewModel: AuthViewModel())
}
