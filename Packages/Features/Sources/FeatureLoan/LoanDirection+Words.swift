import CoreDomain

/// What each direction is called on screen: `lent` is what they owe the user, `borrowed` what the user owes them.
extension LoanDirection {
    var everybodyOwes: String {
        switch self {
        case .lent: "Te deben"
        case .borrowed: "Debes"
        }
    }

    var personOwes: String {
        switch self {
        case .lent: "Te debe"
        case .borrowed: "Le debes"
        }
    }

    var personAlsoOwes: String {
        switch self {
        case .lent: "También te debe"
        case .borrowed: "También le debes"
        }
    }

    var personOwed: String {
        switch self {
        case .lent: "Lo que te debía"
        case .borrowed: "Lo que le debías"
        }
    }

    var nothingOwed: String {
        switch self {
        case .lent: "No te debe nada"
        case .borrowed: "No le debes nada"
        }
    }

    var paidSoFar: String {
        switch self {
        case .lent: "Ya te dio"
        case .borrowed: "Ya le diste"
        }
    }

    var finishedPaying: String {
        switch self {
        case .lent: "Terminó de pagarte"
        case .borrowed: "Terminaste de pagarle"
        }
    }

    /// The title of a debt with no note.
    var loanGiven: String {
        switch self {
        case .lent: "Le prestaste"
        case .borrowed: "Te prestó"
        }
    }

    var paymentGiven: String {
        switch self {
        case .lent: "Te pagó"
        case .borrowed: "Le pagaste"
        }
    }

    /// What a tap on a Person does, as VoiceOver says it.
    var seeDebts: String {
        switch self {
        case .lent: "Ver sus deudas"
        case .borrowed: "Ver tus deudas"
        }
    }
}
