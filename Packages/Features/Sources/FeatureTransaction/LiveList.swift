/// The live Accounts or Categories, oldest first. One that was just created here is among them from that moment: the read
/// that brings it can come later, after one that does not have it yet.
struct LiveList<Element: Identifiable> {
    var reading = Reading<[Element]>.waiting {
        didSet { created.removeAll(where: isRead) }
    }
    /// Those that no read has brought.
    private var created: [Element] = []

    /// Nil until they are read.
    var elements: [Element]? {
        reading.value.map { $0 + created }
    }

    mutating func add(_ element: Element) {
        guard !isRead(element) else { return }
        created.append(element)
    }

    private func isRead(_ element: Element) -> Bool {
        reading.value?.contains { $0.id == element.id } ?? false
    }
}
