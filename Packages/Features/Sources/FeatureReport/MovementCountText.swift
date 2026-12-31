/// "17 movimientos" or "1 movimiento".
struct MovementCountText {
    let text: String

    init(_ count: Int) {
        text = count == 1 ? "1 movimiento" : "\(count) movimientos"
    }
}
