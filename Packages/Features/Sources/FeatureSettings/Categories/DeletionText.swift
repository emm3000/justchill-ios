import CoreUI

struct DeletionText: Equatable {
    let text: String

    init(movements: Int?) {
        let loss =
            switch movements {
            case nil:
                "No pudimos contar sus movimientos. Los que tenga se quedan sin categoría y sus montos no cambian."
            case 0: "Ningún movimiento la usa."
            case 1: "1 movimiento se queda sin categoría. Su monto no cambia."
            case let count?:
                "\(MovementCountText(count).text) se quedan sin categoría. Sus montos no cambian."
            }
        text = "\(loss) No se puede deshacer."
    }
}
