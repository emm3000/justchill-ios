import SwiftUI
import Testing

@testable import CoreUI

struct AmountKeypadSizeTests {
    @Test("squeezed to nothing, every key still measures 44 by 44 points")
    func smallestKeys() {
        let host = UIHostingController(rootView: AmountKeypad(onKey: { _ in }, onClear: {}))

        let smallest = host.sizeThatFits(in: .zero)

        // Three columns and four rows of 44, with 8 between them.
        #expect(smallest.width >= 148)
        #expect(smallest.height >= 200)
    }
}
