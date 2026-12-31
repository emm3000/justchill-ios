import CoreDomain
import Testing

struct AmountTests {
    @Test("holds a quantity of soles in cents")
    func holdsCents() throws {
        let lunch = try Amount(cents: 1_250)

        #expect(lunch.cents == 1_250)
    }

    @Test("refuses a negative quantity, because the movement type carries the sign")
    func refusesNegative() {
        #expect(throws: DomainError.negativeAmount(cents: -1)) {
            try Amount(cents: -1)
        }
    }

    @Test("accepts zero as a magnitude")
    func acceptsZero() throws {
        let nothing = try Amount(cents: 0)

        #expect(nothing == Amount.zero)
    }

    @Test("adds two magnitudes without leaving cents")
    func addsInCents() throws {
        let lunch = try Amount(cents: 1_250)
        let taxi = try Amount(cents: 899)

        #expect((lunch + taxi).cents == 2_149)
    }

    @Test("a sum that does not fit in 64 bits stops at the largest Amount and does not stop the app")
    func stopsAtTheLargestAmount() throws {
        let largest = try Amount(cents: .max)

        #expect(largest + largest == largest)
    }

    @Test("orders by quantity")
    func ordersByQuantity() throws {
        let small = try Amount(cents: 100)
        let large = try Amount(cents: 10_000)

        #expect(small < large)
    }
}
