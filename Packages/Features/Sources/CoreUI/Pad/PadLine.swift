import SwiftUI

/// The one line of a pad that asks, or answers a tap that could not save.
public struct PadLine: View {
    public enum Tone: CaseIterable, Sendable {
        /// Nothing to do yet.
        case quiet
        case normal
        /// Something is missing.
        case attention
        case failure
    }

    private let text: String
    private let tone: Tone

    public init(_ text: String, tone: Tone) {
        self.text = text
        self.tone = tone
    }

    public var body: some View {
        HStack(spacing: 8) {
            // Without it only the colour would tell the answer from the question.
            if tone == .attention || tone == .failure {
                Image(systemName: "exclamationmark.circle.fill")
                    .accessibilityHidden(true)
            }
            Text(verbatim: text)
        }
        .font(.headline)
        .foregroundStyle(color)
        .multilineTextAlignment(.center)
    }

    private var color: Color {
        switch tone {
        case .quiet: .secondary
        case .normal: .primary
        case .attention: AppColor.attention
        case .failure: .red
        }
    }
}

#if DEBUG
#Preview {
    VStack(spacing: 16) {
        ForEach(PadLine.Tone.allCases, id: \.self) { tone in
            PadLine("¿Cuánto fue?", tone: tone)
        }
    }
    .padding()
}
#endif
