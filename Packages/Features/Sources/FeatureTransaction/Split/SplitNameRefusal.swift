enum SplitNameRefusal {
    case personIsUser
    case alreadyIn

    var text: String {
        switch self {
        case .personIsUser: "Tú ya estás en el reparto"
        case .alreadyIn: "Esa persona ya está en el reparto"
        }
    }
}
