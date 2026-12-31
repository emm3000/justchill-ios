import CoreDomain
import CoreUI
import SwiftUI

/// The form to add an Account, or to change or delete one. Closing it asks nothing and loses what was typed.
struct AccountFormSheet: View {
    @State private var model: AccountFormModel
    /// What the field holds. It can run ahead of the model, which refuses what does not fit.
    @State private var draft: String
    @Environment(\.dismiss) private var dismiss

    private let onFinished: () -> Void

    /// `onFinished` is called once something was saved or deleted, and has to close the form.
    init(model: AccountFormModel, onFinished: @escaping () -> Void) {
        _model = State(initialValue: model)
        _draft = State(initialValue: model.name)
        self.onFinished = onFinished
    }

    var body: some View {
        NavigationStack {
            Form {
                nameSection
                typeSection
                if let account = model.account { deleteSection(account) }
            }
            .neutralTint()
            .safeAreaInset(edge: .bottom) { saveBar }
            .disabled(!model.acceptsTaps)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                CloseButton {
                    guard model.acceptsTaps else { return }
                    dismiss()
                }
            }
        }
        .interactiveDismissDisabled(!model.acceptsTaps)
        .task { await model.observe() }
        .onChange(of: draft, write)
        .onChange(of: model.deletionRefusal) { previous, refusal in
            guard previous == nil, let refusal, let account = model.account else { return }
            announce(DeletionRefusalText(refusal, of: account.name).text)
        }
    }

    private var nameSection: some View {
        Section {
            TextField(text: $draft, prompt: Text(verbatim: "Caja Arequipa")) {
                Text(verbatim: "Nombre")
            }
        } header: {
            // The navigation bar would cut a long name short.
            VStack(alignment: .leading, spacing: 16) {
                Text(verbatim: model.account?.name ?? "¿Con qué más pagas?")
                    .font(.title2.bold())
                    .foregroundStyle(Color.primary)
                    .accessibilityAddTraits(.isHeader)
                Text(verbatim: "Nombre")
            }
            .textCase(nil)
        } footer: {
            if let answer = model.answer, answer.isAboutName {
                AnswerLine(text: answer.text)
            }
        }
    }

    private var typeSection: some View {
        Section {
            Picker(selection: Binding(get: { model.type }, set: model.pick)) {
                ForEach(AccountType.inOrderOfChoice, id: \.self) { type in
                    Label {
                        Text(verbatim: type.name)
                    } icon: {
                        Image(systemName: AccountLook.symbolName(of: type))
                            .foregroundStyle(.secondary)
                    }
                }
            } label: {
                Text(verbatim: "Tipo")
            }
            .pickerStyle(.inline)
            .labelsHidden()
        }
    }

    private func deleteSection(_ account: Account) -> some View {
        Section {
            if let refusal = model.deletionRefusal {
                Text(verbatim: DeletionRefusalText(refusal, of: account.name).text)
                    .foregroundStyle(.secondary)
            } else {
                Button("Borrar \(account.name)", role: .destructive) { finish(model.delete) }
                    // The neutral tint of the form would hide that it is destructive.
                    .tint(.red)
            }
        }
    }

    private var saveBar: some View {
        VStack(spacing: 12) {
            if let answer = model.answer, !answer.isAboutName {
                AnswerLine(text: answer.text)
                    .font(.headline)
            }
            AccentButton(model.account == nil ? "Agregar" : "Guardar cambios") { finish(model.save) }
                .disabled(!model.canSave)
        }
        .padding()
        .background(.bar)
    }

    private func finish(_ write: @escaping () async -> Bool) {
        Task {
            if await write() {
                onFinished()
            } else if let answer = model.answer {
                announce(answer.text)
            }
        }
    }

    private func write() {
        model.changeName(to: draft)
        guard draft != model.name else { return }
        draft = model.name
        if let answer = model.answer { announce(answer.text) }
    }

    private func announce(_ text: String) {
        AccessibilityNotification.Announcement(text).post()
    }
}

/// Why nothing was written, or what did not fit.
private struct AnswerLine: View {
    let text: String

    var body: some View {
        // Without the icon only the colour would say that something is wrong.
        Label {
            Text(verbatim: text)
        } icon: {
            Image(systemName: "exclamationmark.circle.fill")
                .accessibilityHidden(true)
        }
        .foregroundStyle(.red)
    }
}

#if DEBUG
import CoreTesting

private struct AccountFormPreview: View {
    var account: Account?
    var accounts = PreviewAccounts.repository()
    /// What the person does once the form is open.
    var act: (AccountFormModel) async -> Void = { _ in }

    var body: some View {
        let model = AccountFormModel(account: account, among: [], repository: accounts)
        AccountFormSheet(model: model, onFinished: {})
            .task {
                try? await Task.sleep(for: .milliseconds(300))
                await act(model)
            }
    }
}

#Preview("New") {
    AccountFormPreview()
}

#Preview("New, with no name") {
    AccountFormPreview { _ = await $0.save() }
}

#Preview("A letter that does not fit") {
    AccountFormPreview { $0.changeName(to: String(repeating: "a", count: 31)) }
}

#Preview("Can be deleted") {
    AccountFormPreview(account: PreviewAccounts.bcp)
}

#Preview("Cannot be deleted") {
    AccountFormPreview(account: PreviewAccounts.yape)
}

#Preview("The only one") {
    AccountFormPreview(
        account: PreviewAccounts.cash, accounts: InMemoryAccountRepository(accounts: [PreviewAccounts.cash]))
}

#Preview("Not saved") {
    AccountFormPreview(
        account: PreviewAccounts.bcp, accounts: PreviewAccounts.repository(writeFailure: .storageFailure)
    ) {
        $0.pick(.wallet)
        _ = await $0.save()
    }
}

#Preview("Not deleted") {
    AccountFormPreview(
        account: PreviewAccounts.bcp, accounts: PreviewAccounts.repository(writeFailure: .storageFailure)
    ) { _ = await $0.delete() }
}

#Preview("No longer there") {
    AccountFormPreview(account: PreviewAccounts.longName) {
        $0.pick(.wallet)
        _ = await $0.save()
    }
}

#Preview("Saving") {
    AccountFormPreview(
        account: PreviewAccounts.bcp,
        accounts: PreviewAccounts.repository(writeGate: AsyncStream<Void>.makeStream().stream)
    ) {
        $0.pick(.wallet)
        _ = await $0.save()
    }
}

#Preview("Very long name, largest text") {
    AccountFormPreview(
        account: PreviewAccounts.longName,
        accounts: InMemoryAccountRepository(accounts: [PreviewAccounts.longName, PreviewAccounts.cash])
    )
    .dynamicTypeSize(.accessibility5)
}
#endif
