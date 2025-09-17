//
//  TripView.swift
//  Go_tour
//
//  Created by Chathuri Maduka on 2025-09-10.
//

import SwiftUI

struct AddTripView: View {
    @Environment(\.presentationMode) var presentationMode
    @State private var tripName = ""
    @State private var destination = ""
    @State private var startDate = Date()
    @State private var endDate = Date()
    @State private var notes = ""
    @State private var saveToCalendar = false
    
    var body: some View {
        NavigationView {
            VStack(spacing: 16) {
                // Header
                HStack {
                    Button(action: { presentationMode.wrappedValue.dismiss() }) {
                        Image(systemName: "chevron.left")
                            .foregroundColor(.appBlack)
                    }
                    Spacer()
                    Text("Add Trip")
                        .font(.appMainTitleBold)
                        .foregroundColor(.appBlack)
                    Spacer()
                }
                .padding(.top, UIApplication.shared.windows.first?.safeAreaInsets.top ?? 8)
                
                // Form Fields
                VStack(spacing: 12) {
                    TextField("Trip Name", text: $tripName)
                        .font(.appInputValueRegular)
                        .foregroundColor(.appTextGray)
                        .padding()
                        .background(Color.appLightBlue.opacity(0.2))
                        .cornerRadius(12)
                    
                    TextField("Destination", text: $destination)
                        .font(.appInputValueRegular)
                        .foregroundColor(.appTextGray)
                        .padding()
                        .background(Color.appLightBlue.opacity(0.2))
                        .cornerRadius(12)
                    
                    DatePicker("Start Date", selection: $startDate, displayedComponents: .date)
                        .font(.appInputValueRegular)
                        .foregroundColor(.appTextGray)
                        .padding()
                        .background(Color.appLightBlue.opacity(0.2))
                        .cornerRadius(12)
                    
                    DatePicker("End Date", selection: $endDate, displayedComponents: .date)
                        .font(.appInputValueRegular)
                        .foregroundColor(.appTextGray)
                        .padding()
                        .background(Color.appLightBlue.opacity(0.2))
                        .cornerRadius(12)
                    
                    TextField("Any initial plan or note", text: $notes, axis: .vertical)
                        .font(.appInputValueRegular)
                        .foregroundColor(.appTextGray)
                        .padding()
                        .frame(minHeight: 100)
                        .background(Color.appLightBlue.opacity(0.2))
                        .cornerRadius(12)
                }
                .padding(.horizontal, 16)
                
                // Save to Calendar Toggle
                Toggle(isOn: $saveToCalendar) {
                    Text("Save to Calendar")
                        .font(.appInputValueRegular)
                        .foregroundColor(.appTextGray)
                }
                .padding(.horizontal, 16)
                
                Spacer()
            }
            .background(Color.appBackgroundGray.ignoresSafeArea())
            .navigationBarHidden(true)
        }
    }
}

struct TripView_Previews: PreviewProvider {
    static var previews: some View {
        AddTripView()
    }
}
