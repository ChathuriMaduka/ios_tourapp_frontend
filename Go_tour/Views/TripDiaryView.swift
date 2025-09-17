import SwiftUI

struct TripDiaryView: View {
    @Environment(\.presentationMode) var presentationMode
    @EnvironmentObject var authViewModel: AuthViewModel // Optional, if needed
    
    var body: some View {
        VStack(spacing: 30) {
            Text("Trip Diary")
                .font(.appMainTitleBold)
                .foregroundColor(.appBlack)
            
            Text("Your travel memories and diary entries will be displayed here")
                .font(.appInputValueRegular)
                .foregroundColor(.appTextGray)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
            
            Spacer()
        }
        .padding(.top, 30)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button("Cancel") {
                    presentationMode.wrappedValue.dismiss()
                }
            }
        }
    }
}

#if DEBUG
struct TripDiaryView_Previews: PreviewProvider {
    static var previews: some View {
        TripDiaryView()
            .environmentObject(AuthViewModel())
    }
}
#endif
