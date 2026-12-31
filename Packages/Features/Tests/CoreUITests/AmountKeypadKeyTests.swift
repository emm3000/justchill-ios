import Testing

@testable import CoreUI

struct AmountKeypadKeyTests {
    @Test("VoiceOver calls each of the twelve keys what the document says")
    func voiceOverLabels() {
        let labels = AmountKeypadKey.rows.joined().map(\.accessibilityLabel)

        #expect(labels == ["1", "2", "3", "4", "5", "6", "7", "8", "9", "Punto decimal", "0", "Borrar"])
    }
}
