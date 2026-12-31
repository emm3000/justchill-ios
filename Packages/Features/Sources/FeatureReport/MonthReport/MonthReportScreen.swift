import CoreDomain
import CoreUI
import SwiftUI

/// Resumen: where the money of a Month went, how the last Months compare, and with what it was paid.
public struct MonthReportScreen: View {
    private static let figureID = "figure"

    @State private var model: MonthReportModel
    @State private var isChoosingMonth = false
    @Environment(\.scenePhase) private var scenePhase

    private let onOpenCategory: (CoreDomain.Category?, Month) -> Void

    /// `onOpenCategory` gets no Category for the row "Sin categoría".
    public init(model: MonthReportModel, onOpenCategory: @escaping (CoreDomain.Category?, Month) -> Void) {
        _model = State(initialValue: model)
        self.onOpenCategory = onOpenCategory
    }

    public var body: some View {
        ScrollViewReader { list in
            report
                .onChange(of: model.month) { showTop(of: list) }
                .sheet(isPresented: $isChoosingMonth) {
                    MonthChoiceSheet(shown: model.month, months: model.monthsOffered, today: model.today) { month in
                        // Nothing else changes when it is the one on screen.
                        if month == model.month { showTop(of: list) }
                        model.show(month)
                    }
                }
        }
    }

    private var report: some View {
        List {
            switch model.phase {
            case .loading:
                EmptyView()
            case .loaded(_, let isOutdated):
                if isOutdated {
                    Section {
                        OutdatedNotice("No pudimos volver a leer este mes.", onRetry: model.readAgain)
                    }
                }
                if let report = model.report {
                    contents(of: report)
                } else {
                    nothingNotedEver
                }
            case .failed:
                CouldNotReadView("No pudimos leer este mes", onRetry: model.readAgain)
                    .fittingItsRow()
            }
        }
        .overlay {
            if case .loading = model.phase { WaitIndicator() }
        }
        .navigationTitle(MonthText(model.month).title(today: model.today))
        .toolbar {
            MonthTitle(model.month, today: model.today, onChoose: { isChoosingMonth = true })
            if let report = model.report {
                ToolbarItem(placement: .topBarTrailing) {
                    ShareLink(item: SharedReportText(report).text) {
                        Label("Compartir el resumen", systemImage: "square.and.arrow.up")
                    }
                    .neutralTint()
                }
            }
        }
        .task(id: model.readRequest) { await model.observe() }
        .task {
            for await _ in NotificationCenter.default.messages(of: Calendar.self, for: .calendarDayChanged) {
                model.dayChanged()
            }
        }
        // Coming back from a page or from another tab.
        .onAppear(perform: model.comeBack)
        .onChange(of: scenePhase) { _, scenePhase in
            if scenePhase == .active { model.comeBack() }
        }
    }

    /// With its bottom as the anchor, what is above the figure is on screen too.
    private func showTop(of list: ScrollViewProxy) {
        list.scrollTo(Self.figureID, anchor: .bottom)
    }

    @ViewBuilder
    private func contents(of report: MonthReport) -> some View {
        Section {
            FigureView(figure: FigureText(of: report))
                .accessibilityAddTraits(.isHeader)
                .listRowBackground(Color.clear)
                .id(Self.figureID)
        }
        if let income = report.income {
            IncomeAndSpendSection(income: income, spend: report.spend, closing: report.closing)
        }
        if report.isEmpty {
            nothingNoted(in: report)
        }
        if !report.categories.isEmpty {
            CategoriesSection(categories: report.categories) { onOpenCategory($0, report.month) }
        }
        if let lastMonths = report.lastMonths {
            LastMonthsSection(lastMonths: lastMonths, isCurrent: report.isCurrent)
        }
        if !report.accounts.isEmpty {
            AccountsSection(accounts: report.accounts)
        }
    }

    private var nothingNotedEver: some View {
        ContentUnavailableView(
            "Aún no hay qué resumir",
            systemImage: "chart.bar",
            description: Text(
                verbatim: "Con tu primer gasto verás aquí en qué se va tu plata y cómo cambia de un mes a otro.")
        )
        .fittingItsRow()
    }

    private func nothingNoted(in report: MonthReport) -> some View {
        let text = EmptyReportText(report.month, isCurrent: report.isCurrent)
        return ContentUnavailableView(
            text.title, systemImage: "calendar", description: Text(verbatim: text.detail)
        )
        .fittingItsRow()
    }
}

#if DEBUG
import CoreTesting

private struct MonthReportPreview: View {
    var reports = PreviewReport.repository()
    /// December, once January started.
    var showsClosedMonth = false
    /// Reads well first, and fails a second later.
    var failsLater = false

    var body: some View {
        NavigationStack {
            MonthReportScreen(model: makeModel(), onOpenCategory: { _, _ in })
        }
        .task {
            guard failsLater else { return }
            try? await Task.sleep(for: .seconds(1))
            reports.failReads(with: .storageFailure)
        }
    }

    private func makeModel() -> MonthReportModel {
        let now = showsClosedMonth ? PreviewReport.noonOfNextMonth : PreviewReport.noon
        let model = MonthReportModel(reports: reports, clock: FixedClock(now: now), timeZone: .gmt)
        if showsClosedMonth { model.show(PreviewReport.today.month) }
        return model
    }
}

#Preview("With data and limits") {
    MonthReportPreview(reports: PreviewReport.repository(PreviewReport.movements, hasLimits: true))
}

#Preview("Closed Month") {
    MonthReportPreview(
        reports: PreviewReport.repository(PreviewReport.movements, hasLimits: true),
        showsClosedMonth: true)
}

#Preview("Nothing noted ever") {
    MonthReportPreview()
}

#Preview("Nothing this Month") {
    MonthReportPreview(reports: PreviewReport.repository(PreviewReport.monthsBefore))
}

#Preview("Nothing in a closed Month") {
    MonthReportPreview(reports: PreviewReport.repository(PreviewReport.monthsBefore), showsClosedMonth: true)
}

#Preview("Only Incomes") {
    MonthReportPreview(reports: PreviewReport.repository(PreviewReport.onlyIncome))
}

#Preview("Loading") {
    MonthReportPreview(reports: PreviewReport.repository(withholdsReads: true))
}

#Preview("Could not be read") {
    MonthReportPreview(reports: PreviewReport.repository(readFailure: .storageFailure))
}

#Preview("Read before, and now it fails") {
    MonthReportPreview(reports: PreviewReport.repository(PreviewReport.movements), failsLater: true)
}

#Preview("Very long name of a Category") {
    MonthReportPreview(reports: PreviewReport.repository(PreviewReport.longName))
}

#Preview("Largest text") {
    MonthReportPreview(
        reports: PreviewReport.repository(PreviewReport.movements + PreviewReport.longName, hasLimits: true)
    )
    .dynamicTypeSize(.accessibility5)
}

#Preview("Nothing noted ever, largest text") {
    MonthReportPreview()
        .dynamicTypeSize(.accessibility5)
}
#endif
