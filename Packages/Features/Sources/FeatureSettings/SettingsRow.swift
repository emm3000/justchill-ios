import CoreUI
import SwiftUI

/// One row of Ajustes or of the pages behind it: its name, a second line, and a tap that opens something.
struct SettingsRow: View {
    let title: String
    let secondLine: String?
    /// What VoiceOver says that a tap does.
    let hint: String
    let onOpen: () -> Void

    var body: some View {
        Button(action: onOpen) {
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: title)
                if let secondLine {
                    Text(verbatim: secondLine)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
        }
        .neutralTint()
        .accessibilityHint(Text(verbatim: hint))
    }
}

#if DEBUG
private struct SettingsRowSamples: View {
    var body: some View {
        List {
            SettingsRow(title: "Con qué pagas", secondLine: "Yape, Efectivo y 2 más", hint: "Ver con qué pagas") {}
            SettingsRow(title: "Con qué pagas", secondLine: nil, hint: "Ver con qué pagas") {}
        }
    }
}

#Preview("Usual text") {
    SettingsRowSamples()
}

#Preview("Largest text") {
    SettingsRowSamples()
        .dynamicTypeSize(.accessibility5)
}
#endif
