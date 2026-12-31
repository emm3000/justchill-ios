import SwiftUI

public struct GridFace: View {
    private let text: String
    private let symbolName: String?
    private let isPicked: Bool

    public init(_ text: String, symbolName: String? = nil, isPicked: Bool = false) {
        self.text = text
        self.symbolName = isPicked ? "checkmark" : symbolName
        self.isPicked = isPicked
    }

    public var body: some View {
        HStack(spacing: 4) {
            if let symbolName {
                Image(systemName: symbolName)
                    .foregroundStyle(isPicked ? .primary : .secondary)
                    .accessibilityHidden(true)
            }
            Text(verbatim: text)
                .multilineTextAlignment(.center)
        }
        .font(.subheadline)
        .fontWeight(isPicked ? .semibold : .regular)
        .padding(8)
        // As tall as the tallest of its row, which has the longest name.
        .frame(maxWidth: .infinity, minHeight: 52, maxHeight: .infinity)
        .background(
            isPicked ? AnyShapeStyle(.fill.secondary) : AnyShapeStyle(.fill.tertiary), in: .rect(cornerRadius: 12)
        )
        .contentShape(.rect)
    }
}

#if DEBUG
private struct GridFaceSamples: View {
    var body: some View {
        VStack {
            GridFace("Ana Torres")
            GridFace("Luis", isPicked: true)
            GridFace("Otra persona", symbolName: "plus")
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding()
    }
}

#Preview("Usual text") {
    GridFaceSamples()
}

#Preview("Largest text") {
    GridFaceSamples()
        .dynamicTypeSize(.accessibility5)
}
#endif
