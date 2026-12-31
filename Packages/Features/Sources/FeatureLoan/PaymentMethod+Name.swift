import CoreDomain
import CoreUI

extension PaymentMethod {
    var name: String {
        switch self {
        case .cash: "Efectivo"
        case .transfer: "Transferencia"
        }
    }
}

extension PadDetail {
    static func method(_ method: PaymentMethod, onTap: @escaping () -> Void) -> PadDetail {
        PadDetail(
            id: "method",
            text: method.name,
            symbolName: "banknote",
            spokenText: "Cómo: \(method.name)",
            hint: "Cambiar cómo se pagó",
            onTap: onTap
        )
    }
}
