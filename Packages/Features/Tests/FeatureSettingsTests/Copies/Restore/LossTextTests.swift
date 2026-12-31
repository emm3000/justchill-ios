import CoreDomain
import CoreTesting
import Testing

@testable import FeatureSettings

/// The sentence and the lines of "What is only on this phone" in `docs/product/copies.md`, and its worked examples.
struct LossTextTests {
    private static let nothing =
        "Nada de lo que tienes aquí falta en esa copia. Lo que cambiaste después vuelve a como estaba."
    private static let onlyThis = "Esto solo está aquí. Se borra y no se puede recuperar."

    private var copy: EditableLedger
    private var phone: EditableLedger

    init() throws {
        copy = try EditableLedger.example()
        phone = copy
    }

    @Test("the phone in use of the worked example")
    mutating func phoneInUse() throws {
        phone = try CopiesFixture.phoneInUse()

        let text = loss()

        #expect(
            text.sentence
                == "2 movimientos, 1 deuda y 1 pago de otra deuda solo están aquí. "
                + "Se borran y no se pueden recuperar.")
        #expect(text.linesTitle == "También solo está aquí:")
        #expect(
            text.lines == ["Límite del mes: S/\u{00A0}1,800", "Cuenta: Interbank", "Categorías: Gato e Hijos"])
    }

    @Test("nothing is only here, also when it was saved", arguments: [false, true])
    func nothing(isPhoneSaved: Bool) {
        #expect(loss(isPhoneSaved: isPhoneSaved) == loss())
        #expect(loss().sentence == Self.nothing)
        #expect(loss().lines.isEmpty)
        #expect(loss().linesTitle == nil)
    }

    @Test(
        "the counts make one sentence, in the singular only when they add up to one",
        arguments: [
            (1, 0, 0, "1 movimiento solo está aquí. Se borra y no se puede recuperar."),
            (1_300, 1, 0, "1,300 movimientos y 1 deuda solo están aquí. Se borran y no se pueden recuperar."),
            (0, 1, 0, "1 deuda solo está aquí. Se borra y no se puede recuperar."),
            (0, 0, 1, "1 pago solo está aquí. Se borra y no se puede recuperar."),
            (0, 0, 2, "2 pagos solo están aquí. Se borran y no se pueden recuperar."),
            (0, 1, 2, "1 deuda y 2 pagos de otras deudas solo están aquí. Se borran y no se pueden recuperar."),
        ])
    mutating func counts(movements: Int, loans: Int, payments: Int, sentence: String) throws {
        try addToPhone(movements: movements, loans: loans, payments: payments)

        #expect(loss().sentence == sentence)
        #expect(loss().linesTitle == nil)
    }

    @Test("the Payments of a lost Loan are not told apart")
    mutating func lostLoanWithPayments() throws {
        try addToPhone(movements: 0, loans: 1, payments: 0)
        phone.payments += try ["a", "b", "c"].map { try CopiesFixture.payment($0, of: "loan-0") }

        #expect(loss().sentence == "1 deuda solo está aquí. Se borra y no se puede recuperar.")
    }

    @Test(
        "a phone that was saved keeps in the file what is deleted",
        arguments: [
            (1, "1 movimiento solo está aquí. Se borra de este teléfono y queda en el archivo que guardaste."),
            (2, "2 movimientos solo están aquí. Se borran de este teléfono y quedan en el archivo que guardaste."),
        ])
    mutating func saved(movements: Int, sentence: String) throws {
        try addToPhone(movements: movements, loans: 0, payments: 0)

        #expect(loss(isPhoneSaved: true).sentence == sentence)
    }

    @Test("with no counts, a limit alone is said on its line")
    mutating func limitInForce() throws {
        copy.monthlyLimits = []
        phone.monthlyLimits = [try CopiesFixture.limit(2026, 12, 150_050)]

        #expect(loss().sentence == Self.onlyThis)
        #expect(loss().lines == ["Límite del mes: S/\u{00A0}1,500"])
        #expect(loss().linesTitle == nil)
        #expect(
            loss(isPhoneSaved: true).sentence
                == "Esto solo está aquí. Se borra de este teléfono y queda en el archivo que guardaste.")
    }

    @Test("the limits before the one in force are said with it")
    mutating func earlierLimitsToo() throws {
        copy.monthlyLimits = []
        phone.monthlyLimits = [
            try CopiesFixture.limit(2026, 9, 90_000), try CopiesFixture.limit(2026, 12, 150_000),
        ]

        #expect(loss().lines == ["Límite del mes: S/\u{00A0}1,500, y los de antes"])
    }

    @Test("limits set before and then removed")
    mutating func removedLimit() throws {
        copy.monthlyLimits = []
        phone.monthlyLimits = [
            try CopiesFixture.limit(2026, 9, 90_000), try CopiesFixture.limit(2026, 11, 90_000),
            try CopiesFixture.limit(2026, 12, nil),
        ]

        #expect(loss().sentence == Self.onlyThis)
        #expect(loss().lines == ["Límite del mes: el que pusiste antes"])
    }

    @Test(
        "the names of the Accounts and the Categories made by hand",
        arguments: [
            (["BCP"], "Cuenta: BCP", "Categoría: BCP"),
            (["BCP", "Yape"], "Cuentas: BCP y Yape", "Categorías: BCP y Yape"),
            (["BCP", "Yape", "Plin", "Interbank"], "Cuentas: BCP, Yape y 2 más", "Categorías: BCP, Yape y 2 más"),
        ])
    mutating func names(names: [String], accountLine: String, categoryLine: String) {
        phone.accounts += names.map { Account(id: AccountID("new \($0)"), name: $0, type: .bank) }
        phone.categories += names.map {
            LedgerCategory(id: CategoryID("new \($0)"), name: $0, iconID: "gift", colorID: "teal", type: .spend)
        }

        #expect(loss().sentence == Self.onlyThis)
        #expect(loss().lines == [accountLine, categoryLine])
    }

    private func loss(isPhoneSaved: Bool = false) -> LossText {
        LossText(OnlyOnPhone(on: phone.ledger, landing: copy.ledger), isPhoneSaved: isPhoneSaved)
    }

    private mutating func addToPhone(movements: Int, loans: Int, payments: Int) throws {
        phone.movements += try (0..<movements).map { try CopiesFixture.movement("new-\($0)") }
        phone.loans += try (0..<loans).map { try CopiesFixture.loan("loan-\($0)", of: "Carla") }
        phone.payments += try (0..<payments).map { try CopiesFixture.payment("new-\($0)", of: "loan-rosa") }
    }
}
