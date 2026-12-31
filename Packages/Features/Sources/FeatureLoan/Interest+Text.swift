import CoreDomain

extension Interest {
    var text: String? {
        self == .none ? nil : "\(percentage)%"
    }

    var textOrNone: String {
        text ?? "Sin interés"
    }
}
