import CoreDomain
import CoreUI

/// What the question says is only on this phone. `docs/product/copies.md`, "What is only on this phone".
struct LossText: Equatable {
    let sentence: String
    /// "También solo está aquí:", when something was counted before the lines.
    let linesTitle: String?
    /// The limit, the Accounts and the Categories.
    let lines: [String]

    /// `isPhoneSaved` when all of it is in a file that was just saved.
    init(_ onlyOnPhone: OnlyOnPhone, isPhoneSaved: Bool) {
        let counted = Self.counted(onlyOnPhone)
        lines = Self.lines(onlyOnPhone)
        linesTitle = counted == nil || lines.isEmpty ? nil : "También solo está aquí:"
        guard !onlyOnPhone.isEmpty else {
            sentence = "Nada de lo que tienes aquí falta en esa copia. Lo que cambiaste después vuelve a como estaba."
            return
        }
        let total = onlyOnPhone.movements + onlyOnPhone.loans + onlyOnPhone.payments
        let start = "\(counted ?? "Esto") solo \(total > 1 ? "están" : "está") aquí."
        sentence = "\(start) \(Self.ending(isPlural: total > 1, isPhoneSaved: isPhoneSaved))"
    }

    /// "2 movimientos, 1 deuda y 1 pago de otra deuda". Nil with nothing to count.
    private static func counted(_ onlyOnPhone: OnlyOnPhone) -> String? {
        let payments =
            onlyOnPhone.loans > 0
            ? CountText(onlyOnPhone.payments, one: "pago de otra deuda", other: "pagos de otras deudas")
            : CountText(onlyOnPhone.payments, one: "pago", other: "pagos")
        let counts = [
            (onlyOnPhone.movements, CountText.movements(onlyOnPhone.movements)),
            (onlyOnPhone.loans, CountText.loans(onlyOnPhone.loans)),
            (onlyOnPhone.payments, payments),
        ]
        return NamesText(counts.filter { $0.0 > 0 }.map(\.1.text))?.text
    }

    private static func ending(isPlural: Bool, isPhoneSaved: Bool) -> String {
        switch (isPlural, isPhoneSaved) {
        case (false, false): "Se borra y no se puede recuperar."
        case (true, false): "Se borran y no se pueden recuperar."
        case (false, true): "Se borra de este teléfono y queda en el archivo que guardaste."
        case (true, true): "Se borran de este teléfono y quedan en el archivo que guardaste."
        }
    }

    private static func lines(_ onlyOnPhone: OnlyOnPhone) -> [String] {
        [
            onlyOnPhone.limits.map { "Límite del mes: \(limitText($0))" },
            namesLine(onlyOnPhone.accounts.map(\.name), one: "Cuenta", other: "Cuentas"),
            namesLine(onlyOnPhone.categories.map(\.name), one: "Categoría", other: "Categorías"),
        ].compactMap(\.self)
    }

    private static func limitText(_ limits: OnlyOnPhone.LostLimits) -> String {
        switch limits {
        case .inForce(let amount): SolesText(limit: amount).text
        case .inForceAndEarlier(let amount): "\(SolesText(limit: amount).text), y los de antes"
        case .earlier: "el que pusiste antes"
        }
    }

    private static func namesLine(_ names: [String], one: String, other: String) -> String? {
        NamesText(names).map { "\(names.count == 1 ? one : other): \($0.text)" }
    }
}
