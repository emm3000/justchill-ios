import CoreUI

/// What "¿Borrar «Comida»?" says is lost: the Category of its Movements, and nothing else.
struct DeletionText: Equatable {
    let text: String

    /// `movements` is nil when they could not be counted.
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
