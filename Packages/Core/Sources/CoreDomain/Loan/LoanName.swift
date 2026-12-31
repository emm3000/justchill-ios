public enum LoanName: Hashable, Sendable {
    case note(String)
    case noteAndDay(String, Day)
    case day(Day)
}

extension Loan {
    private static let longestName = 40

    public var noteOnOneLine: String? {
        let line = note.withSingleSpaces
        return line.isEmpty ? nil : line
    }

    public var name: LoanName {
        guard let line = noteOnOneLine else { return .day(Day(lentAt)) }
        guard line.count > Self.longestName else { return .note(line) }
        return .note(String(line.prefix(Self.longestName)).withoutOuterSpaces + "…")
    }

    public func name(among told: [Loan]) -> LoanName {
        guard case .note(let note) = name else { return name }
        let isRepeated = told.contains { $0.id != id && $0.name == name }
        return isRepeated ? .noteAndDay(note, Day(lentAt)) : name
    }
}
