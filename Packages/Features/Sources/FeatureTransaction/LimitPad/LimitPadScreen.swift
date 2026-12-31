import CoreDomain
import CoreUI
import SwiftUI

/// Asks how much to spend at most in a Month.
public struct LimitPadScreen: View {
    private static let couldNotRead = "No pudimos leer tu límite"

    @State private var model: LimitPadModel
    @State private var scrollPosition = ScrollPosition(edge: .bottom)
    @Environment(\.scenePhase) private var scenePhase

    private let onLeave: () -> Void

    /// `onLeave` can arrive after the person went back: a write that has started finishes.
    public init(model: LimitPadModel, onLeave: @escaping () -> Void) {
        _model = State(initialValue: model)
        self.onLeave = onLeave
    }

    public var body: some View {
        page
            .navigationBarTitleDisplayMode(.inline)
            .task(id: model.readRequest) { await model.observe() }
            .task {
                for await _ in NotificationCenter.default.messages(of: Calendar.self, for: .calendarDayChanged) {
                    model.dayChanged()
                }
            }
            .onChange(of: scenePhase) { _, scenePhase in
                if scenePhase == .active { model.dayChanged() }
            }
            .onChange(of: model.failedReads) { announce(Self.couldNotRead) }
            .onChange(of: model.failedTries) { readNote() }
    }

    @ViewBuilder
    private var page: some View {
        switch model.phase {
        case .loading:
            WaitIndicator()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        case .loaded(let contents):
            pad(of: contents)
                .disabled(!model.acceptsTaps)
        case .failed:
            CouldNotReadView(Self.couldNotRead, onRetry: model.readAgain)
        }
    }

    private func pad(of contents: LimitPadContents) -> some View {
        VStack(spacing: 16) {
            ScrollView {
                VStack(spacing: 16) {
                    question(of: contents)
                    TypedAmountLine(typedAmount: model.typedAmount)
                    PadLine(contents.text(of: model.note), tone: model.note.tone)
                }
                .frame(maxWidth: .infinity)
            }
            // With large text not all of it fits, and the Amount and the note are at the bottom.
            .scrollPosition($scrollPosition)
            .defaultScrollAnchor(.bottom, for: .initialOffset)
            .scrollBounceBehavior(.basedOnSize)
            AmountKeypad(hasDecimalPoint: false, onKey: press, onClear: clear)
            VStack(spacing: 8) {
                AccentButton("Usar este límite", action: save)
                Button(contents.otherAction) { contents.hasLimit ? remove() : onLeave() }
                    .buttonStyle(.bordered)
                    .controlSize(.large)
                    .neutralTint()
            }
        }
        .padding([.horizontal, .bottom])
    }

    private func question(of contents: LimitPadContents) -> some View {
        VStack(spacing: 8) {
            Text(verbatim: "¿Cuánto quieres gastar al mes?")
                .font(.title2.bold())
                .accessibilityAddTraits(.isHeader)
            if let hint = contents.hint {
                Text(verbatim: hint)
                    .foregroundStyle(.secondary)
            }
        }
        .multilineTextAlignment(.center)
    }

    private func press(_ key: AmountKeypadKey) {
        model.press(key)
        announce(model.typedAmount.spokenText)
    }

    private func clear() {
        model.clear()
        announce(model.typedAmount.spokenText)
    }

    private func save() {
        Task {
            if await model.save() { onLeave() }
        }
    }

    private func remove() {
        Task {
            if await model.remove() { onLeave() }
        }
    }

    private func readNote() {
        guard case .loaded(let contents) = model.phase else { return }
        scrollPosition.scrollTo(edge: .bottom)
        announce(contents.text(of: model.note))
    }

    private func announce(_ text: String) {
        AccessibilityNotification.Announcement(text).post()
    }
}

#if DEBUG
import CoreTesting

private struct LimitPadPreview: View {
    enum Tap {
        case save, remove
    }

    var movements = PreviewLedger.repository(PreviewLedger.spends)
    var tap: Tap?
    var writeFailure: DomainError?
    /// Nothing that is written ends.
    var writesForever = false

    @State private var model: LimitPadModel?

    var body: some View {
        NavigationStack {
            if let model {
                LimitPadScreen(model: model, onLeave: {})
            }
        }
        .task { await openPad() }
    }

    private func openPad() async {
        let clock = FixedClock(now: PreviewLedger.noon)
        let model = LimitPadModel(
            movements: movements,
            limits: InMemoryMonthlyLimitRepository(
                clock: clock, timeZone: .gmt, writeFailure: writeFailure,
                writeGate: writesForever ? AsyncStream.makeStream(of: Void.self).stream : nil),
            clock: clock,
            timeZone: .gmt
        )
        self.model = model
        switch tap {
        case nil: break
        case .save: _ = await model.save()
        case .remove: _ = await model.remove()
        }
    }
}

#Preview("No limit yet") {
    LimitPadPreview()
}

#Preview("No limit yet, nothing spent before") {
    LimitPadPreview(movements: PreviewLedger.repository([]))
}

#Preview("With a limit") {
    LimitPadPreview(movements: PreviewLedger.repository(PreviewLedger.spends, limitCents: 180_000))
}

#Preview("Nothing typed, refused") {
    LimitPadPreview(tap: .save)
}

#Preview("Not removed") {
    LimitPadPreview(
        movements: PreviewLedger.repository(PreviewLedger.spends, limitCents: 180_000), tap: .remove,
        writeFailure: .storageFailure)
}

#Preview("Removing") {
    LimitPadPreview(
        movements: PreviewLedger.repository(PreviewLedger.spends, limitCents: 180_000), tap: .remove,
        writesForever: true)
}

#Preview("Loading") {
    LimitPadPreview(movements: PreviewLedger.repository([], withholdsLedgerReads: true))
}

#Preview("Could not be read") {
    LimitPadPreview(movements: PreviewLedger.repository([], ledgerFailure: .storageFailure))
}

#Preview("Largest text") {
    LimitPadPreview(
        movements: PreviewLedger.repository(PreviewLedger.spends, limitCents: 999_999_900), tap: .remove,
        writeFailure: .storageFailure
    )
    .dynamicTypeSize(.accessibility5)
}
#endif
