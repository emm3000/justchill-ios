enum RowReading<Value: Equatable>: Equatable {
    case waiting
    case read(Value)
    case failed
}
