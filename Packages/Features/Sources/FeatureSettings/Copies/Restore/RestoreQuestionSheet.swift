import CoreDomain
import CoreUI
import SwiftUI

/// "¿Reemplazar todo lo de este teléfono?", with what comes, what is lost and a way to save it first.
struct RestoreQuestionSheet: View {
    let question: RestoreQuestion
    /// The copy and this phone.
    let sides: [QuestionSide]
    let onReplace: () -> Void
    let onSaveFirst: () -> Void
    let onCancel: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        List {
            Section {
                sidesRow
            } header: {
                Text(verbatim: "¿Reemplazar todo lo de este teléfono?")
                    .font(.title2.bold())
                    .foregroundStyle(Color.primary)
                    .textCase(nil)
                    .accessibilityAddTraits(.isHeader)
            }
            if let leftOutText = question.leftOutText {
                Section {
                    Text(verbatim: leftOutText)
                }
            }
            Section {
                lossRow
            }
            Section {
                SettingsRow(
                    title: "Guardar antes en un archivo", secondLine: question.savingLine, hint: "Guardar",
                    onOpen: onSaveFirst
                )
                .disabled(question.step != .waiting)
            }
            if dynamicTypeSize.isAccessibilitySize {
                Section {
                    buttons
                        .listRowBackground(Color.clear)
                        .listRowInsets(EdgeInsets())
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            // With large text they would cover what is lost.
            if !dynamicTypeSize.isAccessibilitySize {
                buttons
                    .padding()
                    .background(.bar)
            }
        }
        .interactiveDismissDisabled(question.step == .replacing)
        .readingAloud(question.answer?.text, count: question.answersGiven)
    }

    private var sidesRow: some View {
        let layout =
            dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 24))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 16))
        return layout {
            ForEach(sides, id: \.name, content: QuestionSideView.init)
        }
    }

    private var lossRow: some View {
        let loss = LossText(question.onlyOnPhone, isPhoneSaved: question.isPhoneSaved)
        return VStack(alignment: .leading, spacing: 8) {
            Text(verbatim: loss.sentence)
            if let linesTitle = loss.linesTitle {
                Text(verbatim: linesTitle)
            }
            ForEach(loss.lines, id: \.self) { line in
                Text(verbatim: line)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var buttons: some View {
        VStack(spacing: 12) {
            if let answer = question.answer {
                AnswerLine(text: answer.text)
                    .font(.headline)
            }
            Button(role: .destructive, action: onReplace) {
                Text(verbatim: "Reemplazar todo")
                    .frame(maxWidth: .infinity)
            }
            .tint(.red)
            .disabled(question.step != .waiting)
            Button(role: .cancel, action: onCancel) {
                Text(verbatim: "Cancelar")
                    .frame(maxWidth: .infinity)
            }
            .neutralTint()
            .disabled(question.step == .replacing)
        }
        .buttonStyle(.bordered)
        .controlSize(.large)
    }
}

#if DEBUG
private struct RestoreQuestionPreview: View {
    var question = PreviewCopies.question()

    var body: some View {
        Color.clear.sheet(isPresented: .constant(true)) {
            RestoreQuestionSheet(
                question: question, sides: QuestionSide.both(of: question, madeAt: "15 dic, 21:40"), onReplace: {},
                onSaveFirst: {}, onCancel: {})
        }
    }
}

#Preview("Phone in use") {
    RestoreQuestionPreview()
}

#Preview("Nothing is lost, and rows were left out") {
    RestoreQuestionPreview(question: PreviewCopies.question(over: .seeded, leftOutCount: 3))
}

#Preview("Saved first") {
    RestoreQuestionPreview(question: PreviewCopies.question { $0.finishSaving(.saved($0.phone), current: $0.phone) })
}

#Preview("Saving, or replacing") {
    RestoreQuestionPreview(question: PreviewCopies.question { $0.start(.replacing) })
}

#Preview("It changed meanwhile") {
    RestoreQuestionPreview(question: PreviewCopies.question { $0.refuseChanged(current: $0.phone) })
}

#Preview("Not saved") {
    RestoreQuestionPreview(
        question: PreviewCopies.question { $0.finishSaving(.failed(.copyNotSaved), current: $0.phone) })
}

#Preview("Not compared again") {
    RestoreQuestionPreview(question: PreviewCopies.question { $0.finishSaving(.cancelled, current: nil) })
}

#Preview("Not replaced") {
    RestoreQuestionPreview(question: PreviewCopies.question { $0.failReplacing() })
}

#Preview("Very long names") {
    RestoreQuestionPreview(question: PreviewCopies.question(over: PreviewCopies.phoneWithLongNames))
}

#Preview("Not replaced, very long names, largest text") {
    RestoreQuestionPreview(
        question: PreviewCopies.question(over: PreviewCopies.phoneWithLongNames) { $0.failReplacing() }
    )
    .dynamicTypeSize(.accessibility5)
}
#endif
