import SwiftUI

/// The main action of a screen, as wide as its place.
public struct AccentButton: View {
    private let title: String
    private let action: () -> Void

    public init(_ title: String, action: @escaping () -> Void) {
        self.title = title
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            Text(verbatim: title)
                .font(.headline)
                .foregroundStyle(AppColor.onAccent)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
        .tint(AppColor.accent)
    }
}

#if DEBUG
#Preview {
    VStack(spacing: 16) {
        AccentButton("Anotar") {}
        AccentButton("Guardar cambios") {}
            .disabled(true)
    }
    .padding()
}
#endif
