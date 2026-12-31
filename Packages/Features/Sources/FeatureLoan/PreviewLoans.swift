#if DEBUG
import CoreDomain
import CoreTesting
import Foundation

/// What the previews of this module show: the worked examples of `docs/product/debts.md`.
/// It is Monday 28 December 2026.
enum PreviewLoans {
    static let clock = FixedClock(now: Date(timeIntervalSince1970: 1_798_459_200))
    static let veryLongName = "María Fernanda de los Ángeles Quispe Huamán de Villanueva"

    static let ana = loans { try AnaLoans.both() }
    static let rosa = loans {
        [try .fixture("rosa", .borrowed, person: "Rosa", cents: 8_000, on: "2026-12-01")]
    }
    /// Paid in both directions.
    static let juan = loans {
        [
            try .fixture("juan-1", person: "Juan", cents: 15_000, on: "2026-10-03", paid: [(15_000, "2026-11-05")]),
            try .fixture(
                "juan-2", .borrowed, person: "Juan", cents: 6_000, on: "2026-10-20", paid: [(6_000, "2026-12-20")]),
        ]
    }
    static let longName = loans {
        [
            try .fixture(
                "long", person: veryLongName, cents: 999_999_999, interest: Interest(stored: 10_000),
                totalDue: 1_999_999_998,
                note: "La mitad del alquiler del departamento de la playa y todo lo que compramos para la fiesta",
                on: "2025-12-31")
        ]
    }
    static let longNamePaid = loans {
        [
            try .fixture(
                "long-paid", person: veryLongName, cents: 999_999_999,
                note: "La mitad del alquiler del departamento de la playa", on: "2025-12-31",
                paid: [(123_456_789, "2025-12-31")])
        ]
    }
    static let everybody =
        ana + rosa + juan
        + loans {
            [
                try .fixture("ana-3", .borrowed, cents: 4_000, on: "2026-12-14"),
                try .fixture("luis", person: "Luis", cents: 12_000, on: "2026-12-02"),
            ]
        }

    static func repository(
        _ loans: [LoanWithPayments] = [],
        writeFailure: DomainError? = nil,
        ledgerFailure: DomainError? = nil,
        neverEndsWriting: Bool = false,
        withholdsLedger: Bool = false
    ) -> InMemoryLoanRepository {
        InMemoryLoanRepository(
            loans: loans,
            clock: clock,
            timeZone: .gmt,
            writeFailure: writeFailure,
            ledgerFailure: ledgerFailure,
            writeGate: neverEndsWriting ? AsyncStream { _ in } : nil,
            withholdsLedger: withholdsLedger
        )
    }

    /// A fixture that cannot be made shows an empty preview.
    private static func loans(_ make: () throws -> [LoanWithPayments]) -> [LoanWithPayments] {
        (try? make()) ?? []
    }
}
#endif
