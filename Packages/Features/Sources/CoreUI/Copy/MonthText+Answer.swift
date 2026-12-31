extension MonthText {
    public func spendLabel(isCurrent: Bool) -> String {
        isCurrent ? "Gastaste" : "Gastaste en \(inSentence)"
    }

    public func nothingNoted(isCurrent: Bool) -> String {
        isCurrent ? "Aún no hay nada en \(inSentence)" : "No anotaste nada en \(inSentence)"
    }
}
