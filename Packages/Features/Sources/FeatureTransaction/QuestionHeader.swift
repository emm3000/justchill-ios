import SwiftUI

/// What a sheet asks, over its first section. The navigation bar would cut it short.
struct QuestionHeader: View {
    let question: String

    var body: some View {
        Text(verbatim: question)
            .font(.headline)
            .foregroundStyle(Color.primary)
            .textCase(nil)
    }
}

#if DEBUG
#Preview {
    List {
        Section {
            Text(verbatim: "Efectivo")
        } header: {
            QuestionHeader(question: "¿Con qué pagaste?")
        }
    }
}
#endif
