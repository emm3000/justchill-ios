import CoreDomain
import CoreUI
import SwiftUI

/// Buscar: Movements of any Month, found by a word, Categories and Amounts.
public struct SearchScreen: View {
    private enum OpenFilter: Identifiable {
        case categories, amounts

        var id: Self { self }
    }

    /// What VoiceOver reads once it has not changed for a while.
    private struct SpokenResult: Equatable {
        let filter: MovementFilter
        let text: String
    }

    private static let topID = "top"
    private static let pauseBeforeSpeaking = Duration.milliseconds(1_500)

    @State private var model: SearchModel
    @State private var openFilter: OpenFilter?
    /// The keyboard opens by itself only the first time.
    @State private var hasOpened = false
    @State private var lastSpoken: SpokenResult?
    @FocusState private var isTyping: Bool
    @Environment(\.scenePhase) private var scenePhase

    private let onOpenMovement: (MovementID) -> Void

    public init(model: SearchModel, onOpenMovement: @escaping (MovementID) -> Void) {
        _model = State(initialValue: model)
        self.onOpenMovement = onOpenMovement
    }

    public var body: some View {
        ScrollViewReader { list in
            results
                .onChange(of: filterOnScreen) {
                    // Something else that was asked starts at the top. With its bottom as the anchor, what is above
                    // the summary is on screen too.
                    list.scrollTo(Self.topID, anchor: .bottom)
                }
        }
        .safeAreaBar(edge: .top) {
            FilterButtons(
                chosenCategories: model.chosenCategories, amounts: model.amounts,
                onOpenCategories: { open(.categories) }, onOpenAmounts: { open(.amounts) })
        }
        .searchable(
            text: $model.typedText,
            placement: .navigationBarDrawer(displayMode: .always),
            prompt: Text(verbatim: "Buscar")
        )
        .searchFocused($isTyping)
        .autocorrectionDisabled()
        .navigationTitle(Text(verbatim: "Buscar"))
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $openFilter) { filter in
            switch filter {
            case .categories: CategoryFilterSheet(model: model)
            case .amounts: AmountFilterSheet(amounts: model.amounts, onClose: model.limitAmounts)
            }
        }
        .task(id: model.readRequest) { await model.observe() }
        .task(id: model.categoriesAttempt) { await model.observeCategories() }
        .task(id: spokenResult) { await speakResult() }
        .task {
            for await _ in NotificationCenter.default.messages(of: Calendar.self, for: .calendarDayChanged) {
                model.dayChanged()
            }
        }
        .onChange(of: model.failedReads) {
            if let spokenFailure { AccessibilityNotification.Announcement(spokenFailure).post() }
        }
        // Coming back from the page of a Movement or from another tab.
        .onAppear {
            model.comeBack()
            guard !hasOpened else { return }
            hasOpened = true
            isTyping = true
        }
        .onChange(of: scenePhase) { _, scenePhase in
            if scenePhase == .active { model.comeBack() }
        }
    }

    private var results: some View {
        List {
            switch model.phase {
            case .nothingAsked:
                ContentUnavailableView(
                    "Busca en todos tus meses",
                    systemImage: "magnifyingglass",
                    description: Text(verbatim: "Escribe una palabra o un monto, o elige una categoría.")
                )
                .fittingItsRow()
            case .reading:
                EmptyView()
            case .found(let found, let isOutdated):
                if isOutdated {
                    Section {
                        OutdatedNotice("No pudimos volver a leer tus movimientos.", onRetry: model.readAgain)
                    }
                }
                contents(of: found)
            case .failed:
                CouldNotReadView("No pudimos buscar en tus movimientos", onRetry: model.readAgain)
                    .fittingItsRow()
            }
        }
        .overlay {
            if model.phase == .reading { WaitIndicator() }
        }
    }

    @ViewBuilder
    private func contents(of found: FoundMovements) -> some View {
        if found.months.isEmpty {
            nothingFound(NothingFoundText(found))
                .id(Self.topID)
        } else {
            Section {
                FoundSummary(found: found)
                    .listRowBackground(Color.clear)
                    .id(Self.topID)
            }
            ForEach(found.months, id: \.month) { month in
                FoundMonthSection(month: month, filter: found.filter, today: model.today, onOpen: onOpenMovement)
            }
        }
    }

    private func nothingFound(_ text: NothingFoundText) -> some View {
        ContentUnavailableView {
            Label(text.title, systemImage: "magnifyingglass")
        } description: {
            Text(verbatim: text.detail)
        } actions: {
            if let button = text.button {
                Button(button, action: model.removeFilters)
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                    .neutralTint()
            }
        }
        .fittingItsRow()
    }

    private func open(_ filter: OpenFilter) {
        isTyping = false
        openFilter = filter
    }

    private var filterOnScreen: MovementFilter? {
        if case .found(let found, _) = model.phase { found.filter } else { nil }
    }

    /// Nil while something else is being asked, so nothing is read while typing.
    private var spokenResult: SpokenResult? {
        guard case .found(let found, _) = model.phase, found.filter == model.filter else { return nil }
        return SpokenResult(
            filter: found.filter, text: found.months.isEmpty ? NothingFoundText(found).title : found.spokenSummary)
    }

    private var spokenFailure: String? {
        switch model.phase {
        case .nothingAsked, .reading, .found(_, isOutdated: false): nil
        case .found(_, isOutdated: true):
            "Puede que falte lo último. No pudimos volver a leer tus movimientos."
        case .failed: "No pudimos buscar en tus movimientos"
        }
    }

    private func speakResult() async {
        // Coming back to the page starts this again with nothing new to say.
        guard let result = spokenResult, result != lastSpoken else { return }
        do {
            try await Task.sleep(for: Self.pauseBeforeSpeaking)
        } catch {
            return
        }
        lastSpoken = result
        AccessibilityNotification.Announcement(result.text).post()
    }
}

#if DEBUG
import CoreTesting

private struct SearchPreview: View {
    var movements = (try? SearchExample.movements()) ?? []
    var word = ""
    var categoryIDs: [CategoryID] = []
    var lowerAmount = ""
    var ledgerFailure: DomainError?
    /// Reads well first, and fails a second later.
    var failsLater = false

    @State private var repository: InMemoryMovementRepository?

    var body: some View {
        NavigationStack {
            if let repository {
                SearchScreen(model: makeModel(repository), onOpenMovement: { _ in })
            }
        }
        .task {
            let repository = SearchExample.repository(movements, ledgerFailure: ledgerFailure)
            self.repository = repository
            guard failsLater else { return }
            try? await Task.sleep(for: .seconds(1))
            repository.failLedgerReads(with: .storageFailure)
        }
    }

    private func makeModel(_ repository: InMemoryMovementRepository) -> SearchModel {
        let clock = FixedClock(now: SearchExample.noon)
        let model = SearchModel(
            movements: repository,
            categories: InMemoryCategoryRepository(categories: SearchExample.liveCategories, clock: clock),
            clock: clock,
            timeZone: .gmt,
            pause: { try await Task.sleep(for: $0) }
        )
        model.typedText = word
        categoryIDs.forEach(model.toggle)
        model.limitAmounts(from: TypedRangeEnd(lowerAmount) ?? .empty, to: .empty)
        return model
    }
}

#Preview("Nothing asked") {
    SearchPreview()
}

#Preview("Found, only Spends") {
    SearchPreview(word: "taxi")
}

#Preview("Found, Spends and an Income") {
    SearchPreview(categoryIDs: [SearchExample.food.id, SearchExample.salary.id])
}

#Preview("Found, more than 200") {
    SearchPreview(
        movements: (0..<205).compactMap {
            try? SearchExample.movement("\($0)", cents: 1_250, "Pollo", in: SearchExample.food.id, on: "2026-11-05")
        }, word: "pollo")
}

#Preview("Nothing found, only a word") {
    SearchPreview(word: "gimnasio")
}

#Preview("Nothing found, with filters") {
    SearchPreview(word: "gimnasio", categoryIDs: [SearchExample.transport.id], lowerAmount: "10")
}

#Preview("Could not be read") {
    SearchPreview(word: "taxi", ledgerFailure: .storageFailure)
}

#Preview("Read before, and now it fails") {
    SearchPreview(word: "taxi", failsLater: true)
}

#Preview("Found, largest text") {
    SearchPreview(categoryIDs: [SearchExample.food.id, SearchExample.salary.id])
        .dynamicTypeSize(.accessibility5)
}

#Preview("Nothing found, largest text") {
    SearchPreview(word: "gimnasio", categoryIDs: [SearchExample.transport.id], lowerAmount: "10")
        .dynamicTypeSize(.accessibility5)
}
#endif
