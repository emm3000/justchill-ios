/// What one row of Ajustes knows of the ledger. Each row is read alone.
enum RowReading<Value: Equatable>: Equatable {
    case waiting
    case read(Value)
    case failed
}
