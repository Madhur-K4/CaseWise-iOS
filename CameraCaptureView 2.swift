import SwiftUI
import PhotosUI

struct CameraCaptureView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var photoItem: PhotosPickerItem?
    @State private var isReading = false
    @State private var errorMessage: String?

    let onCapture: (String, String) -> Void

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            ScrollView(showsIndicators: false) {
              VStack(spacing: 0) {
                HStack {
                    Button { dismiss() } label: {
                        Image(systemName: "chevron.left").font(.title3.weight(.medium))
                            .foregroundStyle(.white).frame(width: 38, height: 38)
                            .background(Color.white.opacity(0.15), in: Circle())
                    }
                    Spacer()
                    Text("Document Photo").font(.headline.weight(.bold)).foregroundStyle(.white)
                    Spacer()
                    Image(systemName: "chevron.left").opacity(0).frame(width: 38, height: 38)
                }.padding(.horizontal, 20).padding(.top, 12)

                Spacer()
                RoundedRectangle(cornerRadius: 20)
                    .stroke(Color.white.opacity(0.7), style: StrokeStyle(lineWidth: 2, dash: [8]))
                    .overlay {
                        VStack(spacing: 12) {
                            Image(systemName: "doc.viewfinder").font(.system(size: 42, weight: .light)).foregroundStyle(.white.opacity(0.8))
                            Text("Choose a document photo for on-device text recognition.")
                                .font(.subheadline).foregroundStyle(.white.opacity(0.8)).multilineTextAlignment(.center)
                                .padding(.horizontal, 26)
                        }
                    }
                    .frame(height: 360).padding(.horizontal, 24)
                Spacer()

                if isReading { ProgressView("Reading image…").tint(.white).foregroundStyle(.white).padding(.bottom, 12) }
                if let errorMessage {
                    Text(errorMessage).font(.caption).foregroundStyle(.white.opacity(0.8)).multilineTextAlignment(.center).padding(.horizontal, 24).padding(.bottom, 12)
                }

                PhotosPicker(selection: $photoItem, matching: .images) {
                    Label("Choose Photo", systemImage: "photo")
                        .font(.callout.weight(.semibold)).foregroundStyle(CaseWisePalette.ink)
                        .frame(maxWidth: .infinity).frame(height: 52).background(CaseWisePalette.card, in: Capsule())
                }.padding(.horizontal, 24).padding(.bottom, 18)
              }
              .frame(maxWidth: .infinity)
              .padding(.vertical, 12)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .toolbar(.hidden, for: .navigationBar)
        .onChange(of: photoItem) { _, item in
            guard let item else { return }
            Task { await readPhoto(item) }
        }
    }

    @MainActor private func readPhoto(_ item: PhotosPickerItem) async {
        isReading = true
        errorMessage = nil
        defer { isReading = false }
        do {
            guard let data = try await item.loadTransferable(type: Data.self) else {
                errorMessage = "The selected photo could not be loaded."
                return
            }
            let text = try ImageTextReader.recognize(data: data)
            guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                errorMessage = "No text was recognized. Choose a clearer image or a text-based PDF."
                return
            }
            onCapture("Document Photo", text)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}

#Preview {
    NavigationStack { CameraCaptureView { _, _ in } }
}
