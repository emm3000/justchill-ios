import CoreDomain
import CoreUI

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

    var seeDebts: String {
        switch self {
        case .lent: "Ver sus deudas"
        case .borrowed: "Ver tus deudas"
        }
    }

    var padName: String {
        switch self {
        case .lent: "Presté"
        case .borrowed: "Me prestaron"
        }
    }

    var whoQuestion: String {
        switch self {
        case .lent: "¿A quién?"
        case .borrowed: "¿Quién te prestó?"
        }
    }

    var whoQuestionAgain: String {
        switch self {
        case .lent: "¿A quién fue?"
        case .borrowed: "¿Quién te prestó?"
        }
    }

    var whoQuestionInFull: String {
        switch self {
        case .lent: "¿A quién le prestaste?"
        case .borrowed: "¿Quién te prestó?"
        }
    }

    var whoLabel: String {
        switch self {
        case .lent: "A quién"
        case .borrowed: "Quién te prestó"
        }
    }

    func loanGiven(with person: Person) -> String {
        switch self {
        case .lent: "que le prestaste a \(person.name)"
        case .borrowed: "que te prestó \(person.name)"
        }
    }

    func paymentGiven(with person: Person) -> String {
        switch self {
        case .lent: "que te pagó \(person.name)"
        case .borrowed: "que le pagaste a \(person.name)"
        }
    }

    func paymentTitle(with person: Person) -> String {
        switch self {
        case .lent: "\(person.name) te pagó"
        case .borrowed: "Le pagaste a \(person.name)"
        }
    }

    func shortPaymentTitle(with person: Person) -> String {
        switch self {
        case .lent: "\(person.firstName) te pagó"
        case .borrowed: "Le pagaste a \(person.firstName)"
        }
    }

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

    var settles: String {
        switch self {
        case .lent: "Con esto queda al día"
        case .borrowed: "Con esto quedas al día"
        }
    }

    var wouldBeLeft: String {
        switch self {
        case .lent: "Le faltarían"
        case .borrowed: "Te faltarían"
        }
    }

    var addPayment: String {
        switch self {
        case .lent: "Me pagó"
        case .borrowed: "Ya le pagué"
        }
    }
}
