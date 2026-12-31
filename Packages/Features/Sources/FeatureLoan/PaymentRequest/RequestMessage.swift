struct RequestMessage: Equatable {
    private var typed: String?

    func text(from written: String) -> String {
        typed ?? written
    }

    func canBeSent(from written: String) -> Bool {
        !text(from: written).allSatisfy(\.isWhitespace)
    }

    mutating func change(to text: String, from written: String) {
        // The field says its own text again when it opens, and that is no change.
        guard text != self.text(from: written) else { return }
        typed = text
    }
}
