enum SplitOffer {
    case ready
    case afterSaving

    var text: String {
        switch self {
        case .ready: "Repártelo y sabrás quién te debe."
        case .afterSaving: "Guarda los cambios y podrás repartirlo."
        }
    }
}
