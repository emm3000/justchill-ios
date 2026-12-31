import SwiftUI

/// The details of a pad, side by side.
public struct PadDetailsRow: View {
    private let details: [PadDetail]

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    public init(details: [PadDetail]) {
        self.details = details
    }

    /// With large text, three side by side would cut their words.
    private var isStacked: Bool {
        dynamicTypeSize.isAccessibilitySize
    }

    private var layout: AnyLayout {
        isStacked ? AnyLayout(VStackLayout(spacing: 8)) : AnyLayout(HStackLayout(spacing: 8))
    }

    public var body: some View {
        layout {
            ForEach(details) { detail in
                Button(action: detail.onTap) {
                    DetailFace(detail: detail, fills: isStacked || detail.isLong)
                }
                .accessibilityLabel(Text(verbatim: detail.spokenText))
                .accessibilityHint(Text(verbatim: detail.hint))
            }
        }
        .buttonStyle(.plain)
    }
}

private struct DetailFace: View {
    let detail: PadDetail
    /// Takes all the width there is, not only what its words need.
    let fills: Bool

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: detail.symbolName)
                .foregroundStyle(.secondary)
            Text(verbatim: detail.text)
                // A note is up to 120 characters. Its sheet shows it whole.
                .lineLimit(detail.isLong ? 2 : nil)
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
    PadDetailsRow(details: [.day("Hoy") {}, .note("") {}])
        .padding()
}

#Preview("Changed, largest text") {
    PadDetailsRow(details: [.day("25 dic") {}, .note("Menú con Ana") {}])
        .padding()
        .dynamicTypeSize(.accessibility5)
}
#endif
