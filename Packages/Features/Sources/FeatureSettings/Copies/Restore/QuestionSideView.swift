import SwiftUI

/// One side of the question, with each figure over its word. VoiceOver reads it as one stop.
struct QuestionSideView: View {
    let side: QuestionSide

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            VStack(alignment: .leading, spacing: 4) {
                Text(verbatim: side.name)
                    .font(.headline)
                Text(verbatim: side.moment)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            ForEach(side.figures, id: \.word) { figure in
                VStack(alignment: .leading, spacing: 0) {
                    Text(verbatim: figure.number)
                        .font(.title2.bold().monospacedDigit())
                    Text(verbatim: figure.word)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: side.spokenText))
    }
}
