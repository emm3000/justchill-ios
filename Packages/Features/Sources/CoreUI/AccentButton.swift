import SwiftUI

public struct AccentButton: View {
    private let title: String
    private let action: () -> Void

    @Environment(\.isEnabled) private var isEnabled

    public init(_ title: String, action: @escaping () -> Void) {
        self.title = title
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            Text(verbatim: title)
                .font(.headline)
                // On the system's fill for a disabled button, `.secondary` is too faint and `onAccent` cannot be read.
                .foregroundStyle(isEnabled ? AppColor.onAccent : .primary.opacity(0.6))
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
        .tint(AppColor.accent)
        // Disabled, the system lets what is behind show through.
        .background(Color(.systemBackground), in: .capsule)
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
