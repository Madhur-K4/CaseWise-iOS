//
//  ProfileView.swift
//  com.srmist.casewise
//
//  Created by user@21 on 25/10/26.
//

import Foundation
import PhotosUI
import SwiftUI

struct ProfileView: View {
    @EnvironmentObject private var progress: ProgressStore
    @Environment(VaultStore.self) private var vault
    @AppStorage(AppSession.profileNameKey) private var profileName = ""
    @AppStorage(AppSession.profileEmailKey) private var profileEmail = ""
    @AppStorage(AppSession.signedOutKey) private var isSignedOut = false
    @State private var cases: [LegalCase] = []
    @State private var loadError: String?
    @State private var route: ProfileRoute?
    @State private var showSignOut = false
    @State private var showAbout = false

    private var readCases: [LegalCase] { cases.filter { progress.isCompleted($0.id) } }
    private var savedCases: [LegalCase] { cases.filter { progress.isBookmarked($0.id) } }

    var body: some View {
        List {
            Section {
                ProfileHeader(name: profileName, email: profileEmail) { route = .profileInformation }
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
            }

            Section {
                HStack(spacing: 0) {
                    metric("Cases read", value: "\(readCases.count)") { route = .readCases }
                    Divider().frame(height: 36)
                    metric("Saved", value: "\(savedCases.count)") { route = .savedCases }
                    Divider().frame(height: 36)
                    metric("Quiz avg.", value: progress.averageQuizScore.map { "\($0)%" } ?? "—") { route = .performance }
                }
                .padding(.vertical, 4)
            }

            if let loadError {
                Section { Text(loadError).font(.footnote).foregroundStyle(.secondary) }
            }

            Section("Learning") {
                row("Quiz History", icon: "chart.bar.fill", tint: CaseWisePalette.tileSlate, value: "\(progress.quizAttempts.count)") { route = .performance }
                row("Study Time", icon: "clock.fill", tint: CaseWisePalette.tileOchre, value: nil) { route = .studyTime }
                row("Syllabus", icon: "list.bullet.rectangle.fill", tint: CaseWisePalette.tileSage, value: nil) { route = .syllabus }
            }

            Section {
                row("Vault", icon: "archivebox.fill", tint: CaseWisePalette.tileTerracotta, value: vault.items.isEmpty ? nil : "\(vault.items.count)") { route = .vault }
            } header: {
                Text("Documents")
            } footer: {
                Text("Scans and uploads, stored only on this device.")
            }

            Section {
                row("About CaseWise", icon: "info.circle.fill", tint: CaseWisePalette.primaryFill, value: nil) { showAbout = true }
            }

            Section {
                Button(role: .destructive) { showSignOut = true } label: {
                    Text("Sign Out").frame(maxWidth: .infinity)
                }
            } footer: {
                Text("CaseWise v1.0.2")
                    .frame(maxWidth: .infinity)
                    .padding(.top, 8)
            }
        }
        .listStyle(.insetGrouped)
        .listSectionSpacing(.compact)
        .scrollContentBackground(.hidden)
        .background(CaseWisePalette.background)
        .navigationTitle("Profile")
        .toolbarTitleDisplayMode(.inlineLarge)
        .task {
            do { cases = try CaseRepository.loadCases(); loadError = nil }
            catch { loadError = error.localizedDescription }
        }
        .navigationDestination(item: $route) { route in
            switch route {
            case .profileInformation: ProfileInformationView()
            case .readCases:
                CaseCollectionView(title: "Cases Read", cases: readCases,
                                   emptyTitle: "No Cases Read Yet",
                                   emptyMessage: "Cases you mark as complete appear here.",
                                   emptySymbol: "checkmark.circle")
            case .savedCases:
                CaseCollectionView(title: "Saved Cases", cases: savedCases,
                                   emptyTitle: "No Saved Cases",
                                   emptyMessage: "Cases you bookmark appear here.",
                                   emptySymbol: "bookmark")
            case .performance: PerformanceView()
            case .studyTime: StudyTimeDetailView()
            case .syllabus: SyllabusSettingsView()
            case .vault: VaultView()
            }
        }
        .alert("About CaseWise", isPresented: $showAbout) {
            Button("OK", role: .cancel) { }
        } message: {
            Text("CaseWise stores bundled learning content and your progress locally on this device.")
        }
        .confirmationDialog("Sign out of CaseWise?", isPresented: $showSignOut, titleVisibility: .visible) {
            Button("Sign Out", role: .destructive) { isSignedOut = true }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("Your progress, bookmarks and syllabus stay on this device and return when you continue.")
        }
    }

    private func row(_ title: String, icon: String, tint: Color, value: String?, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                SettingsIcon(systemName: icon, tint: tint)
                Text(title).foregroundStyle(.primary)
                Spacer()
                if let value {
                    Text(value).foregroundStyle(.secondary).monospacedDigit()
                }
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    private func metric(_ title: String, value: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 2) {
                Text(value).font(.title3.bold().monospacedDigit()).foregroundStyle(CaseWisePalette.accent)
                Text(title).font(.caption).foregroundStyle(Color.secondary)
            }
            .frame(maxWidth: .infinity)
            .contentShape(.rect)
        }
        .buttonStyle(.borderless)
        .accessibilityLabel("\(title): \(value)")
        .accessibilityRemoveTraits(.isSelected)
    }
}

/// Apple Account-style header: a large photo you can change, with the name and email below.
private struct ProfileHeader: View {
    let name: String
    let email: String
    let onEditDetails: () -> Void

    var body: some View {
        VStack(spacing: 12) {
            ProfilePhotoEditor(name: name, size: 104)

            Button(action: onEditDetails) {
                VStack(spacing: 4) {
                    Text(name.isEmpty ? "Add Your Name" : name)
                        .font(.title2.bold())
                        .foregroundStyle(name.isEmpty ? CaseWisePalette.accent : .primary)
                    Text(email.isEmpty ? "Profile, name and email" : email)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(name.isEmpty ? "Add Your Name" : "Edit profile, \(name)")
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
    }
}

/// The profile photo with a camera badge. Tapping it offers library, camera and remove.
struct ProfilePhotoEditor: View {
    let name: String
    var size: CGFloat = 104
    @AppStorage(AppSession.profilePhotoKey) private var photoData: Data?
    @State private var showOptions = false
    @State private var showLibrary = false
    @State private var showCamera = false
    @State private var pickerItem: PhotosPickerItem?

    var body: some View {
        Button { showOptions = true } label: {
            ProfileAvatar(name: name, size: size)
                .overlay(alignment: .bottomTrailing) {
                    Image(systemName: "camera.fill")
                        .font(.system(size: size * 0.13, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: size * 0.3, height: size * 0.3)
                        .background(CaseWisePalette.accent, in: .circle)
                        .overlay(Circle().stroke(CaseWisePalette.background, lineWidth: 3))
                }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(photoData == nil ? "Add profile photo" : "Change profile photo")
        .confirmationDialog("Profile Photo", isPresented: $showOptions, titleVisibility: .visible) {
            Button("Choose from Library") { showLibrary = true }
            if UIImagePickerController.isSourceTypeAvailable(.camera) {
                Button("Take Photo") { showCamera = true }
            }
            if photoData != nil {
                Button("Remove Photo", role: .destructive) { photoData = nil }
            }
        }
        .photosPicker(isPresented: $showLibrary, selection: $pickerItem, matching: .images)
        .onChange(of: pickerItem) { _, item in
            guard let item else { return }
            pickerItem = nil
            Task {
                if let data = try? await item.loadTransferable(type: Data.self), let image = UIImage(data: data) {
                    photoData = ProfilePhoto.encode(image)
                }
            }
        }
        .fullScreenCover(isPresented: $showCamera) {
            CameraPhotoPicker { image in
                showCamera = false
                if let image { photoData = ProfilePhoto.encode(image) }
            }
            .ignoresSafeArea()
        }
    }
}

enum ProfilePhoto {
    /// A square, downscaled JPEG small enough to keep in user defaults.
    static func encode(_ image: UIImage, side: CGFloat = 400) -> Data? {
        let shortest = min(image.size.width, image.size.height)
        guard shortest > 0 else { return nil }
        let scale = side / shortest
        let drawSize = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let rendered = UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: format).image { _ in
            image.draw(in: CGRect(x: (side - drawSize.width) / 2, y: (side - drawSize.height) / 2,
                                  width: drawSize.width, height: drawSize.height))
        }
        return rendered.jpegData(compressionQuality: 0.8)
    }
}

/// The system camera, for taking a profile photo.
private struct CameraPhotoPicker: UIViewControllerRepresentable {
    let onFinish: (UIImage?) -> Void

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.cameraDevice = .front
        picker.allowsEditing = true
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ controller: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(onFinish: onFinish) }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let onFinish: (UIImage?) -> Void
        init(onFinish: @escaping (UIImage?) -> Void) { self.onFinish = onFinish }

        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            onFinish((info[.editedImage] ?? info[.originalImage]) as? UIImage)
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) { onFinish(nil) }
    }
}

enum ProfileRoute: Hashable, Identifiable {
    case profileInformation, readCases, savedCases, performance, studyTime, syllabus, vault
    var id: Self { self }
}

/// A Settings-style coloured icon tile.
struct SettingsIcon: View {
    let systemName: String
    let tint: Color

    var body: some View {
        Image(systemName: systemName)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.white)
            .scaledFrame(width: 30, height: 30)
            .background(tint.gradient, in: .rect(cornerRadius: 8, style: .continuous))
    }
}

/// A plain list of cases (read or saved) that opens each case study.
struct CaseCollectionView: View {
    let title: String
    let cases: [LegalCase]
    let emptyTitle: String
    let emptyMessage: String
    let emptySymbol: String

    var body: some View {
        Group {
            if cases.isEmpty {
                ContentUnavailableView(emptyTitle, systemImage: emptySymbol, description: Text(emptyMessage))
            } else {
                List(cases) { item in
                    NavigationLink { CaseDetailView(legalCase: item) } label: {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(item.title).font(.headline).lineLimit(2)
                            Text("\(item.courtBadgeText) · \(String(item.year))")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                        .padding(.vertical, 4)
                    }
                }
                .listStyle(.insetGrouped)
                .scrollContentBackground(.hidden)
            }
        }
        .background(CaseWisePalette.background)
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack {
        ProfileView()
    }
    .environmentObject(ProgressStore())
    .environment(SyllabusStore())
    .environment(VaultStore())
}
