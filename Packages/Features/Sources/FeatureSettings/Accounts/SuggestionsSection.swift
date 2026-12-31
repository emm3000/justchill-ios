import CoreDomain
import CoreUI
import SwiftUI

/// The Accounts that are added with one tap, and "Otra" for any other.
struct SuggestionsSection: View {
    static let failure = "No se agregó. Prueba otra vez"

    let suggestions: [AccountsContents.Suggestion]
    let hasAddFailed: Bool
    let onAdd: (SuggestedAccount) -> Void
    let onAddOther: () -> Void

    var body: some View {
        Section {
            ForEach(suggestions, id: \.account, content: row)
            Button(action: onAddOther) {
                IconRow(symbolName: "plus", color: .secondary) {
                    Text(verbatim: "Otra")
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .accessibilityLabel(Text(verbatim: "Agregar otra"))
        } header: {
            if hasAddFailed {
                Label(Self.failure, systemImage: "exclamationmark.circle.fill")
                    .foregroundStyle(.red)
                    .accessibilityAddTraits(.isHeader)
            } else {
                SectionHeader(title: "Agregar con un toque")
            }
        }
        .neutralTint()
    }

    private func row(_ suggestion: AccountsContents.Suggestion) -> some View {
        let name = suggestion.account.name
        return Button {
            onAdd(suggestion.account)
        } label: {
            IconRow(symbolName: AccountLook.symbolName(of: suggestion.account.type), color: .secondary) {
                Text(verbatim: name)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Image(systemName: suggestion.isTapped ? "checkmark" : "plus")
                    .foregroundStyle(.secondary)
            }
        }
        .disabled(suggestion.isTapped)
        .accessibilityLabel(Text(verbatim: suggestion.isTapped ? "\(name), ya agregada" : "Agregar \(name)"))
    }
}

#if DEBUG
private struct SuggestionsPreview: View {
    var hasAddFailed = false

    var body: some View {
        List {
            SuggestionsSection(
                suggestions: [Account]().missingSuggestions.map {
                    AccountsContents.Suggestion(account: $0, isTapped: $0.name == "Plin")
                },
                hasAddFailed: hasAddFailed,
                onAdd: { _ in },
                onAddOther: {}
            )
        }
    }
}

#Preview("One tapped") {
    SuggestionsPreview()
}

#Preview("Not added") {
    SuggestionsPreview(hasAddFailed: true)
}

#Preview("Not added, largest text") {
    SuggestionsPreview(hasAddFailed: true)
        .dynamicTypeSize(.accessibility5)
}
#endif
