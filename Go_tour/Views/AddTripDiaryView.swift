import SwiftUI
import PhotosUI

struct AddTripDiaryView: View {
    @EnvironmentObject var diaryViewModel: DiaryViewModel
    @Binding var isPresented: Bool
    @State private var selectedDate = Date()
    @State private var locationText = ""
    @State private var noteText = ""
    @State private var titleText = ""
    @State private var selectedPhotos: [PhotosPickerItem] = []
    @State private var photoURLs: [URL] = []
    @State private var showingDatePicker = false
    var tripId: String?

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                NavigationHeaderView(
                    isPresented: $isPresented,
                    canSave: canSave,
                    isSaving: diaryViewModel.isLoading,
                    saveAction: saveEntry
                )
                
                if let errorMessage = diaryViewModel.errorMessage {
                    Text(errorMessage)
                        .foregroundColor(.red)
                        .font(.system(size: 14))
                        .padding(.horizontal, 20)
                        .padding(.top, 8)
                }
                
                ScrollView {
                    VStack(spacing: 24) {
                        PhotosSectionView(
                            photoURLs: $photoURLs,
                            selectedPhotos: $selectedPhotos
                        )
                        .padding(.top, 32)
                        
                        TitleSectionView(titleText: $titleText)
                        
                        DateSectionView(
                            selectedDate: $selectedDate,
                            showingDatePicker: $showingDatePicker
                        )
                        
                       
                        LocationSectionView(locationText: $locationText)
                        
                    
                        NoteSectionView(noteText: $noteText)
                        
                        Spacer(minLength: 50)
                    }
                    .padding(.horizontal, 20)
                }
                .background(Color.appBackgroundGray)
            }
            .navigationBarHidden(true)
            .sheet(isPresented: $showingDatePicker) {
                DatePickerSheet(selectedDate: $selectedDate, isPresented: $showingDatePicker)
            }
            .onChange(of: selectedPhotos) {
                Task {
                    await loadPhotoURLs()
                }
            }
            .overlay(
                Group {
                    if diaryViewModel.isLoading {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle())
                            .scaleEffect(1.5)
                            .background(Color.black.opacity(0.3))
                    }
                }
            )
            .onDisappear {
                cleanupTemporaryFiles()
            }
        }
    }
    
    private var canSave: Bool {
        !titleText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !noteText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !diaryViewModel.isLoading
    }
    
    private func saveEntry() {
        guard canSave else { return }
        
        Task {
            let success = await diaryViewModel.addDiaryEntry(
                title: titleText.trimmingCharacters(in: .whitespacesAndNewlines),
                content: noteText.trimmingCharacters(in: .whitespacesAndNewlines),
                date: selectedDate,
                location: locationText.trimmingCharacters(in: .whitespacesAndNewlines),
                tripId: tripId,
                photos: photoURLs.isEmpty ? nil : photoURLs
            )
            
            if success {
              
                titleText = ""
                noteText = ""
                locationText = ""
                selectedPhotos.removeAll()
                photoURLs.removeAll()
                selectedDate = Date()
                isPresented = false
            }
           
        }
    }
    
    @MainActor
    private func loadPhotoURLs() async {
        var newURLs: [URL] = []
        
        for (index, item) in selectedPhotos.enumerated() {
            do {
                if let data = try await item.loadTransferable(type: Data.self),
                   let uiImage = UIImage(data: data) {
                    let url = try saveImageToTemporaryDirectory(uiImage: uiImage, index: index)
                    newURLs.append(url)
                }
            } catch {
                print("Error loading photo \(index): \(error)")
                DispatchQueue.main.async {
                    self.diaryViewModel.errorMessage = "Failed to load one or more photos. Please try again."
                }
            }
        }
        photoURLs = newURLs
        print("Loaded \(newURLs.count) photos to temporary directory")
    }
    
    private func saveImageToTemporaryDirectory(uiImage: UIImage, index: Int) throws -> URL {
        guard let data = uiImage.jpegData(compressionQuality: 0.8) else {
            throw NSError(
                domain: "ImageProcessingError",
                code: -1,
                userInfo: [NSLocalizedDescriptionKey: "Failed to convert image to JPEG"]
            )
        }
        
        let tempDir = FileManager.default.temporaryDirectory
        let fileName = "diary_photo_\(UUID().uuidString)_\(index).jpg"
        let fileURL = tempDir.appendingPathComponent(fileName)
        
        try data.write(to: fileURL)
        print("Saved temporary image: \(fileName)")
        return fileURL
    }
    
    private func cleanupTemporaryFiles() {
        for url in photoURLs {
            if url.path.contains(NSTemporaryDirectory()) {
                try? FileManager.default.removeItem(at: url)
                print("Cleaned up temporary file on view disappear: \(url.lastPathComponent)")
            }
        }
        photoURLs.removeAll()
    }
}

struct NavigationHeaderView: View {
    @Binding var isPresented: Bool
    let canSave: Bool
    let isSaving: Bool
    let saveAction: () -> Void
    
    var body: some View {
        HStack {
            Button("Cancel") {
                isPresented = false
            }
            .foregroundColor(.appTextGray)
            .disabled(isSaving)
            
            Spacer()
            
            Text("New Entry")
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(.appBlack)
            
            Spacer()
            
            Button("Save") {
                saveAction()
            }
            .foregroundColor(canSave ? .appSignup : .appDarkGray)
            .font(.system(size: 16, weight: .medium))
            .disabled(!canSave)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
        .background(Color.appWhite)
    }
}

struct PhotosSectionView: View {
    @Binding var photoURLs: [URL]
    @Binding var selectedPhotos: [PhotosPickerItem]
    
    var body: some View {
        VStack(spacing: 16) {
            Text("Add Photos")
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(.appBlack)
            
            Text("Add photos to your entry")
                .font(.system(size: 14))
                .foregroundColor(.appTextGray)
            
            if !photoURLs.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(photoURLs.indices, id: \.self) { index in
                            if let image = loadImage(from: photoURLs[index]) {
                                Image(uiImage: image)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 100, height: 100)
                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                                    .shadow(color: .black.opacity(0.1), radius: 4, x: 0, y: 2)
                                    .overlay(
                                        Button(action: {
                                            photoURLs.remove(at: index)
                                            if index < selectedPhotos.count {
                                                selectedPhotos.remove(at: index)
                                            }
                                        }) {
                                            Image(systemName: "xmark.circle.fill")
                                                .foregroundColor(.red)
                                                .background(Color.white)
                                                .clipShape(Circle())
                                        }
                                        .offset(x: 8, y: -8),
                                        alignment: .topTrailing
                                    )
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                }
            }
            
            PhotosPicker(
                selection: $selectedPhotos,
                maxSelectionCount: 5,
                matching: .images
            ) {
                HStack(spacing: 8) {
                    Image(systemName: photoURLs.isEmpty ? "photo" : "photo.fill")
                        .font(.system(size: 16))
                    
                    Text(photoURLs.isEmpty ? "Add Photos" : "Add More Photos")
                        .font(.system(size: 16, weight: .medium))
                }
                .foregroundColor(.appWhite)
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
                .background(Color.appSignup)
                .clipShape(RoundedRectangle(cornerRadius: 25))
            }
        }
    }
    
    private func loadImage(from url: URL) -> UIImage? {
        do {
            let data = try Data(contentsOf: url)
            return UIImage(data: data)
        } catch {
            print("Error loading image from URL \(url): \(error)")
            return nil
        }
    }
}

struct TitleSectionView: View {
    @Binding var titleText: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Title")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.appBlack)
                Spacer()
            }
            
            TextField("Enter diary title", text: $titleText)
                .font(.system(size: 16))
                .foregroundColor(.appBlack)
                .padding(.horizontal, 16)
                .padding(.vertical, 16)
                .background(Color.appBorderGray.opacity(0.2))
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }
}

struct DateSectionView: View {
    @Binding var selectedDate: Date
    @Binding var showingDatePicker: Bool
    private var dateFormatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        return formatter
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Date")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.appBlack)
                Spacer()
            }
            
            Button(action: {
                showingDatePicker = true
            }) {
                HStack {
                    Text(dateFormatter.string(from: selectedDate))
                        .font(.system(size: 16))
                        .foregroundColor(.appBlack)
                    
                    Spacer()
                    
                    Image(systemName: "calendar")
                        .font(.system(size: 16))
                        .foregroundColor(.appDarkGray)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 16)
                .background(Color.appBorderGray.opacity(0.2))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
    }
}

struct LocationSectionView: View {
    @Binding var locationText: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Location")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.appBlack)
                Spacer()
            }
            
            HStack {
                TextField("Add Location", text: $locationText)
                    .font(.system(size: 16))
                    .foregroundColor(.appBlack)
                
                Spacer()
                
                Image(systemName: "location")
                    .font(.system(size: 16))
                    .foregroundColor(.appDarkGray)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 16)
            .background(Color.appBorderGray.opacity(0.2))
            .clipShape(RoundedRectangle(cornerRadius: 12))
        }
    }
}

struct NoteSectionView: View {
    @Binding var noteText: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Note")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.appBlack)
                Spacer()
            }
            
            ZStack(alignment: .topLeading) {
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.appBorderGray.opacity(0.2))
                    .frame(minHeight: 120)
                
                TextEditor(text: $noteText)
                    .font(.system(size: 16))
                    .foregroundColor(.appBlack)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 12)
                    .background(Color.clear)
                    .scrollContentBackground(.hidden)
                
                if noteText.isEmpty {
                    Text("Add your notes here...")
                        .font(.system(size: 16))
                        .foregroundColor(.appTextGray)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 20)
                        .allowsHitTesting(false)
                }
            }
        }
    }
}

struct DatePickerSheet: View {
    @Binding var selectedDate: Date
    @Binding var isPresented: Bool
    
    var body: some View {
        NavigationView {
            VStack {
                DatePicker("Select Date", selection: $selectedDate, displayedComponents: .date)
                    .datePickerStyle(.wheel)
                    .padding()
                
                Spacer()
            }
            .navigationTitle("Select Date")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        isPresented = false
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        isPresented = false
                    }
                }
            }
        }
    }
}
