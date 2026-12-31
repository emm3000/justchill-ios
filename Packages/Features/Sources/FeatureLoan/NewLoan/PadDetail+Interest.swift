import CoreDomain
import CoreUI

extension PadDetail {
    static func interest(_ interest: Interest, onTap: @escaping () -> Void) -> PadDetail {
        let percentage = interest.text
        return PadDetail(
            id: "interest",
            text: percentage ?? "Interés",
            symbolName: "percent",
            spokenText: percentage.map { "Interés: \($0)" } ?? "Agregar interés",
            hint: percentage == nil ? "" : "Cambiar el interés",
            onTap: onTap
        )
    }
}
