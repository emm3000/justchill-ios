import CoreUI
import Testing

struct MovementCountTextTests {
    @Test(
        "a count of Movements names none, one and more, with a comma between thousands",
        arguments: [
            (0, "Sin movimientos"),
            (1, "1 movimiento"),
            (214, "214 movimientos"),
            (999, "999 movimientos"),
            (1_000, "1,000 movimientos"),
            (1_399, "1,399 movimientos"),
            (1_020_003, "1,020,003 movimientos"),
        ])
    func writesCount(count: Int, expected: String) {
        #expect(MovementCountText(count).text == expected)
    }
}
