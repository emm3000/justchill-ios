import SwiftUI

// Not the title of the navigation bar, which would cut the question short.
public struct QuestionHeader: View {
    private let question: String

    public init(question: String) {
        self.question = question
    }

    public var body: some View {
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
