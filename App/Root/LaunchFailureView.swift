import CoreDomain
import CoreUI
import SwiftUI

/// In place of the whole app, when its data could not be opened.
struct LaunchFailureView: View {
    let failure: DomainError

    var body: some View {
        ContentUnavailableView {
            Label("No pudimos abrir tus datos", systemImage: "exclamationmark.triangle")
        } description: {
            Text(verbatim: failure.message)
            Text(verbatim: "Cierra la app y vuelve a abrirla.")
        }
    }
}

#if DEBUG
#Preview("Usual text") {
    LaunchFailureView(failure: .storageFailure)
}

#Preview("Largest text") {
    LaunchFailureView(failure: .storageFailure)
        .dynamicTypeSize(.accessibility5)
}
#endif
