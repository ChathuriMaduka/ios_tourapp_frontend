import SwiftUI


struct SharedTabBarButton: View {
    let icon: String
    let title: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 20))
                Text(title)
                    .font(.appCaption)
            }
            .foregroundColor(isSelected ? .appSignup : .appDarkGray)
            .frame(maxWidth: .infinity)
        }
    }
}


struct SharedCustomTextField: View {
    let placeholder: String
    @Binding var text: String
    
    var body: some View {
        TextField(placeholder, text: $text)
            .font(.appSecondaryTitleRegular)
            .padding()
            .background(Color.appLightGray)
            .cornerRadius(12)
            .padding(.horizontal, 16)
    }
}


struct SharedCustomDateField: View {
    let placeholder: String
    let date: Date
    @Binding var showingPicker: Bool
    
    var body: some View {
        Button(action: {
            showingPicker = true
        }) {
            HStack {
                Text(placeholder)
                    .foregroundColor(.appTextGray)
                    .font(.appSecondaryTitleRegular)
                Spacer()
                Text(formatDate(date))
                    .foregroundColor(.appBlack)
                    .font(.appSecondaryTitleRegular)
            }
            .padding()
            .background(Color.appLightGray)
            .cornerRadius(12)
            .padding(.horizontal, 16)
        }
    }
    
    private func formatDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }
}


struct SharedCustomTextArea: View {
    let placeholder: String
    @Binding var text: String
    
    var body: some View {
        VStack(alignment: .leading) {
            TextEditor(text: $text)
                .font(.appSecondaryTitleRegular)
                .frame(minHeight: 100)
                .padding(8)
                .background(Color.appLightGray)
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.appBorderGray, lineWidth: 1)
                )
            
            if text.isEmpty {
                Text(placeholder)
                    .foregroundColor(.appTextGray)
                    .font(.appSecondaryTitleRegular)
                    .padding(.leading, 12)
                    .padding(.top, -90)
                    .allowsHitTesting(false)
            }
        }
        .padding(.horizontal, 16)
    }
}


struct SharedDatePickerSheet: View {
    let title: String
    @Binding var selectedDate: Date
    @Binding var isPresented: Bool
    
    var body: some View {
        NavigationView {
            VStack {
                DatePicker(
                    title,
                    selection: $selectedDate,
                    displayedComponents: [.date, .hourAndMinute]
                )
                .datePickerStyle(WheelDatePickerStyle())
                .padding()
                
                Spacer()
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        isPresented = false
                    }
                    .foregroundColor(.appTextGray)
                    .font(.appSecondaryTitleRegular)
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        isPresented = false
                    }
                    .foregroundColor(.appSignup)
                    .font(.appSecondaryTitleSemibold)
                }
            }
        }
    }
}
