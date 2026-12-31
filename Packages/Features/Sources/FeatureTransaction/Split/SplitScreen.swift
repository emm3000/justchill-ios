import CoreDomain
import CoreUI
import SwiftUI

public struct SplitScreen: View {
    private struct OpenShare: Identifiable {
        let id: PersonKey
    }

    private static var answerID: String { "answer" }
    private static let couldNotRead = "No pudimos leer este gasto"
    private static let saveFailed = "No se guardó. Prueba otra vez"
    private static let pauseThatEndsTyping = Duration.seconds(1)

    @State private var model: SplitModel
    @State private var openShare: OpenShare?
    @State private var voice = AnswerVoice()
    @FocusState private var isNameFocused: Bool
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private let onSaved: (Split) -> Void
    private let onGone: () -> Void

    public init(model: SplitModel, onSaved: @escaping (Split) -> Void, onGone: @escaping () -> Void) {
        _model = State(initialValue: model)
        self.onSaved = onSaved
        self.onGone = onGone
    }

    public var body: some View {
        // Without a stable container, `.task` can end for good when the page goes from loading to loaded.
        ZStack { page }
            .navigationTitle(Text(verbatim: "Repartir"))
            .navigationBarTitleDisplayMode(.inline)
            .askingBeforeLeaving(
                hasChanges: model.hasChanges, acceptsTaps: model.acceptsTaps,
                lossWarning: "Se pierde el reparto. El gasto queda como estaba."
            )
            .sheet(item: $openShare, onDismiss: { voice.uncover(saying: spokenAnswer) }, content: sheet)
            .onChange(of: model.contents) { closeLostShare() }
            .onChange(of: model.phase == .gone) { _, isGone in
                if isGone { onGone() }
            }
            .onChange(of: model.refusedNames) { announce(model.nameRefusal?.text) }
            .onChange(of: model.failedReads) { announce(Self.couldNotRead) }
            .task(id: model.answer) { await sayAnswer() }
            .task(id: model.readAttempt) { await model.observe() }
    }

    @ViewBuilder
    private var page: some View {
        switch model.phase {
        case .loading:
            WaitIndicator()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .loaded(let contents):
            details(of: contents)
                .disabled(!model.acceptsTaps)
        case .gone:
            Color.clear
        case .failed:
            CouldNotReadView(Self.couldNotRead, onRetry: model.readAgain)
        }
    }

    private func details(of contents: SplitContents) -> some View {
        ScrollViewReader { scroll in
            List {
                if scrollsAnswer {
                    Section { answerLines }
                        .listRowBackground(Color.clear)
                        .id(Self.answerID)
                }
                Section { summary(of: contents) }
                    .listRowBackground(Color.clear)
                nameSection(contents.knownPeople)
                sharesSection(of: contents)
            }
            .neutralTint()
            .scrollDismissesKeyboard(.interactively)
            .safeAreaInset(edge: .bottom) {
                VStack(spacing: 12) {
                    if !scrollsAnswer { answerLines }
                    AccentButton("Guardar el reparto", action: save)
                        .disabled(model.split == nil)
                }
                .padding()
                .background(.bar)
            }
            .onChange(of: model.answer.given) { scroll.scrollTo(Self.answerID, anchor: .top) }
        }
    }

    private var scrollsAnswer: Bool {
        dynamicTypeSize.isAccessibilitySize
    }

    @ViewBuilder
    private var answerLines: some View {
        let answer = model.answer
        if answer.hasSaveFailed || answer.line != nil {
            VStack(spacing: 8) {
                if answer.hasSaveFailed { PadLine(Self.saveFailed, tone: .failure) }
                if let line = answer.line { PadLine(line.text, tone: line.tone) }
            }
            .frame(maxWidth: .infinity)
        }
    }

    private func summary(of contents: SplitContents) -> some View {
        VStack(spacing: 4) {
            Text(verbatim: contents.name)
                .font(.headline)
            Text(verbatim: MoneyText(contents.spend.amount).text)
                .font(.largeTitle.bold())
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.5)
            Text(verbatim: contents.amongText)
                .foregroundStyle(.secondary)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
    }

    private func nameSection(_ knownPeople: [SplitContents.KnownPerson]) -> some View {
        Section {
            HStack(spacing: 12) {
                TextField(
                    text: Binding(get: { model.typedName }, set: model.changeName),
                    prompt: Text(verbatim: "ej. María")
                ) {
                    Text(verbatim: "Agregar a alguien")
                }
                .focused($isNameFocused)
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()
                .submitLabel(.done)
                .onSubmit(addTyped)
                if model.isNameTyped {
                    Button("Agregar", action: addTyped)
                        .buttonStyle(.borderless)
                        .accessibilityLabel(Text(verbatim: "Agregar a \(model.typedName.withoutOuterSpaces)"))
                }
            }
            if !knownPeople.isEmpty {
                KnownPeopleGrid(people: knownPeople, onTap: model.toggle)
                    .padding(.vertical, 4)
            }
        } header: {
            QuestionHeader(question: "Agregar a alguien")
        } footer: {
            if let refusal = model.nameRefusal {
                Text(verbatim: refusal.text)
                    .foregroundStyle(.red)
            }
        }
    }

    private func sharesSection(of contents: SplitContents) -> some View {
        Section {
            AmountLine(money: MoneyText(contents.shares.own)) { Text(verbatim: "Tú") }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: "Tú, \(MoneyText(contents.shares.own).text)"))
            ForEach(contents.shares.others, id: \.person.key) { share in
                ShareRow(
                    share: share,
                    onChange: { open(share) },
                    onRemove: { model.remove(share.person.key) }
                )
            }
            if contents.hasChangedShare {
                Button("Partes iguales", action: model.makeSharesEqual)
            }
        } footer: {
            if let split = model.split {
                Text(verbatim: split.wayBackText)
            }
        }
    }

    @ViewBuilder
    private func sheet(_ open: OpenShare) -> some View {
        if let contents = model.contents, let share = contents.share(of: open.id) {
            AmountSheet(
                question: "¿Cuánto le toca a \(share.person.name)?",
                lineUnderQuestion: "El gasto fue de \(MoneyText(contents.spend.amount).text).",
                amount: share.amount,
                onChange: { model.changeShare(of: open.id, to: $0) }
            )
        }
    }

    private func open(_ share: Share) {
        model.reviewShares()
        voice.cover()
        openShare = OpenShare(id: share.person.key)
    }

    private func closeLostShare() {
        guard let openShare, model.contents?.share(of: openShare.id) == nil else { return }
        self.openShare = nil
    }

    private func addTyped() {
        model.addTyped()
        isNameFocused = model.nameRefusal != nil
    }

    private func save() {
        Task {
            if let split = await model.save() { onSaved(split) }
        }
    }

    private func sayAnswer() async {
        // The failure it had leaves with the new try, and what is left was said before.
        guard model.acceptsTaps else { return }
        if case .nameNotAdded = model.answer.line {
            try? await Task.sleep(for: Self.pauseThatEndsTyping)
            guard !Task.isCancelled else { return }
        }
        voice.say(spokenAnswer)
    }

    private var spokenAnswer: String? {
        let answer = model.answer
        let texts = [answer.hasSaveFailed ? Self.saveFailed : nil, answer.line?.text].compactMap(\.self)
        return texts.isEmpty ? nil : texts.joined(separator: ". ")
    }

    private func announce(_ text: String?) {
        guard let text else { return }
        AccessibilityNotification.Announcement(text).post()
    }
}

#if DEBUG
import CoreTesting

private struct SplitPreview: View {
    private static let account = Account(id: AccountID("yape"), name: "Yape", type: .wallet)

    var cents: Int64 = 8_000
    var note = "Almuerzo"
    var isStored = true
    var knownNames = ["Ana Torres", "Luis", "Rosa"]
    var writeFailure: DomainError?
    var neverEndsWriting = false
    var withholdsLedger = false
    var ledgerFailure: DomainError?
    var act: (SplitModel, InMemoryMovementRepository) async -> Void = { _, _ in }

    @State private var model: SplitModel?

    var body: some View {
        NavigationStack {
            if let model { SplitScreen(model: model, onSaved: { _ in }, onGone: {}) }
        }
        .task {
            let movements = InMemoryMovementRepository(
                movements: isStored ? [spend] : [], writeFailure: writeFailure,
                writeGate: neverEndsWriting ? AsyncStream { _ in } : nil)
            let model = makeModel(movements)
            self.model = model
            for await isRead in Observations({ model.contents != nil }) where isRead {
                await act(model, movements)
                return
            }
        }
    }

    var spend: Movement {
        Movement(
            id: MovementID("lunch"), type: .spend, amount: (try? Amount(cents: cents)) ?? .zero, description: note,
            occurredAt: OccurredAt(PreviewLedger.noon, in: .gmt), accountID: Self.account.id,
            categoryID: PreviewLedger.food.id)
    }

    private func makeModel(_ movements: InMemoryMovementRepository) -> SplitModel {
        let clock = FixedClock(now: PreviewLedger.noon)
        let known = knownNames.enumerated().compactMap { index, name in
            try? LoanWithPayments.fixture("\(index)", person: name, cents: 5_000, on: "2026-12-01")
        }
        return SplitModel(
            movementID: spend.id,
            movements: movements,
            loans: InMemoryLoanRepository(
                loans: known, clock: clock, timeZone: .gmt, ledgerFailure: ledgerFailure,
                withholdsLedger: withholdsLedger),
            accounts: InMemoryAccountRepository(accounts: [Self.account]),
            categories: InMemoryCategoryRepository(categories: [PreviewLedger.food], clock: clock),
            clock: clock,
            timeZone: .gmt
        )
    }
}

extension SplitModel {
    fileprivate static let veryLongName = "María Fernanda de los Ángeles Quispe Huamán de Villanueva"

    fileprivate func add(_ names: String...) {
        for name in names {
            changeName(to: name)
            addTyped()
        }
    }
}

#Preview("Nobody yet") {
    SplitPreview()
}

#Preview("In equal parts") {
    SplitPreview { model, _ in model.add("Ana Torres", "Beto", "Caro") }
}

#Preview("In different parts") {
    SplitPreview(cents: 4_500) { model, _ in
        model.add("Ana Torres", "Luis")
        model.changeShare(of: PersonKey("Ana Torres"), to: (try? Amount(cents: 2_000)) ?? .zero)
    }
}

#Preview("A name not added") {
    SplitPreview { model, _ in
        model.add("Ana Torres")
        model.changeName(to: "María")
    }
}

#Preview("A name refused") {
    SplitPreview { model, _ in model.add("Ana Torres", "ana torres") }
}

#Preview("Parts above the Spend") {
    SplitPreview { model, _ in
        model.add("Ana Torres", "Beto")
        model.changeShare(of: PersonKey("Ana Torres"), to: (try? Amount(cents: 8_001)) ?? .zero)
    }
}

#Preview("The Spend changed") {
    SplitPreview { model, movements in
        model.add("Ana Torres")
        movements.changeElsewhere(SplitPreview(cents: 9_000).spend)
    }
}

#Preview("Not saved") {
    SplitPreview(writeFailure: .storageFailure) { model, _ in
        model.add("Ana Torres")
        _ = await model.save()
    }
}

#Preview("Dated after today") {
    SplitPreview(writeFailure: .occurredAfterToday) { model, _ in
        model.add("Ana Torres")
        _ = await model.save()
    }
}

#Preview("Saving") {
    SplitPreview(neverEndsWriting: true) { model, _ in
        model.add("Ana Torres")
        _ = await model.save()
    }
}

#Preview("Loading") {
    SplitPreview(withholdsLedger: true)
}

#Preview("Could not be read") {
    SplitPreview(ledgerFailure: .storageFailure)
}

#Preview("Many people, a very long name") {
    SplitPreview(
        cents: 999_999_999, note: "La mitad del alquiler del departamento de la playa",
        knownNames: [SplitModel.veryLongName] + (1...20).map { "Persona \($0)" }
    ) { model, _ in
        model.add(SplitModel.veryLongName)
        for number in 1...12 { model.add("Persona \(number)") }
    }
}

#Preview("Largest text") {
    SplitPreview { model, _ in model.add("Ana Torres", SplitModel.veryLongName) }
        .dynamicTypeSize(.accessibility5)
}
#endif
