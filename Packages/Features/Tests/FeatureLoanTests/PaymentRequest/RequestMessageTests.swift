import Testing

@testable import FeatureLoan

/// The text on the sheet of "Pedirle la plata". `docs/product/debts.md`.
struct RequestMessageTests {
    private var message = RequestMessage()

    @Test("it follows the debts, also with its field open, until it is changed")
    mutating func followsDebts() {
        message.change(to: "Son S/ 10.00", from: "Son S/ 10.00")
        #expect(message.text(from: "Son S/ 5.00") == "Son S/ 5.00")

        message.change(to: "Págame", from: "Son S/ 5.00")

        #expect(message.text(from: "Son S/ 1.00") == "Págame")
    }

    @Test("with nothing in it, it cannot be sent", arguments: [("", false), (" \n", false), ("Págame", true)])
    mutating func needsText(typed: String, canBeSent: Bool) {
        message.change(to: typed, from: "Son S/ 10.00")

        #expect(message.canBeSent(from: "Son S/ 10.00") == canBeSent)
        #expect(message.text(from: "Son S/ 10.00") == typed)
    }
}
