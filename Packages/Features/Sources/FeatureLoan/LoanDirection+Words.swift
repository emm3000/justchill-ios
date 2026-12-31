import CoreDomain
import CoreUI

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

    /// How the pad of a new debt calls it.
    var padName: String {
        switch self {
        case .lent: "Presté"
        case .borrowed: "Me prestaron"
        }
    }

    /// What the pad of a new debt asks before a tap on a Person.
    var whoQuestion: String {
        switch self {
        case .lent: "¿A quién?"
        case .borrowed: "¿Quién te prestó?"
        }
    }

    /// What it asks after "Ya no está guardado."
    var whoQuestionAgain: String {
        switch self {
        case .lent: "¿A quién fue?"
        case .borrowed: "¿Quién te prestó?"
        }
    }

    /// The title of "Otra persona".
    var whoQuestionInFull: String {
        switch self {
        case .lent: "¿A quién le prestaste?"
        case .borrowed: "¿Quién te prestó?"
        }
    }

    /// The label of the Person on the page of a debt.
    var whoLabel: String {
        switch self {
        case .lent: "A quién"
        case .borrowed: "Quién te prestó"
        }
    }

    /// What follows the Amount of a debt in a sentence.
    func loanGiven(with person: Person) -> String {
        switch self {
        case .lent: "que le prestaste a \(person.name)"
        case .borrowed: "que te prestó \(person.name)"
        }
    }

    /// What follows the Amount of a Payment in a sentence.
    func paymentGiven(with person: Person) -> String {
        switch self {
        case .lent: "que te pagó \(person.name)"
        case .borrowed: "que le pagaste a \(person.name)"
        }
    }

    /// The title of the pad of a Payment.
    func paymentTitle(with person: Person) -> String {
        switch self {
        case .lent: "\(person.name) te pagó"
        case .borrowed: "Le pagaste a \(person.name)"
        }
    }

    /// The title of the page of a Payment, where a whole name would be cut.
    func shortPaymentTitle(with person: Person) -> String {
        switch self {
        case .lent: "\(person.firstName) te pagó"
        case .borrowed: "Le pagaste a \(person.firstName)"
        }
    }

    /// "Ana ya te dio S/ 55.00".
    func alreadyPaid(_ amount: Amount, by person: Person) -> String {
        switch self {
        case .lent: "\(person.firstName) ya te dio \(MoneyText(amount).text)"
        case .borrowed: "Ya le diste \(MoneyText(amount).text) a \(person.firstName)"
        }
    }

    var howMuchWasPaid: String {
        switch self {
        case .lent: "¿Cuánto te pagó?"
        case .borrowed: "¿Cuánto le pagaste?"
        }
    }

    var nothingLeft: String {
        switch self {
        case .lent: "Ya no te debe nada"
        case .borrowed: "Ya no le debes nada"
        }
    }

    /// What a Payment of all that is left does.
    var settles: String {
        switch self {
        case .lent: "Con esto queda al día"
        case .borrowed: "Con esto quedas al día"
        }
    }

    /// What goes before the Amount that a Payment would leave.
    var wouldBeLeft: String {
        switch self {
        case .lent: "Le faltarían"
        case .borrowed: "Te faltarían"
        }
    }

    /// The action of the page of a Person that opens the pad of a Payment.
    var addPayment: String {
        switch self {
        case .lent: "Me pagó"
        case .borrowed: "Ya le pagué"
        }
    }
}
