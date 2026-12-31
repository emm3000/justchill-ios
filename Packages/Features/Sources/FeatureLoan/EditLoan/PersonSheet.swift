import CoreDomain
import CoreUI
import SwiftUI

/// Whose debt it is: the known people, and "Otra persona" for anybody else. A tap chooses and closes, and saves nothing.
struct PersonSheet: View {
    let direction: LoanDirection
    /// What was already paid of the debt, which goes with it.
    let paid: Amount
    let pickedPerson: Person
    let people: [Person]
    let onPick: (Person) -> Void
    /// False when the name is refused.
    let onPickTyped: (String) -> Bool

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(people, id: \.key) { person in
                        ChoiceRow(person.name, isPicked: person.key == pickedPerson.key) { pick(person) }
                    }
                    NavigationLink {
                        TypedPersonForm(
                            question: direction.whoQuestionInFull,
                            people: people,
                            onPick: pick,
                            onPickTyped: { name in
                                guard onPickTyped(name) else { return false }
                                dismiss()
                                return true
                            }
                        )
                    } label: {
                        Text(verbatim: "Otra persona")
                    }
                } header: {
                    VStack(alignment: .leading, spacing: 8) {
                        QuestionHeader(question: direction.whoQuestionInFull)
                        if paid > .zero {
                            Text(verbatim: "Los \(MoneyText(paid).text) ya pagados se van con la deuda.")
                                .font(.subheadline)
                                .textCase(nil)
                        }
                    }
                }
            }
            .neutralTint()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { CloseButton { dismiss() } }
        }
    }

    private func pick(_ person: Person) {
        onPick(person)
        dismiss()
    }
}

/// "Otra persona" here. It is a new page each time, so it always starts empty.
private struct TypedPersonForm: View {
    private static let refusal = "Tú no puedes ser la otra persona"

    let question: String
    let people: [Person]
    let onPick: (Person) -> Void
    let onPickTyped: (String) -> Bool

    @State private var name = ""
    @State private var isRefused = false

    var body: some View {
        OtherPersonForm(
            question: question,
            name: $name,
            refusal: isRefused ? Self.refusal : nil,
            people: people.matching(name),
            doneTitle: "Listo",
            isNameBlank: name.withoutOuterSpaces.isEmpty,
            spokenName: \.name,
            onTap: onPick,
            onDone: finish
        )
        .onChange(of: name) { isRefused = false }
    }

    private func finish() {
        isRefused = !onPickTyped(name)
        if isRefused { AccessibilityNotification.Announcement(Self.refusal).post() }
    }
}

#if DEBUG
private struct PersonSheetSample: View {
    var direction = LoanDirection.lent
    var paidCents: Int64 = 5_500
    var names = ["Ana Torres", "Luis", "Rosa"]

    var body: some View {
        let people = names.map { Person(name: $0, key: PersonKey($0)) }
        PersonSheet(
            direction: direction,
            paid: (try? Amount(cents: paidCents)) ?? .zero,
            pickedPerson: people[0],
            people: people,
            onPick: { _ in },
            onPickTyped: { _ in false }
        )
    }
}

#Preview("With something paid") {
    PersonSheetSample()
}

#Preview("Borrowed, with nothing paid") {
    PersonSheetSample(direction: .borrowed, paidCents: 0)
}

#Preview("Very long name, largest text") {
    PersonSheetSample(names: [PreviewLoans.veryLongName, "Luis"])
        .dynamicTypeSize(.accessibility5)
}
#endif
