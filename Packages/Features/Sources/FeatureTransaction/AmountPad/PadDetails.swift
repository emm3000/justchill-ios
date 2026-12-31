import SwiftUI

/// The Account, the day and the note a tap would save with. Each one opens its choice.
struct PadDetails: View {
    /// Nil when there is no Account.
    let accountName: String?
    let dayText: String
    let note: String
    let onAccount: () -> Void
    let onDay: () -> Void
    let onNote: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// With large text, three side by side would cut their words.
    private var isStacked: Bool {
        dynamicTypeSize.isAccessibilitySize
    }

    private var layout: AnyLayout {
        isStacked ? AnyLayout(VStackLayout(spacing: 8)) : AnyLayout(HStackLayout(spacing: 8))
    }

    var body: some View {
        layout {
            if let accountName {
                Button(action: onAccount) {
                    DetailFace(text: accountName, symbolName: "creditcard", fills: isStacked)
                }
                .accessibilityLabel(Text(verbatim: "Con qué: \(accountName)"))
                .accessibilityHint(Text(verbatim: "Cambiar con qué"))
            }
            Button(action: onDay) {
                DetailFace(text: dayText, symbolName: "calendar", fills: isStacked)
            }
            .accessibilityLabel(Text(verbatim: spokenDay))
            .accessibilityHint(Text(verbatim: "Cambiar el día"))
            Button(action: onNote) {
                // The other two are short, so the note takes what they leave.
                DetailFace(text: note.isEmpty ? "Nota" : note, symbolName: "note.text", fills: true)
                    // A note is up to 120 characters. Its sheet shows it whole.
                    .lineLimit(2)
            }
            .accessibilityLabel(Text(verbatim: spokenNote))
            .accessibilityHint(Text(verbatim: note.isEmpty ? "" : "Cambiar la nota"))
        }
        .buttonStyle(.plain)
    }

    var spokenDay: String {
        "Cuándo: \(dayText.lowercased())"
    }

    var spokenNote: String {
        note.isEmpty ? "Agregar una nota" : "Nota: \(note)"
    }
}

private struct DetailFace: View {
    let text: String
    let symbolName: String
    /// Takes all the width there is, not only what its words need.
    let fills: Bool

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: symbolName)
                .foregroundStyle(.secondary)
            Text(verbatim: text)
        }
        .font(.subheadline)
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .frame(minWidth: 44, maxWidth: fills ? .infinity : nil, minHeight: 44)
        .background(.fill.tertiary, in: .rect(cornerRadius: 12))
        .contentShape(.rect)
    }
}

#if DEBUG
#Preview("Untouched") {
    PadDetails(accountName: "Efectivo", dayText: "Hoy", note: "", onAccount: {}, onDay: {}, onNote: {})
        .padding()
}

#Preview("Changed, largest text") {
    PadDetails(
        accountName: "BCP", dayText: "25 dic", note: "Menú con Ana", onAccount: {}, onDay: {}, onNote: {}
    )
    .padding()
    .dynamicTypeSize(.accessibility5)
}
#endif
