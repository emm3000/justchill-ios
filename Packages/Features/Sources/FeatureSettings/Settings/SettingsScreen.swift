import CoreDomain
import CoreUI
import SwiftUI

/// Ajustes: what is changed now and then, and what the app does with the data.
public struct SettingsScreen: View {
    @State private var model: SettingsModel
    @State private var isExportOpen = false
    @Environment(\.scenePhase) private var scenePhase

    private let exports: ExportModel
    private let version: String?
    private let onOpenLimit: () -> Void
    private let onOpenCategories: () -> Void
    private let onOpenAccounts: () -> Void
    private let onOpenRestore: () -> Void
    private let onOpenPrivacy: () -> Void
    private let onCopySaved: () -> Void

    /// `exports` outlives the page: a copy goes on being made when it is left. `version` is the one the App Store shows.
    public init(
        model: SettingsModel,
        exports: ExportModel,
        version: String?,
        onOpenLimit: @escaping () -> Void,
        onOpenCategories: @escaping () -> Void,
        onOpenAccounts: @escaping () -> Void,
        onOpenRestore: @escaping () -> Void,
        onOpenPrivacy: @escaping () -> Void,
        onCopySaved: @escaping () -> Void
    ) {
        _model = State(initialValue: model)
        self.exports = exports
        self.version = version
        self.onOpenLimit = onOpenLimit
        self.onOpenCategories = onOpenCategories
        self.onOpenAccounts = onOpenAccounts
        self.onOpenRestore = onOpenRestore
        self.onOpenPrivacy = onOpenPrivacy
        self.onCopySaved = onCopySaved
    }

    public var body: some View {
        List {
            Section {
                SettingsRow(
                    title: "Límite del mes", secondLine: model.limit.secondLine, hint: "Cambiar el límite del mes",
                    onOpen: onOpenLimit)
                SettingsRow(
                    title: "Categorías", secondLine: model.categories.secondLine, hint: "Ver tus categorías",
                    onOpen: onOpenCategories)
                SettingsRow(
                    title: "Con qué pagas", secondLine: model.accounts.secondLine, hint: "Ver con qué pagas",
                    onOpen: onOpenAccounts)
            } header: {
                SectionHeader(title: "Tu mes")
            }
            CopiesSection(
                exports: exports, answer: copiesAnswer, onOpenExport: openExport, onOpenRestore: onOpenRestore)
            Section {
                SettingsRow(
                    title: "Privacidad", secondLine: "Tu plata vive en tu teléfono",
                    hint: "Leer cómo cuidamos tus datos", onOpen: onOpenPrivacy)
            } header: {
                SectionHeader(title: "La app")
            } footer: {
                if let version {
                    Text(verbatim: "Versión \(version)")
                }
            }
        }
        .navigationTitle(Text(verbatim: "Ajustes"))
        .exporting(with: exports, isSheetOpen: $isExportOpen, onSaved: onCopySaved)
        .readingAloud(copiesAnswer, count: exports.answersGiven)
        .task(id: model.readAttempt) { await model.observe() }
        .task {
            for await _ in NotificationCenter.default.messages(of: Calendar.self, for: .calendarDayChanged) {
                model.dayChanged()
                exports.refreshDay()
            }
        }
        // Coming back from a page or from another tab.
        .onAppear(perform: comeBack)
        .onChange(of: scenePhase) { _, scenePhase in
            if scenePhase == .active { comeBack() }
        }
    }

    /// While the sheet is open it says it, over the page.
    private var copiesAnswer: String? {
        isExportOpen ? nil : exports.answer(on: .settings)?.text
    }

    private func openExport() {
        isExportOpen = exports.allowOpening(on: .settings)
    }

    private func comeBack() {
        model.comeBack()
        exports.refreshDay()
    }
}

#if DEBUG
import CoreTesting

private struct SettingsPreview: View {
    var accounts = PreviewAccounts.repository()
    var categories = PreviewCategories.repository()
    var limits = PreviewLimits.repository(cents: 180_000)
    var exports = PreviewCopies.exports()
    /// A full copy is asked for as the page opens.
    var savesCopy = false

    var body: some View {
        NavigationStack {
            SettingsScreen(
                model: SettingsModel(
                    accounts: accounts, categories: categories, limits: limits, clock: PreviewLimits.clock,
                    timeZone: .gmt),
                exports: exports,
                version: "1.0.0",
                onOpenLimit: {},
                onOpenCategories: {},
                onOpenAccounts: {},
                onOpenRestore: {},
                onOpenPrivacy: {},
                onCopySaved: {}
            )
        }
        .task {
            if savesCopy { _ = await exports.saveCopy() }
        }
    }
}

#Preview("Read") {
    SettingsPreview()
}

#Preview("No Accounts, no Categories") {
    SettingsPreview(
        accounts: InMemoryAccountRepository(accounts: []), categories: PreviewCategories.repository([]))
}

#Preview("Loading") {
    SettingsPreview(
        accounts: InMemoryAccountRepository(accounts: [], withholdsReads: true),
        categories: PreviewCategories.repository(withholdsReads: true),
        limits: PreviewLimits.repository(cents: nil, withholdsReads: true))
}

#Preview("Accounts could not be read") {
    SettingsPreview(accounts: InMemoryAccountRepository(accounts: [], readFailure: .storageFailure))
}

#Preview("Categories could not be read") {
    SettingsPreview(categories: PreviewCategories.repository(readFailure: .storageFailure))
}

#Preview("No limit") {
    SettingsPreview(limits: PreviewLimits.repository(cents: nil))
}

#Preview("The limit could not be read") {
    SettingsPreview(limits: PreviewLimits.repository(cents: nil, readFailure: .storageFailure))
}

#Preview("A copy saved three days ago") {
    SettingsPreview(
        exports: PreviewCopies.exports(lastSavedAt: PreviewCopies.noon.addingTimeInterval(-3 * 24 * 60 * 60)))
}

#Preview("Making a copy") {
    SettingsPreview(exports: PreviewCopies.exports(neverEnds: true), savesCopy: true)
}

#Preview("The copy could not be made") {
    SettingsPreview(exports: PreviewCopies.exports(readFailure: .storageFailure), savesCopy: true)
}

#Preview("Very long name") {
    SettingsPreview(accounts: InMemoryAccountRepository(accounts: [PreviewAccounts.longName]))
}

#Preview("Largest text") {
    SettingsPreview()
        .dynamicTypeSize(.accessibility5)
}
#endif
