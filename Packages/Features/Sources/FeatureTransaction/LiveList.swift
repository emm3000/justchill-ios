struct LiveList<Element: Identifiable> {
    var reading = Reading<[Element]>.waiting {
        didSet { notYetRead.removeAll(where: isRead) }
    }
    private var notYetRead: [Element] = []

    var elements: [Element]? {
        reading.value.map { $0 + notYetRead }
    }

    mutating func add(_ element: Element) {
        guard !isRead(element) else { return }
        notYetRead.append(element)
    }

    private func isRead(_ element: Element) -> Bool {
        reading.value?.contains { $0.id == element.id } ?? false
    }
}
