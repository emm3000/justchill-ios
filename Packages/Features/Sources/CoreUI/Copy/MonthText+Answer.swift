extension MonthText {
    /// Over what was spent: "Gastaste", or "Gastaste en noviembre" for a Month that is not the current one.
    public func spendLabel(isCurrent: Bool) -> String {
        isCurrent ? "Gastaste" : "Gastaste en \(inSentence)"
    }

    /// "Aún no hay nada en diciembre", or "No anotaste nada en noviembre" for a Month that is not the current one.
    public func nothingNoted(isCurrent: Bool) -> String {
        isCurrent ? "Aún no hay nada en \(inSentence)" : "No anotaste nada en \(inSentence)"
    }
}
