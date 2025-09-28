import SwiftUI
import PhotosUI
struct TravelDiaryView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var diaryViewModel: DiaryViewModel
    @State private var showingNewEntry = false
    
    var tripId: String?

    var body: some View {
        NavigationStack {
            ZStack {
            
                Color.appBackgroundGray
                    .ignoresSafeArea()
                
                Group {
                    if diaryViewModel.isLoading {
                        loadingView
                    } else if diaryViewModel.diaries.isEmpty {
                        emptyStateView
                    } else if let error = diaryViewModel.errorMessage {
                        errorView(error: error)
                    } else {
                        diaryEntriesList
                    }
                }
            }
            .navigationTitle(tripId != nil ? "Travel Diary" : "My Diary")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button(action: {
                        showingNewEntry = true
                    }) {
                        HStack(spacing: 6) {
                            Image(systemName: "plus")
                                .font(.system(size: 14, weight: .semibold))
                            Text("New Entry")
                                .font(.system(size: 14, weight: .semibold))
                        }
                        .foregroundColor(.appWhite)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(
                            RoundedRectangle(cornerRadius: 18)
                                .fill(Color.appSignup)
                        )
                    }
                    .shadow(color: Color.appSignup.opacity(0.25), radius: 4, x: 0, y: 2)
                }
            }
            .sheet(isPresented: $showingNewEntry) {
                AddTripDiaryView(isPresented: $showingNewEntry, tripId: tripId)
                    .environmentObject(diaryViewModel)
            }
            .task {
                await loadDiaries()
            }
            .refreshable {
                await loadDiaries()
            }
        }
    }
    
    private var loadingView: some View {
        VStack(spacing: 24) {
            ProgressView()
                .scaleEffect(1.2)
                .tint(.appSignup)
            
            Text("Loading diary entries...")
                .font(.appInputValueRegular)
                .foregroundColor(.appTextGray)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    private func errorView(error: String) -> some View {
        VStack(spacing: 24) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 48))
                .foregroundColor(.appError)
            
            VStack(spacing: 8) {
                Text("Something went wrong")
                    .font(.appSecondaryTitleSemibold)
                    .foregroundColor(.appBlack)
                
                Text(error)
                    .font(.appInputValueRegular)
                    .foregroundColor(.appTextGray)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }
            
            Button("Try Again") {
                Task {
                    await loadDiaries()
                }
            }
            .font(.appInputValueSemibold)
            .foregroundColor(.appWhite)
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.appSignup)
            )
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    private func loadDiaries() async {
        guard diaryViewModel.isTokenAvailable else {
            return
        }
        
        if let tripId = tripId {
            await diaryViewModel.fetchDiariesByTrip(tripId: tripId)
        } else {
            await diaryViewModel.fetchDiaries()
        }
    }
    
    private var filteredDiaries: [Diary] {
        if let tripId = tripId {
            return diaryViewModel.diaries.filter { $0.tripId == tripId }
        } else {
            return diaryViewModel.diaries.sorted { $0.date > $1.date }
        }
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 32) {
            VStack(spacing: 16) {
                ZStack {
                    Circle()
                        .fill(Color.appSignup.opacity(0.1))
                        .frame(width: 80, height: 80)
                    
                    Image(systemName: "book.closed")
                        .font(.system(size: 32))
                        .foregroundColor(.appSignup)
                }
                
                VStack(spacing: 8) {
                    Text(tripId != nil ? "No Trip Entries Yet" : "No Diary Entries Yet")
                        .font(.appSecondaryTitleSemibold)
                        .foregroundColor(.appBlack)
                    
                    Text(tripId != nil ?
                         "Start documenting this trip by creating your first entry" :
                         "Start documenting your experiences and memories")
                        .font(.appInputValueRegular)
                        .foregroundColor(.appTextGray)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                }
            }
            
            Button("Create First Entry") {
                showingNewEntry = true
            }
            .font(.appInputValueSemibold)
            .foregroundColor(.appWhite)
            .padding(.horizontal, 24)
            .padding(.vertical, 14)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.appSignup)
            )
            .shadow(color: Color.appSignup.opacity(0.25), radius: 4, x: 0, y: 2)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    private var diaryEntriesList: some View {
        ScrollView {
            LazyVStack(spacing: 16) {
                if tripId == nil {
                    if hasStandaloneEntries {
                        DiarySection(
                            title: "Personal Diary",
                            entries: standaloneEntries,
                            onDelete: deleteStandaloneEntries
                        )
                    }
                    
                    if hasTripEntries {
                        DiarySection(
                            title: "Trip Entries",
                            entries: tripEntries,
                            showTripInfo: true,
                            onDelete: deleteTripEntries
                        )
                    }
                } else {
                    ForEach(filteredDiaries) { diary in
                        NavigationLink(destination: DiaryDetailView(diary: diary)) {
                            ImprovedDiaryEntryCard(diary: diary)
                        }
                        .buttonStyle(PlainButtonStyle())
                    }
                }
                
                Color.clear
                    .frame(height: 100)
            }
            .padding(.horizontal, 20)
            .padding(.top, 16)
        }
    }
    
    private var standaloneEntries: [Diary] {
        diaryViewModel.diaries.filter { $0.tripId == nil }.sorted { $0.date > $1.date }
    }
    
    private var tripEntries: [Diary] {
        diaryViewModel.diaries.filter { $0.tripId != nil }.sorted { $0.date > $1.date }
    }
    
    private var hasStandaloneEntries: Bool {
        !standaloneEntries.isEmpty
    }
    
    private var hasTripEntries: Bool {
        !tripEntries.isEmpty
    }
    
    private func deleteEntries(offsets: IndexSet) {
        let diariesToDelete = offsets.map { filteredDiaries[$0] }
        deleteDiariesAsync(diariesToDelete)
    }
    
    private func deleteStandaloneEntries(offsets: IndexSet) {
        let diariesToDelete = offsets.map { standaloneEntries[$0] }
        deleteDiariesAsync(diariesToDelete)
    }
    
    private func deleteTripEntries(offsets: IndexSet) {
        let diariesToDelete = offsets.map { tripEntries[$0] }
        deleteDiariesAsync(diariesToDelete)
    }
    
    private func deleteDiariesAsync(_ diariesToDelete: [Diary]) {
        Task {
            for diary in diariesToDelete {
                let success = await diaryViewModel.deleteDiaryEntry(diaryId: diary.id)
                if !success {
                    break
                }
            }
        }
    }
}

struct DiarySection: View {
    let title: String
    let entries: [Diary]
    var showTripInfo: Bool = false
    let onDelete: (IndexSet) -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text(title)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundColor(.appBlack)
                
                Spacer()
                
                Text("\(entries.count)")
                    .font(.appCaption)
                    .foregroundColor(.appTextGray)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color.appLightGray)
                    )
            }
            
            LazyVStack(spacing: 12) {
                ForEach(entries) { diary in
                    NavigationLink(destination: DiaryDetailView(diary: diary)) {
                        ImprovedDiaryEntryCard(diary: diary, showTripInfo: showTripInfo)
                    }
                    .buttonStyle(PlainButtonStyle())
                }
            }
        }
    }
}

struct ImprovedDiaryEntryCard: View {
    let diary: Diary
    var showTripInfo: Bool = false
    
    var body: some View {
        HStack(spacing: 16) {
           
            ZStack {
                if let firstPhoto = diary.photo.first, !firstPhoto.isEmpty {
                    AsyncImage(url: imageURL(for: firstPhoto)) { phase in
                        switch phase {
                        case .success(let image):
                            image
                                .resizable()
                                .scaledToFill()
                                .frame(width: 72, height: 72)
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                        case .failure:
                            placeholderImage
                        case .empty:
                            loadingImageView
                        @unknown default:
                            placeholderImage
                        }
                    }
                } else {
                    placeholderImage
                }
                
                if diary.photo.count > 1 {
                    VStack {
                        HStack {
                            Spacer()
                            Text("\(diary.photo.count)")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(.appWhite)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(Color.appBlack.opacity(0.7))
                                )
                                .offset(x: -4, y: 4)
                        }
                        Spacer()
                    }
                }
            }
            
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(diary.title)
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(.appBlack)
                            .lineLimit(1)
                            .truncationMode(.tail)
                        
                        Text(diary.content)
                            .font(.system(size: 15, weight: .regular))
                            .foregroundColor(.appTextGray)
                            .lineLimit(2)
                            .truncationMode(.tail)
                    }
                    
                    Spacer(minLength: 8)
                    
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.appDarkGray)
                }
                
                HStack(spacing: 16) {
                    HStack(spacing: 4) {
                        Image(systemName: "calendar")
                            .font(.system(size: 12))
                            .foregroundColor(.appDarkGray)
                        
                        Text(calculateTimeAgo(from: diary.date))
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(.appDarkGray)
                    }
                    
                    if diary.photo.count > 0 {
                        HStack(spacing: 4) {
                            Image(systemName: "camera.fill")
                                .font(.system(size: 12))
                                .foregroundColor(.appSignup)
                            
                            Text(diary.photo.count == 1 ? "1 photo" : "\(diary.photo.count) photos")
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(.appSignup)
                        }
                    }
                    
                    if showTripInfo && diary.tripId != nil {
                        Text("• Trip")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(.appSignup)
                    }
                    
                    Spacer()
                }
                
                if !diary.location.isEmpty {
                    HStack(spacing: 4) {
                        Image(systemName: "location.fill")
                            .font(.system(size: 12))
                            .foregroundColor(.appSignup)
                        
                        Text(diary.location)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(.appDarkGray)
                            .lineLimit(1)
                    }
                }
            }
        }
        .padding(20)
        .background(
            RoundedRectangle(cornerRadius: 16)
                .fill(Color.appWhite)
                .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 4)
        )
    }
    
    private var placeholderImage: some View {
        RoundedRectangle(cornerRadius: 12)
            .fill(Color.appLightGray)
            .overlay {
                Image(systemName: diary.photo.isEmpty ? "note.text" : "photo")
                    .font(.system(size: 24))
                    .foregroundColor(.appDarkGray)
            }
            .frame(width: 72, height: 72)
    }
    
    private var loadingImageView: some View {
        RoundedRectangle(cornerRadius: 12)
            .fill(Color.appLightGray)
            .frame(width: 72, height: 72)
            .overlay {
                ProgressView()
                    .scaleEffect(0.8)
                    .tint(.appSignup)
            }
    }
    
    private func imageURL(for photoName: String) -> URL? {
        let baseURL = Constants.baseURL.replacingOccurrences(of: "/api", with: "")
        let fullURL = "\(baseURL)/Uploads/\(photoName)"
        return URL(string: fullURL)
    }
    
    private func calculateTimeAgo(from date: Date) -> String {
        let now = Date()
        let timeInterval = now.timeIntervalSince(date)
        let days = Int(timeInterval / 86400)
        
        if days == 0 {
            return "Today"
        } else if days == 1 {
            return "Yesterday"
        } else if days < 7 {
            return "\(days) days ago"
        } else if days < 30 {
            let weeks = days / 7
            return weeks == 1 ? "1 week ago" : "\(weeks) weeks ago"
        } else {
            let months = days / 30
            return months == 1 ? "1 month ago" : "\(months) months ago"
        }
    }
}

struct DiaryDetailView: View {
    let diary: Diary
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var diaryViewModel: DiaryViewModel
    @State private var showingDeleteAlert = false
    @State private var showingEditSheet = false
    @State private var showingShareSheet = false
    @State private var showingImageViewer = false
    @State private var selectedImageIndex = 0
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(diary.title)
                        .font(.largeTitle)
                        .fontWeight(.bold)
                    
                    HStack {
                        Text(diary.date, style: .date)
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        
                        if !diary.location.isEmpty {
                            Spacer()
                            HStack(spacing: 4) {
                                Image(systemName: "location")
                                    .font(.caption)
                                Text(diary.location)
                                    .font(.subheadline)
                            }
                            .foregroundColor(.secondary)
                        }
                    }
                }
                
                Divider()
                
                Text(diary.content)
                    .font(.body)
                    .lineSpacing(6)
                
                if !diary.photo.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Photos (\(diary.photo.count))")
                            .font(.headline)
                        
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 12) {
                                ForEach(Array(diary.photo.enumerated()), id: \.offset) { index, photoName in
                                    Button(action: {
                                        selectedImageIndex = index
                                        showingImageViewer = true
                                    }) {
                                        AsyncImage(url: imageURL(for: photoName)) { phase in
                                            switch phase {
                                            case .success(let image):
                                                image
                                                    .resizable()
                                                    .scaledToFill()
                                                    .frame(width: 120, height: 120)
                                                    .clipShape(RoundedRectangle(cornerRadius: 12))
                                            case .failure:
                                                RoundedRectangle(cornerRadius: 12)
                                                    .fill(Color(UIColor.systemGray5))
                                                    .frame(width: 120, height: 120)
                                                    .overlay {
                                                        VStack {
                                                            Image(systemName: "exclamationmark.triangle")
                                                                .font(.title2)
                                                                .foregroundColor(.red)
                                                            Text("Failed to load")
                                                                .font(.caption2)
                                                                .multilineTextAlignment(.center)
                                                        }
                                                        .foregroundColor(.secondary)
                                                    }
                                            case .empty:
                                                RoundedRectangle(cornerRadius: 12)
                                                    .fill(Color(UIColor.systemGray5))
                                                    .frame(width: 120, height: 120)
                                                    .overlay {
                                                        ProgressView()
                                                            .progressViewStyle(CircularProgressViewStyle())
                                                    }
                                            @unknown default:
                                                RoundedRectangle(cornerRadius: 12)
                                                    .fill(Color(UIColor.systemGray5))
                                                    .frame(width: 120, height: 120)
                                                    .overlay {
                                                        Image(systemName: "photo")
                                                            .font(.title2)
                                                            .foregroundColor(.secondary)
                                                    }
                                            }
                                        }
                                    }
                                    .buttonStyle(PlainButtonStyle())
                                }
                            }
                            .padding(.horizontal)
                        }
                    }
                } else {
                    Text("No photos attached")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                
                Spacer(minLength: 50)
            }
            .padding()
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Menu {
                    Button {
                        showingEditSheet = true
                    } label: {
                        Label("Edit", systemImage: "pencil")
                    }
                    
                    Button {
                        showingShareSheet = true
                    } label: {
                        Label("Share", systemImage: "square.and.arrow.up")
                    }
                    
                    Divider()
                    
                    Button(role: .destructive) {
                        showingDeleteAlert = true
                    } label: {
                        Label("Delete", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                        .foregroundColor(.appSignup)
                }
            }
        }
        .sheet(isPresented: $showingEditSheet) {
            EditDiaryView(diary: diary)
                .environmentObject(diaryViewModel)
        }
        .sheet(isPresented: $showingImageViewer) {
            ImageViewerSheet(
                images: diary.photo.compactMap { imageURL(for: $0) },
                selectedIndex: $selectedImageIndex,
                isPresented: $showingImageViewer
            )
        }
        .sheet(isPresented: $showingShareSheet) {
            DiaryShareSheet(diary: diary)
        }
        .alert("Delete Diary Entry", isPresented: $showingDeleteAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Delete", role: .destructive) {
                deleteDiary()
            }
        } message: {
            Text("Are you sure you want to delete this diary entry? This action cannot be undone.")
        }
    }
    
    private func imageURL(for photoName: String) -> URL? {
        let baseURL = Constants.baseURL.replacingOccurrences(of: "/api", with: "")
        let urlString = "\(baseURL)/Uploads/\(photoName)"
        return URL(string: urlString)
    }
    
    private func deleteDiary() {
        Task {
            let success = await diaryViewModel.deleteDiaryEntry(diaryId: diary.id)
            if success {
                dismiss()
            }
        }
    }
}

struct EditDiaryView: View {
    let diary: Diary
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject var diaryViewModel: DiaryViewModel
    
    @State private var title: String
    @State private var content: String
    @State private var location: String
    @State private var date: Date
    @State private var selectedPhotos: [PhotosPickerItem] = []
    @State private var newPhotoURLs: [URL] = []
    
    init(diary: Diary) {
        self.diary = diary
        self._title = State(initialValue: diary.title)
        self._content = State(initialValue: diary.content)
        self._location = State(initialValue: diary.location)
        self._date = State(initialValue: diary.date)
    }
    
    var body: some View {
        NavigationView {
            Form {
                Section("Basic Information") {
                    TextField("Title", text: $title)
                    DatePicker("Date", selection: $date, displayedComponents: .date)
                    TextField("Location", text: $location)
                }
                
                Section("Content") {
                    TextEditor(text: $content)
                        .frame(minHeight: 100)
                }
                
                Section("Add New Photos") {
                    PhotosPicker(
                        selection: $selectedPhotos,
                        maxSelectionCount: 5,
                        matching: .images
                    ) {
                        Label("Add Photos", systemImage: "photo.badge.plus")
                    }
                    
                    if !newPhotoURLs.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack {
                                ForEach(Array(newPhotoURLs.enumerated()), id: \.offset) { index, url in
                                    if let image = UIImage(contentsOfFile: url.path) {
                                        Image(uiImage: image)
                                            .resizable()
                                            .scaledToFill()
                                            .frame(width: 60, height: 60)
                                            .clipShape(RoundedRectangle(cornerRadius: 8))
                                            .overlay(
                                                Button(action: {
                                                    newPhotoURLs.remove(at: index)
                                                    if index < selectedPhotos.count {
                                                        selectedPhotos.remove(at: index)
                                                    }
                                                }) {
                                                    Image(systemName: "xmark.circle.fill")
                                                        .foregroundColor(.red)
                                                        .background(Color.white)
                                                        .clipShape(Circle())
                                                }
                                                .offset(x: 5, y: -5),
                                                alignment: .topTrailing
                                            )
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Edit Entry")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        saveChanges()
                    }
                    .disabled(title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                             content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ||
                             diaryViewModel.isLoading)
                }
            }
        }
        .onChange(of: selectedPhotos) {
            Task {
                await loadNewPhotos()
            }
        }
    }
    
    @MainActor
    private func loadNewPhotos() async {
        var urls: [URL] = []
        for item in selectedPhotos {
            do {
                if let data = try await item.loadTransferable(type: Data.self),
                   let uiImage = UIImage(data: data) {
                    let url = try saveImageToTemporaryDirectory(uiImage: uiImage)
                    urls.append(url)
                }
            } catch {
                
            }
        }
        newPhotoURLs = urls
    }
    
    private func saveImageToTemporaryDirectory(uiImage: UIImage) throws -> URL {
        guard let data = uiImage.jpegData(compressionQuality: 0.8) else {
            throw NSError(domain: "", code: -1, userInfo: [NSLocalizedDescriptionKey: "Failed to convert image to JPEG"])
        }
        let tempDir = FileManager.default.temporaryDirectory
        let fileName = UUID().uuidString + ".jpg"
        let fileURL = tempDir.appendingPathComponent(fileName)
        try data.write(to: fileURL)
        return fileURL
    }
    
    private func saveChanges() {
        Task {
            let success = await diaryViewModel.updateDiaryEntry(
                diaryId: diary.id,
                title: title.trimmingCharacters(in: .whitespacesAndNewlines),
                content: content.trimmingCharacters(in: .whitespacesAndNewlines),
                date: date,
                location: location.trimmingCharacters(in: .whitespacesAndNewlines),
                tripId: diary.tripId,
                photos: newPhotoURLs.isEmpty ? nil : newPhotoURLs
            )
            
            if success {
                dismiss()
            }
        }
    }
}

struct ImageViewerSheet: View {
    let images: [URL]
    @Binding var selectedIndex: Int
    @Binding var isPresented: Bool
    
    var body: some View {
        NavigationView {
            TabView(selection: $selectedIndex) {
                ForEach(Array(images.enumerated()), id: \.offset) { index, imageURL in
                    AsyncImage(url: imageURL) { phase in
                        switch phase {
                        case .success(let image):
                            image
                                .resizable()
                                .scaledToFit()
                                .tag(index)
                        case .failure:
                            VStack {
                                Image(systemName: "exclamationmark.triangle")
                                    .font(.largeTitle)
                                    .foregroundColor(.red)
                                Text("Failed to load image")
                                    .foregroundColor(.secondary)
                            }
                            .tag(index)
                        case .empty:
                            ProgressView()
                                .tag(index)
                        @unknown default:
                            EmptyView()
                                .tag(index)
                        }
                    }
                }
            }
            .tabViewStyle(PageTabViewStyle())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Done") {
                        isPresented = false
                    }
                }
                
                ToolbarItem(placement: .principal) {
                    Text("\(selectedIndex + 1) of \(images.count)")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
            }
        }
    }
}

struct DiaryShareSheet: View {
    let diary: Diary
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                VStack(alignment: .leading, spacing: 12) {
                    Text(diary.title)
                        .font(.title2)
                        .fontWeight(.bold)
                    
                    Text(diary.date, style: .date)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    
                    if !diary.location.isEmpty {
                        HStack {
                            Image(systemName: "location")
                            Text(diary.location)
                        }
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    }
                    
                    Divider()
                    
                    Text(diary.content)
                        .font(.body)
                }
                .padding()
                .background(Color(UIColor.secondarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12))
                
                VStack(spacing: 12) {
                    ShareLink(
                        item: shareText,
                        subject: Text("My Diary Entry: \(diary.title)")
                    ) {
                        Label("Share as Text", systemImage: "square.and.arrow.up")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    
                    Button {
                        copyToClipboard()
                    } label: {
                        Label("Copy to Clipboard", systemImage: "doc.on.clipboard")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                }
                
                Spacer()
            }
            .padding()
            .navigationTitle("Share Entry")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
    
    private var shareText: String {
        var text = "\(diary.title)\n"
        text += "\(diary.date.formatted(date: .abbreviated, time: .omitted))\n"
        if !diary.location.isEmpty {
            text += "📍 \(diary.location)\n"
        }
        text += "\n\(diary.content)"
        return text
    }
    
    private func copyToClipboard() {
        UIPasteboard.general.string = shareText
        dismiss()
    }
}
