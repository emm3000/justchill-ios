import CoreDomain
import CoreUI
import SwiftUI

/// "Con qué pagas": every Account, those that are added with a tap, and the form for any other.
public struct AccountsScreen: View {
    /// What the form over the page is about.
    private struct OpenForm: Identifiable {
        /// Nil for a new one.
        let account: Account?

        var id: AccountID? { account?.id }
    }

    private static let readyText =
        "Listo, ya puedes anotar con qué pagaste. JustChill no ve tus saldos ni entra a tu banco."

    @State private var model: AccountsModel
    @State private var openForm: OpenForm?
    @Environment(\.scenePhase) private var scenePhase

    private let onAdded: (Account) -> Void

    /// `onAdded` is for a page that was opened to pick an Account, and has to close it.
    public init(model: AccountsModel, onAdded: @escaping (Account) -> Void = { _ in }) {
        _model = State(initialValue: model)
        self.onAdded = onAdded
    }

    public var body: some View {
        List {
            switch model.phase {
            case .loading:
                EmptyView()
            case .loaded(let contents, let isOutdated):
                if isOutdated {
                    Section {
                        OutdatedNotice("No pudimos volver a leer con qué pagas.", onRetry: model.readAgain)
                    }
                }
                if contents.listed.isEmpty {
                    noAccounts(isReady: !contents.justAdded.isEmpty)
                } else {
                    rows(of: contents.listed)
                }
                SuggestionsSection(
                    suggestions: contents.suggestions,
                    hasAddFailed: model.hasAddFailed,
                    onAdd: add,
                    onAddOther: { open(nil) }
                )
                if !contents.listed.isEmpty, !contents.justAdded.isEmpty {
                    justAddedRows(contents.justAdded)
                }
            case .failed:
                CouldNotReadView("No pudimos leer con qué pagas", onRetry: model.readAgain)
                    .fittingItsRow()
            }
        }
        .overlay {
            if model.phase == .loading { WaitIndicator() }
        }
        .navigationTitle(Text(verbatim: "Con qué pagas"))
        .sheet(item: $openForm, onDismiss: model.formClosed) { form in
            AccountFormSheet(model: model.makeFormModel(for: form.account)) { added in
                model.formFinished(adding: added)
                openForm = nil
            }
        }
        .onChange(of: model.accountToPick) { _, account in
            if let account { onAdded(account) }
        }
        .task(id: model.readAttempt) { await model.observe() }
        .onAppear(perform: model.comeBack)
        .onChange(of: scenePhase) { _, scenePhase in
            if scenePhase == .active { model.comeBack() }
        }
    }

    private func rows(of accounts: [CountedAccount]) -> some View {
        Section {
            ForEach(accounts, id: \.account.id, content: row)
        } header: {
            Text(verbatim: "JustChill anota con qué pagaste. No ve tus saldos ni entra a tu banco.")
                .font(.body)
                .textCase(nil)
        }
    }

    private func justAddedRows(_ accounts: [CountedAccount]) -> some View {
        Section {
            ForEach(accounts, id: \.account.id, content: row)
        } header: {
            SectionHeader(title: "Recién agregadas")
        }
    }

    private func row(_ counted: CountedAccount) -> some View {
        AccountRow(counted: counted) { open(counted.account) }
    }

    private func noAccounts(isReady: Bool) -> some View {
        ContentUnavailableView(
            "¿Con qué pagas?",
            systemImage: "wallet.bifold",
            description: Text(
                verbatim: isReady
                    ? Self.readyText
                    : "Agrega al menos una para poder anotar. JustChill no ve tus saldos ni entra a tu banco.")
        )
        .fittingItsRow()
        .onChange(of: isReady) { _, isReady in
            if isReady { AccessibilityNotification.Announcement(Self.readyText).post() }
        }
    }

    private func open(_ account: Account?) {
        model.formOpened()
        openForm = OpenForm(account: account)
    }

    private func add(_ suggestion: SuggestedAccount) {
        Task {
            guard await model.add(suggestion) else { return }
            AccessibilityNotification.Announcement(SuggestionsSection.failure).post()
        }
    }
}

#if DEBUG
import CoreTesting

private struct AccountsPreview: View {
    var accounts = PreviewAccounts.repository()
    /// Tapped a moment after the page opens.
    var tapped: String?
    /// Reads well first, and fails a second later.
    var failsLater = false

    var body: some View {
        let model = AccountsModel(accounts: accounts)
        NavigationStack {
            AccountsScreen(model: model)
        }
        .task {
            try? await Task.sleep(for: .seconds(1))
            if failsLater { accounts.failReads(with: .storageFailure) }
            guard let suggestion = [Account]().missingSuggestions.first(where: { $0.name == tapped }) else { return }
            await model.add(suggestion)
        }
    }
}

#Preview("With Accounts") {
    AccountsPreview()
}

#Preview("One just added") {
    AccountsPreview(tapped: "Plin")
}

#Preview("Not added") {
    AccountsPreview(accounts: PreviewAccounts.repository(writeFailure: .storageFailure), tapped: "Plin")
}

#Preview("No Account") {
    AccountsPreview(accounts: InMemoryAccountRepository(accounts: []))
}

#Preview("No Account, and one just added") {
    AccountsPreview(accounts: InMemoryAccountRepository(accounts: []), tapped: "Yape")
}

#Preview("Loading") {
    AccountsPreview(accounts: InMemoryAccountRepository(accounts: [], withholdsReads: true))
}

#Preview("Could not be read") {
    AccountsPreview(accounts: InMemoryAccountRepository(accounts: [], readFailure: .storageFailure))
}

#Preview("Read before, and now it fails") {
    AccountsPreview(failsLater: true)
}

#Preview("Very long name") {
    AccountsPreview(accounts: InMemoryAccountRepository(accounts: [PreviewAccounts.longName]))
}

#Preview("Largest text") {
    AccountsPreview(tapped: "Plin")
        .dynamicTypeSize(.accessibility5)
}

#Preview("No Account, largest text") {
    AccountsPreview(accounts: InMemoryAccountRepository(accounts: []))
        .dynamicTypeSize(.accessibility5)
}
#endif
