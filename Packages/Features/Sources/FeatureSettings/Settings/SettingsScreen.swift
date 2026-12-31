import CoreDomain
import CoreUI
import SwiftUI

/// Ajustes: what is changed now and then, and what the app does with the data.
public struct SettingsScreen: View {
    @State private var model: SettingsModel
    @Environment(\.scenePhase) private var scenePhase

    private let version: String?
    private let onOpenLimit: () -> Void
    private let onOpenCategories: () -> Void
    private let onOpenAccounts: () -> Void
    private let onOpenPrivacy: () -> Void

    /// `version` is the one the App Store shows.
    public init(
        model: SettingsModel,
        version: String?,
        onOpenLimit: @escaping () -> Void,
        onOpenCategories: @escaping () -> Void,
        onOpenAccounts: @escaping () -> Void,
        onOpenPrivacy: @escaping () -> Void
    ) {
        _model = State(initialValue: model)
        self.version = version
        self.onOpenLimit = onOpenLimit
        self.onOpenCategories = onOpenCategories
        self.onOpenAccounts = onOpenAccounts
        self.onOpenPrivacy = onOpenPrivacy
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
        .task(id: model.readAttempt) { await model.observe() }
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
}

#if DEBUG
import CoreTesting

private struct SettingsPreview: View {
    var accounts = PreviewAccounts.repository()
    var categories = PreviewCategories.repository()
    var limits = PreviewLimits.repository(cents: 180_000)

    var body: some View {
        NavigationStack {
            SettingsScreen(
                model: SettingsModel(
                    accounts: accounts, categories: categories, limits: limits, clock: PreviewLimits.clock,
                    timeZone: .gmt),
                version: "1.0.0",
                onOpenLimit: {},
                onOpenCategories: {},
                onOpenAccounts: {},
                onOpenPrivacy: {}
            )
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

#Preview("Very long name") {
    SettingsPreview(accounts: InMemoryAccountRepository(accounts: [PreviewAccounts.longName]))
}

#Preview("Largest text") {
    SettingsPreview()
        .dynamicTypeSize(.accessibility5)
}
#endif
