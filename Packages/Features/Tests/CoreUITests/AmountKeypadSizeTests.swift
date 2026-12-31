import SwiftUI
import Testing

@testable import CoreUI

struct AmountKeypadSizeTests {
    @Test("squeezed to nothing, each key still measures 44 by 44 points")
    func smallestKeys() {
        let keypad = AmountKeypad(onKey: { _ in }, onClear: {})

        for key in AmountKeypadKey.rows.joined() {
            let smallest = UIHostingController(rootView: keypad.button(for: key)).sizeThatFits(in: .zero)

            #expect(smallest.width >= 44, "\(key)")
            #expect(smallest.height >= 44, "\(key)")
        }
    }
}
