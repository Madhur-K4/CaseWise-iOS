import SwiftUI
import Testing
import UIKit
@testable import com_srmist_casewise

struct PaletteTests {
    /// SwiftUI resolves colours on a background thread while animating. A main-actor isolated
    /// provider crashed the app there, so resolve one off the main thread in both appearances.
    @Test func paletteColoursResolveOffTheMainThread() async {
        let card = await MainActor.run { UIColor(CaseWisePalette.card) }
        let whites = await withCheckedContinuation { (done: CheckedContinuation<[CGFloat], Never>) in
            DispatchQueue.global().async {
                done.resume(returning: [UIUserInterfaceStyle.light, .dark].map { style in
                    var white: CGFloat = 0
                    card.resolvedColor(with: UITraitCollection(userInterfaceStyle: style)).getWhite(&white, alpha: nil)
                    return white
                })
            }
        }
        #expect(whites[0] > 0.95)
        #expect(whites[1] < 0.3)
    }
}
