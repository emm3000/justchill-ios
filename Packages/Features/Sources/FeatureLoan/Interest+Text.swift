import CoreDomain

extension Interest {
    /// "7.5%". Nil when there is none.
    var text: String? {
        self == .none ? nil : "\(percentage)%"
    }

    var textOrNone: String {
        text ?? "Sin interés"
    }
}
