import CoreGraphics
import Foundation
import Vision

/// On-device OCR using the Swift Vision API.
nonisolated struct TextRecognizer: Sendable {
    func recognizeLines(in image: CGImage) async throws -> [String] {
        try await lines(from: makeRequest().perform(on: image))
    }

    func recognizeLines(inImageData data: Data) async throws -> [String] {
        try await lines(from: makeRequest().perform(on: data))
    }

    private func makeRequest() -> RecognizeTextRequest {
        var request = RecognizeTextRequest()
        request.recognitionLevel = .accurate
        request.usesLanguageCorrection = true
        request.automaticallyDetectsLanguage = true
        return request
    }

    /// Orders observations top-to-bottom, then left-to-right within a line.
    /// Vision's normalised coordinates have their origin at the bottom left.
    private func lines(from observations: [RecognizedTextObservation]) -> [String] {
        let byTop = observations.sorted { top(of: $0) > top(of: $1) }

        var rows: [[RecognizedTextObservation]] = []
        for observation in byTop {
            if let anchor = rows.last?.first,
               abs(top(of: anchor) - top(of: observation)) < min(anchor.boundingBox.height, observation.boundingBox.height) / 2 {
                rows[rows.count - 1].append(observation)
            } else {
                rows.append([observation])
            }
        }

        return rows.compactMap { row in
            let text = row
                .sorted { $0.boundingBox.origin.x < $1.boundingBox.origin.x }
                .compactMap { $0.topCandidates(1).first?.string }
                .joined(separator: " ")
            return text.isEmpty ? nil : text
        }
    }

    private func top(of observation: RecognizedTextObservation) -> CGFloat {
        observation.boundingBox.origin.y + observation.boundingBox.height
    }
}
