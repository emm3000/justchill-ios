import CoreDomain
import Foundation

extension LoanWithPayments {
    /// A Loan with one Payment for each Amount in `paid`, whose ids are `<id>-paid-1` and on.
    /// The Total due is the Principal unless one is given.
    public static func fixture(
        _ id: String,
        _ direction: LoanDirection = .lent,
        person: String = "Ana Torres",
        cents: Int64,
        interest: Interest = .none,
        totalDue: Int64? = nil,
        note: String = "",
        on lentAt: String,
        savedAt: Date = Date(timeIntervalSince1970: 0),
        paid: [(cents: Int64, on: String)] = []
    ) throws -> LoanWithPayments {
        let loan = Loan(
            id: LoanID(id),
            direction: direction,
            person: Person(name: person, key: PersonKey(person)),
            principal: try Amount(cents: cents),
            interest: interest,
            totalDue: try Amount(cents: totalDue ?? cents),
            note: note,
            lentAt: try .fixture(lentAt)
        )
        let payments = try paid.enumerated().map { index, payment in
            Payment(
                id: PaymentID("\(id)-paid-\(index + 1)"),
                loanID: loan.id,
                amount: try Amount(cents: payment.cents),
                method: .cash,
                paidAt: try .fixture(payment.on),
                note: ""
            )
        }
        return LoanWithPayments(loan: loan, savedAt: savedAt, payments: payments)
    }
}

extension OccurredAt {
    /// From "2026-12-20 13:45:00", or "2026-12-20" for noon of that day.
    public static func fixture(_ text: String) throws -> OccurredAt {
        let parts = text.split { "- :".contains($0) }.compactMap { Int($0) }
        let time = parts.dropFirst(3)
        guard parts.count == 3 || parts.count == 6 else { throw FixtureError.unreadableInstant(text) }
        return try OccurredAt(
            year: parts[0],
            month: parts[1],
            day: parts[2],
            hour: time.first ?? 12,
            minute: time.dropFirst().first ?? 0,
            second: time.dropFirst(2).first ?? 0
        )
    }
}

extension Day {
    public static func fixture(_ text: String) throws -> Day {
        Day(try OccurredAt.fixture(text))
    }
}

/// The debts of the worked examples in `docs/product/debts.md`.
public enum AnaLoans {
    /// S/ 180.00, with S/ 55.00 paid.
    public static func concert() throws -> LoanWithPayments {
        try .fixture(
            "concert", cents: 18_000, note: "Entradas al concierto", on: "2026-11-22", paid: [(5_500, "2026-12-20")])
    }

    public static func lunch() throws -> LoanWithPayments {
        try .fixture("lunch", cents: 12_000, note: "Almuerzo de cumpleaños", on: "2026-12-12")
    }

    /// S/ 245.00 left.
    public static func both() throws -> [LoanWithPayments] {
        [try concert(), try lunch()]
    }
}
