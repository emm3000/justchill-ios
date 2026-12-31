/// One of the things a screen reads.
enum Reading<Value> {
    case waiting
    case read(Value)
    case failed

    var value: Value? {
        if case .read(let value) = self { value } else { nil }
    }

    var isWaiting: Bool {
        if case .waiting = self { true } else { false }
    }

    var hasFailed: Bool {
        if case .failed = self { true } else { false }
    }
}
