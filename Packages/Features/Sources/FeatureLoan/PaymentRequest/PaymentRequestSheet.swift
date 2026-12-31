import CoreDomain
import CoreUI
import SwiftUI
import UIKit

/// "Pedirle la plata": the message that asks for it, to send from another app or to copy.
struct PaymentRequestSheet: View {
    let request: PaymentRequest
    let today: Day
    let onCopied: () -> Void

    /// Gone with the sheet, so the next one is written from the debts again.
    @State private var message = RequestMessage()
    @State private var isChanging = false
    @FocusState private var isFocused: Bool
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    if isChanging {
                        field
                    } else {
                        Text(verbatim: text)
                            .textSelection(.enabled)
                        Button("Cambiar el texto") {
                            isChanging = true
                            isFocused = true
                        }
                    }
                } header: {
                    VStack(alignment: .leading, spacing: 8) {
                        // Not in the bar, which would cut a long name.
                        QuestionHeader(question: "Pídele la plata a \(request.person.name)")
                        Text(verbatim: "Tú eliges por dónde mandarlo. Nada sale sin que lo envíes.")
                            .font(.subheadline)
                            .textCase(nil)
                    }
                }
                Section {
                    ShareLink(item: text) {
                        Text(verbatim: "Enviar por…")
                    }
                    Button("Copiar", action: copy)
                }
                .disabled(!message.canBeSent(from: written))
            }
            .neutralTint()
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { CloseButton { dismiss() } }
        }
    }

    private var field: some View {
        TextField(
            text: Binding(get: { text }, set: { message.change(to: $0, from: written) }),
            prompt: Text(verbatim: "Mensaje"),
            axis: .vertical
        ) {
            Text(verbatim: "Mensaje")
        }
        .focused($isFocused)
    }

    private var written: String {
        request.text(today: today)
    }

    private var text: String {
        message.text(from: written)
    }

    private func copy() {
        UIPasteboard.general.string = text
        dismiss()
        onCopied()
    }
}

#if DEBUG
extension PaymentRequestSheet {
    /// With its field open and that text in it.
    fileprivate init(request: PaymentRequest, today: Day, typed: String) {
        self.init(request: request, today: today, onCopied: {})
        var changed = RequestMessage()
        changed.change(to: typed, from: request.text(today: today))
        _message = State(initialValue: changed)
        _isChanging = State(initialValue: true)
    }
}

private struct PaymentRequestSample: View {
    var loans = PreviewLoans.ana
    /// Nil with the field closed.
    var typed: String?

    var body: some View {
        if let lent = LoanLedger(loans).people(owing: .lent).first, let request = PaymentRequest(for: lent) {
            let today = Day(PreviewLoans.clock.now, in: .gmt)
            if let typed {
                PaymentRequestSheet(request: request, today: today, typed: typed)
            } else {
                PaymentRequestSheet(request: request, today: today, onCopied: {})
            }
        }
    }
}

#Preview("Usual text") {
    PaymentRequestSample()
}

#Preview("Changing the text") {
    PaymentRequestSample(typed: "Hola, Ana. ¿Me pagas lo del concierto?")
}

#Preview("With no text") {
    PaymentRequestSample(typed: "")
}

#Preview("Very long name") {
    PaymentRequestSample(loans: PreviewLoans.longName)
}

#Preview("Largest text") {
    PaymentRequestSample()
        .dynamicTypeSize(.accessibility5)
}
#endif
