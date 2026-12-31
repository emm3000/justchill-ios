import CoreDomain
import SwiftUI

/// What was spent day by day, with its limit or the Month before. We draw it because no system chart says it as simply.
/// VoiceOver reads it in one stop.
public struct MonthLineView: View {
    private static let height: CGFloat = 120

    private let line: MonthLine
    private let text: MonthLineText

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    public init(line: MonthLine, answer: MonthAnswer, today: Day) {
        self.line = line
        text = MonthLineText(line: line, answer: answer, today: today)
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let name = text.referenceName { referenceName(name) }
            // Beside the dot it would not fit.
            if let dotName = text.dotName, dynamicTypeSize.isAccessibilitySize { Text(verbatim: dotName) }
            MonthLineDrawing(line: line, dotName: dynamicTypeSize.isAccessibilitySize ? nil : text.dotName)
                .frame(height: Self.height)
            HStack {
                Text(verbatim: text.ends.first)
                Spacer()
                Text(verbatim: text.ends.last)
            }
        }
        .font(.caption)
        .foregroundStyle(.secondary)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: text.spokenText))
    }

    private func referenceName(_ name: String) -> some View {
        HStack(spacing: 8) {
            sample
                .frame(width: 24, height: 8)
            Text(verbatim: name)
        }
    }

    /// The same stroke as the one it names.
    private var sample: some View {
        Canvas { context, size in
            let stroke = Path { path in
                path.move(to: CGPoint(x: 1, y: size.height / 2))
                path.addLine(to: CGPoint(x: size.width - 1, y: size.height / 2))
            }
            if case .limit = line.reference {
                context.stroke(stroke, with: .color(.primary), style: MonthLineDrawing.limitStroke)
            } else {
                context.stroke(stroke, with: .color(.secondary), style: MonthLineDrawing.stroke(2))
            }
        }
    }
}

#if DEBUG
/// The line on Sunday 27 December 2026, or of November when it is closed.
private struct MonthLineSample: View {
    /// The cents of each Spend and its day.
    var spends: [(cents: Int64, day: Int)] = [(24_000, 2), (41_000, 9), (50_750, 21)]
    var isClosed = false
    var isFirstDay = false
    var limitCents: Int64?

    var body: some View {
        List {
            if let today = try? Day(year: 2026, month: 12, day: 27), let ledger = try? ledger(on: today),
                let line = ledger.line(on: today), let answer = ledger.answer(on: today)
            {
                MonthLineView(line: line, answer: answer, today: today)
                    .listRowBackground(Color.clear)
            }
        }
    }

    private func ledger(on today: Day) throws -> MonthLedger {
        let month = isClosed ? today.month.previous : today.month
        let first = isFirstDay ? today : try Day(year: 2025, month: 1, day: 1)
        let listed = try spends.map { try spend($0.cents, on: $0.day, of: month) }
        return MonthLedger(
            month: month,
            listed: listed.map { ListedMovement(movement: $0, category: nil, account: account) },
            movementsOfMonthBefore: isFirstDay
                ? [] : [try spend(65_000, on: 5, of: month.previous), try spend(94_000, on: 24, of: month.previous)],
            span: LedgerSpan(first: first, last: today),
            limitChanges: try limitCents.map {
                [MonthlyLimitChange(month: first.month, amount: try Amount(cents: $0))]
            } ?? []
        )
    }

    private var account: Account {
        Account(id: AccountID("cash"), name: "Efectivo", type: .cash)
    }

    private func spend(_ cents: Int64, on day: Int, of month: Month) throws -> Movement {
        Movement(
            id: MovementID("\(month.number) \(day)"),
            type: .spend,
            amount: try Amount(cents: cents),
            description: "",
            occurredAt: try OccurredAt(
                year: month.year, month: month.number, day: day, hour: 12, minute: 0, second: 0),
            accountID: account.id,
            categoryID: nil
        )
    }
}

#Preview("Under the limit") {
    MonthLineSample(limitCents: 180_000)
}

#Preview("Over the limit") {
    MonthLineSample(limitCents: 80_000)
}

#Preview("Over the limit, light") {
    MonthLineSample(limitCents: 80_000)
        .preferredColorScheme(.light)
}

#Preview("Over the limit after today") {
    MonthLineSample(spends: [(10_000, 1), (30_000, 28)], limitCents: 10_000)
}

#Preview("Nothing spent") {
    MonthLineSample(spends: [], limitCents: 180_000)
}

#Preview("With the Month before") {
    MonthLineSample()
}

#Preview("Closed Month") {
    MonthLineSample(isClosed: true, limitCents: 80_000)
}

#Preview("First day") {
    MonthLineSample(spends: [(1_200, 27)], isFirstDay: true)
}

#Preview("First day with a limit") {
    MonthLineSample(spends: [(1_200, 27)], isFirstDay: true, limitCents: 180_000)
}

#Preview("Largest text") {
    MonthLineSample(limitCents: 180_000)
        .dynamicTypeSize(.accessibility5)
}

#Preview("First day, largest text") {
    MonthLineSample(spends: [(1_200, 27)], isFirstDay: true)
        .dynamicTypeSize(.accessibility5)
}
#endif
