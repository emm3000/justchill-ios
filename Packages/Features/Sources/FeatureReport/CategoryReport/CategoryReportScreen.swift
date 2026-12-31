import CoreDomain
import CoreUI
import SwiftUI

/// The page of a Category: its Spends in one Month, which cannot be changed here.
public struct CategoryReportScreen: View {
    @State private var model: CategoryReportModel
    @Environment(\.scenePhase) private var scenePhase

    private let onOpenMovement: (MovementID) -> Void

    public init(model: CategoryReportModel, onOpenMovement: @escaping (MovementID) -> Void) {
        _model = State(initialValue: model)
        self.onOpenMovement = onOpenMovement
    }

    public var body: some View {
        List {
            switch model.phase {
            case .loading:
                EmptyView()
            case .loaded(_, let isOutdated):
                if isOutdated {
                    Section {
                        OutdatedNotice("No pudimos volver a leer esta categoría.", onRetry: model.readAgain)
                    }
                }
                if let report = model.report {
                    contents(of: report)
                } else {
                    deletedCategory
                }
            case .failed:
                CouldNotReadView("No pudimos leer esta categoría", onRetry: model.readAgain)
                    .fittingItsRow()
            }
        }
        .overlay {
            if model.phase == .loading { WaitIndicator() }
        }
        .navigationTitle(Text(verbatim: model.name))
        .task(id: model.readAttempt) { await model.observe() }
        .task {
            for await _ in NotificationCenter.default.messages(of: Calendar.self, for: .calendarDayChanged) {
                model.dayChanged()
            }
        }
        // Coming back from the page of a Movement or from another tab.
        .onAppear(perform: model.comeBack)
        .onChange(of: scenePhase) { _, scenePhase in
            if scenePhase == .active { model.comeBack() }
        }
    }

    @ViewBuilder
    private func contents(of report: CategoryReport) -> some View {
        Section {
            FigureView(figure: FigureText(of: report, today: model.today))
                .accessibilityAddTraits(.isHeader)
                .listRowBackground(Color.clear)
        }
        if let lastMonths = report.lastMonths {
            LastMonthsSection(lastMonths: lastMonths, isCurrent: report.isCurrent)
        }
        if report.movements.isEmpty {
            Section {
                Text(verbatim: report.nothingSpentText(today: model.today))
                    .foregroundStyle(.secondary)
                    .listRowBackground(Color.clear)
            }
        } else {
            Section {
                ForEach(report.movements, id: \.movement.id, content: row)
            } header: {
                SectionHeader(
                    title: MonthText(report.month).title(today: model.today),
                    detail: MovementCountText(report.movements.count).text)
            }
        }
    }

    /// Its words are in `ListedMovement+DayText.swift`.
    private func row(of listed: ListedMovement) -> some View {
        Button {
            onOpenMovement(listed.movement.id)
        } label: {
            TitledAmountRow(
                title: listed.title, line: listed.dayAndAccount(today: model.today),
                money: MoneyText(listed.movement.amount)
            )
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: listed.spokenRow(today: model.today)))
        }
        .neutralTint()
        .accessibilityHint(Text(verbatim: "Ver el movimiento"))
    }

    private var deletedCategory: some View {
        ContentUnavailableView(
            "Esta categoría ya no existe",
            systemImage: "tag.slash",
            description: Text(verbatim: "Lo que gastaste en ella sigue en Resumen, en «Sin categoría».")
        )
        .fittingItsRow()
    }
}

#if DEBUG
import CoreTesting

private struct CategoryReportPreview: View {
    var reports = PreviewReport.repository(PreviewReport.food + PreviewReport.monthsBefore)
    var category: CoreDomain.Category? = ReportExample.food
    /// December, once January started.
    var showsClosedMonth = false
    /// Reads well first, and fails a second later.
    var failsLater = false

    var body: some View {
        NavigationStack {
            CategoryReportScreen(
                model: CategoryReportModel(
                    category: category,
                    month: PreviewReport.today.month,
                    reports: reports,
                    clock: FixedClock(now: showsClosedMonth ? PreviewReport.noonOfNextMonth : PreviewReport.noon),
                    timeZone: .gmt
                ),
                onOpenMovement: { _ in }
            )
        }
        .task {
            guard failsLater else { return }
            try? await Task.sleep(for: .seconds(1))
            reports.failReads(with: .storageFailure)
        }
    }
}

#Preview("With data") {
    CategoryReportPreview()
}

#Preview("Closed Month of another year") {
    CategoryReportPreview(showsClosedMonth: true)
}

#Preview("Sin categoría") {
    CategoryReportPreview(reports: PreviewReport.repository(PreviewReport.movements), category: nil)
}

#Preview("Nothing in it this Month") {
    CategoryReportPreview(reports: PreviewReport.repository(PreviewReport.monthsBefore))
}

#Preview("Loading") {
    CategoryReportPreview(reports: PreviewReport.repository(withholdsReads: true))
}

#Preview("Could not be read") {
    CategoryReportPreview(reports: PreviewReport.repository(readFailure: .storageFailure))
}

#Preview("Read before, and now it fails") {
    CategoryReportPreview(failsLater: true)
}

#Preview("Deleted meanwhile") {
    CategoryReportPreview(category: ReportExample.category("gone", "Cine", iconID: "party", colorID: "red"))
}

#Preview("Very long name") {
    CategoryReportPreview(
        reports: PreviewReport.repository(PreviewReport.longName), category: PreviewReport.veryLongCategory)
}

#Preview("Largest text") {
    CategoryReportPreview()
        .dynamicTypeSize(.accessibility5)
}
#endif
