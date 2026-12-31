import SwiftUI

/// Why nothing was written, or what did not fit.
struct AnswerLine: View {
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
