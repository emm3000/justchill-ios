import CoreDomain
import CoreUI
import SwiftUI

struct OtherPersonForm: View {
    let question: String
    @Binding var name: String
    let refusal: String?
    let people: [Person]
    let doneTitle: String
    let isNameBlank: Bool
    let spokenName: (Person) -> String
    let onTap: (Person) -> Void
    let onDone: () -> Void

    @FocusState private var isFocused: Bool

    var body: some View {
        Form {
            Section {
                TextField(text: $name, prompt: Text(verbatim: "ej. Ana")) {
                    Text(verbatim: "Nombre")
                }
                .focused($isFocused)
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()
            } header: {
                QuestionHeader(question: question)
            } footer: {
                if let refusal {
                    Text(verbatim: refusal)
                        .foregroundStyle(.red)
                }
            }
            if !people.isEmpty {
                Section {
                    ForEach(people, id: \.key, content: row)
                }
            }
        }
        .neutralTint()
        .safeAreaInset(edge: .bottom) {
            AccentButton(doneTitle, action: onDone)
                .disabled(isNameBlank)
                .padding()
        }
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { isFocused = true }
    }

    private func row(_ person: Person) -> some View {
        Button {
            onTap(person)
        } label: {
            Text(verbatim: person.name)
                .foregroundStyle(.primary)
        }
        .accessibilityLabel(Text(verbatim: spokenName(person)))
    }
}
