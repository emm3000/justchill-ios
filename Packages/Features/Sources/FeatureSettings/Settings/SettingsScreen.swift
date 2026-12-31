import CoreDomain
import CoreUI
import SwiftUI

/// Ajustes: what is changed now and then, and what the app does with the data.
public struct SettingsScreen: View {
    @State private var model: SettingsModel
    @Environment(\.scenePhase) private var scenePhase

    private let version: String?
    private let onOpenCategories: () -> Void
    private let onOpenAccounts: () -> Void
    private let onOpenPrivacy: () -> Void

    /// `version` is the one the App Store shows.
    public init(
        model: SettingsModel,
        version: String?,
        onOpenCategories: @escaping () -> Void,
        onOpenAccounts: @escaping () -> Void,
        onOpenPrivacy: @escaping () -> Void
    ) {
        _model = State(initialValue: model)
        self.version = version
        self.onOpenCategories = onOpenCategories
        self.onOpenAccounts = onOpenAccounts
        self.onOpenPrivacy = onOpenPrivacy
    }

    public var body: some View {
        List {
            Section {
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

    var body: some View {
        NavigationStack {
            SettingsScreen(
                model: SettingsModel(accounts: accounts, categories: categories),
                version: "1.0.0",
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
        categories: PreviewCategories.repository(withholdsReads: true))
}

#Preview("Accounts could not be read") {
    SettingsPreview(accounts: InMemoryAccountRepository(accounts: [], readFailure: .storageFailure))
}

#Preview("Categories could not be read") {
    SettingsPreview(categories: PreviewCategories.repository(readFailure: .storageFailure))
}

#Preview("Very long name") {
    SettingsPreview(accounts: InMemoryAccountRepository(accounts: [PreviewAccounts.longName]))
}

#Preview("Largest text") {
    SettingsPreview()
        .dynamicTypeSize(.accessibility5)
}
#endif
