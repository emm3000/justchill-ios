import CoreDomain
import CoreTesting
import Testing

@testable import FeatureLoan

/// The message of "Pedirle la plata". `docs/product/debts.md`, "The message".
struct PaymentRequestTextTests {
    private let today: Day

    init() throws {
        today = try .fixture("2026-12-28")
    }

    @Test("two debts with something paid")
    func saysTwoWithPaid() throws {
        #expect(
            try text(AnaLoans.both()) == """
                Hola, Ana Torres. ¿Me puedes pagar los S/ 245.00 cuando tengas? \
                Son S/ 180.00 de «Entradas al concierto» y S/ 120.00 de «Almuerzo de cumpleaños», \
                menos los S/ 55.00 que ya me diste. ¡Gracias!
                """)
    }

    @Test("two debts with nothing paid")
    func saysTwo() throws {
        #expect(
            try origin([loan("a", 100, "Pan", "2026-12-01"), loan("b", 200, "Queso", "2026-12-02")])
                == "Son S/ 1.00 de «Pan» y S/ 2.00 de «Queso».")
    }

    @Test("three debts, with commas and a \"y\" before the last")
    func saysThree() throws {
        let loans = try [
            loan("a", 100, "Pan", "2026-12-01"), loan("b", 200, "", "2026-12-02"),
            loan("c", 300, "Hielo", "2026-12-03", paid: 50),
        ]

        #expect(
            try origin(loans)
                == """
                Son S/ 1.00 de «Pan», S/ 2.00 del 2 de diciembre y S/ 3.00 de «Hielo», \
                menos los S/ 0.50 que ya me diste.
                """)
    }

    @Test("one debt with nothing paid says only its name")
    func saysOne() throws {
        #expect(
            try text([AnaLoans.lunch()]) == """
                Hola, Ana Torres. ¿Me puedes pagar los S/ 120.00 cuando tengas? \
                Son de «Almuerzo de cumpleaños». ¡Gracias!
                """)
    }

    @Test("one debt with something paid says its Total due")
    func saysOneWithPaid() throws {
        #expect(
            try origin([AnaLoans.concert()])
                == "Son S/ 180.00 de «Entradas al concierto», menos los S/ 55.00 que ya me diste.")
    }

    @Test("a debt with Interest is told with it")
    func saysTotalDue() throws {
        let withInterest = try LoanWithPayments.fixture(
            "a", cents: 20_000, interest: Interest(stored: 750), totalDue: 21_500, note: "Pasajes", on: "2026-12-01",
            paid: [(1_500, "2026-12-20")])

        #expect(try origin([withInterest]) == "Son S/ 215.00 de «Pasajes», menos los S/ 15.00 que ya me diste.")
    }

    @Test(
        "one with no note is told by its date, also when it is today, and with its year when it is another",
        arguments: [
            ("2026-12-03", "Son del 3 de diciembre."), ("2026-12-28", "Son del 28 de diciembre."),
            ("2025-12-31", "Son del 31 de diciembre de 2025."),
        ])
    func saysDate(day: String, expected: String) throws {
        #expect(try origin([loan("a", 9_000, "", day)]) == expected)
    }

    @Test("four debts with something paid are not named")
    func saysFourWithPaid() throws {
        let loans = try AnaLoans.both() + [loan("c", 9_000, "", "2026-12-03"), loan("d", 100, "", "2026-12-04")]

        #expect(
            try text(loans) == """
                Hola, Ana Torres. ¿Me puedes pagar los S/ 336.00 cuando tengas? Ya me diste S/ 55.00. ¡Gracias!
                """)
    }

    @Test("four debts with nothing paid say nothing of where it comes from")
    func saysFour() throws {
        let loans = try (1...4).map { try loan("\($0)", 100, "Pan", "2026-12-0\($0)") }

        #expect(
            try text(loans) == "Hola, Ana Torres. ¿Me puedes pagar los S/ 4.00 cuando tengas? ¡Gracias!")
    }

    @Test("a debt with more paid than due is told too, so that it adds up")
    func saysOverpaid() throws {
        let loans = try [
            loan("concert", 18_000, "Entradas al concierto", "2026-11-22", paid: 18_500),
            loan("lunch", 6_500, "Almuerzo de cumpleaños", "2026-12-12"),
        ]

        #expect(
            try text(loans) == """
                Hola, Ana Torres. ¿Me puedes pagar los S/ 60.00 cuando tengas? \
                Son S/ 180.00 de «Entradas al concierto» y S/ 65.00 de «Almuerzo de cumpleaños», \
                menos los S/ 185.00 que ya me diste. ¡Gracias!
                """)
    }

    @Test("two debts with the same note add their day, and one paid whole does not count for it")
    func tellsSameNotesApart() throws {
        let first = try loan("a", 100, "Almuerzo", "2026-12-02")
        let second = try loan("b", 200, "Almuerzo", "2026-12-12")
        let paid = try loan("c", 300, "Almuerzo", "2026-12-13", paid: 300)

        #expect(
            try origin([first, second])
                == "Son S/ 1.00 de «Almuerzo del 2 dic» y S/ 2.00 de «Almuerzo del 12 dic».")
        #expect(try origin([first, paid]) == "Son de «Almuerzo».")
    }

    private func loan(
        _ id: String, _ cents: Int64, _ note: String, _ day: String, paid: Int64? = nil
    ) throws -> LoanWithPayments {
        try .fixture(id, cents: cents, note: note, on: day, paid: paid.map { [($0, "2026-12-20")] } ?? [])
    }

    private func text(_ loans: [LoanWithPayments]) throws -> String {
        let lent = try #require(LoanLedger(loans).loans(with: PersonKey("Ana Torres"), .lent))
        return try #require(PaymentRequest(for: lent)).text(today: today).withPlainSpaces
    }

    /// The part between the question and the thanks.
    private func origin(_ loans: [LoanWithPayments]) throws -> String {
        let text = try text(loans)
        let start = try #require(text.range(of: "cuando tengas? ")).upperBound
        return String(text[start...].dropLast(" ¡Gracias!".count))
    }
}
