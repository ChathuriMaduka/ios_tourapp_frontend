import SwiftUI

// Custom identifiable type for alert
struct AlertItem: Identifiable {
    let id = UUID()
    let title: Text
    let message: Text
    let dismissButton: Alert.Button
}

struct EditProfileView: View {
    @Environment(\.presentationMode) var presentationMode
    @EnvironmentObject var authViewModel: AuthViewModel
    @State private var name: String = ""
    @State private var email: String = "" // Added email field
    @State private var location: String = ""
    @State private var showImagePicker = false
    @State private var selectedImage: UIImage? = nil
    @State private var alertItem: AlertItem? = nil
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 30) {
                    // Header
                    Text("Edit Profile")
                        .font(.appMainTitleBold)
                        .foregroundColor(.appBlack)
                        .padding(.top, 20)
                    
                    // Profile Image Section
                    ZStack {
                        if let image = selectedImage {
                            // Show the selected image
                            Image(uiImage: image)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 120, height: 120)
                                .clipShape(Circle())
                                .overlay(Circle().stroke(Color.appBorderGray, lineWidth: 1))
                        } else if let profilePhotoFilename = authViewModel.profilePhoto, !profilePhotoFilename.isEmpty {
                            // Show existing profile photo with cache busting
                            AsyncImage(url: URL(string: "http://localhost:3000/uploads/\(profilePhotoFilename)?cacheBuster=\(UUID().uuidString)")) { image in
                                image
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 120, height: 120)
                                    .clipShape(Circle())
                                    .overlay(Circle().stroke(Color.appBorderGray, lineWidth: 1))
                            } placeholder: {
                                Circle()
                                    .fill(Color.appLightGray)
                                    .frame(width: 120, height: 120)
                                    .overlay(
                                        ProgressView()
                                            .foregroundColor(.appDarkGray)
                                    )
                            }
                        } else {
                            // Show default placeholder
                            Circle()
                                .fill(Color.appLightGray)
                                .frame(width: 120, height: 120)
                                .overlay(
                                    Image(systemName: "person.fill")
                                        .font(.system(size: 50))
                                        .foregroundColor(.appDarkGray)
                                )
                        }
                        
                        VStack {
                            Spacer()
                            HStack {
                                Spacer()
                                Button(action: {
                                    showImagePicker = true
                                }) {
                                    ZStack {
                                        Circle()
                                            .fill(Color.appSignup)
                                            .frame(width: 36, height: 36)
                                            .shadow(color: .black.opacity(0.2), radius: 4, x: 0, y: 2)
                                        
                                        Image(systemName: "camera.fill")
                                            .font(.system(size: 16, weight: .medium))
                                            .foregroundColor(.white)
                                    }
                                }
                                .offset(x: -5, y: -5)
                            }
                        }
                    }
                    .frame(width: 120, height: 120)
                    .padding(.bottom, 20)
                    
                    // Name Field
                    TextField("Name", text: $name)
                        .font(.appInputValueRegular)
                        .padding()
                        .background(Color.appLightGray)
                        .cornerRadius(8)
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(Color.appBorderGray, lineWidth: 1)
                        )
                    
                    // NEW: Email Field
                    TextField("Email", text: $email)
                        .font(.appInputValueRegular)
                        .padding()
                        .background(Color.appLightGray)
                        .cornerRadius(8)
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(Color.appBorderGray, lineWidth: 1)
                        )
                    
                    // Location Field
                    TextField("Location", text: $location)
                        .font(.appInputValueRegular)
                        .padding()
                        .background(Color.appLightGray)
                        .cornerRadius(8)
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(Color.appBorderGray, lineWidth: 1)
                        )
                    
                    // Save Button
                    Button(action: {
                        saveProfile()
                    }) {
                        Text("Save Changes")
                            .font(.appButtonTitle)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.appSignup)
                            .cornerRadius(12)
                            .shadow(color: Color.appSignup.opacity(0.3), radius: 8, x: 0, y: 4)
                    }
                    .padding(.horizontal, 20)
                    .disabled(authViewModel.isLoading)
                    .opacity(authViewModel.isLoading ? 0.6 : 1.0)
                    
                    // Show loading indicator
                    if authViewModel.isLoading {
                        ProgressView()
                            .foregroundColor(.appSignup)
                    }
                    
                    Spacer()
                }
                .padding(.horizontal, 20)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .navigationBarLeading) {
                        Button("Cancel") {
                            presentationMode.wrappedValue.dismiss()
                        }
                        .foregroundColor(.appDarkGray)
                    }
                }
                .sheet(isPresented: $showImagePicker) {
                    ImagePicker(image: $selectedImage)
                }
                .alert(item: $alertItem) { alertItem in
                    Alert(title: alertItem.title, message: alertItem.message, dismissButton: alertItem.dismissButton)
                }
            }
            .background(Color.appWhite)
        }
        .onAppear {
            loadCurrentData()
        }
        .onChange(of: authViewModel.errorMessage) { oldValue, newValue in
            if let error = newValue {
                alertItem = AlertItem(
                    title: Text("Error"),
                    message: Text(error),
                    dismissButton: .default(Text("OK"))
                )
            }
        }
    }
    
    private func loadCurrentData() {
        name = authViewModel.name
        email = authViewModel.email // Load email
        location = authViewModel.location
        selectedImage = authViewModel.selectedImage
        
        // NEW: If no data in memory, fetch from server
        if authViewModel.name.isEmpty {
            authViewModel.fetchUserProfile()
        }
    }
    
    private func saveProfile() {
        authViewModel.name = name
        authViewModel.email = email // Save email
        authViewModel.location = location
        authViewModel.selectedImage = selectedImage
        
        authViewModel.editProfile {
            if self.authViewModel.errorMessage == nil {
                self.selectedImage = nil
                self.presentationMode.wrappedValue.dismiss()
            }
        }
    }
}

#if DEBUG
struct EditProfileView_Previews: PreviewProvider {
    static var previews: some View {
        EditProfileView()
            .environmentObject(AuthViewModel())
    }
}
#endif
