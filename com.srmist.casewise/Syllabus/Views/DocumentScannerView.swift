import SwiftUI
import VisionKit

/// Wraps VisionKit's document camera, which captures and perspective-corrects multiple pages.
///
/// VisionKit offers no SwiftUI-native scanner, so this small representable is the only UIKit
/// bridge in the onboarding flow.
struct DocumentScannerView: UIViewControllerRepresentable {
    enum Outcome {
        /// JPEG data for each scanned page, in order.
        case scanned([Data])
        case cancelled
        case failed(any Error)
    }

    static var isSupported: Bool { VNDocumentCameraViewController.isSupported }

    let onCompletion: (Outcome) -> Void

    func makeUIViewController(context: Context) -> VNDocumentCameraViewController {
        let controller = VNDocumentCameraViewController()
        controller.delegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ controller: VNDocumentCameraViewController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(onCompletion: onCompletion) }

    final class Coordinator: NSObject, VNDocumentCameraViewControllerDelegate {
        private let onCompletion: (Outcome) -> Void

        init(onCompletion: @escaping (Outcome) -> Void) {
            self.onCompletion = onCompletion
        }

        func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFinishWith scan: VNDocumentCameraScan) {
            let pages = (0..<scan.pageCount).compactMap { index in
                scan.imageOfPage(at: index).jpegData(compressionQuality: 0.8)
            }
            onCompletion(pages.isEmpty ? .failed(SyllabusImportError.scanFailed) : .scanned(pages))
        }

        func documentCameraViewControllerDidCancel(_ controller: VNDocumentCameraViewController) {
            onCompletion(.cancelled)
        }

        func documentCameraViewController(_ controller: VNDocumentCameraViewController, didFailWithError error: any Error) {
            onCompletion(.failed(error))
        }
    }
}
