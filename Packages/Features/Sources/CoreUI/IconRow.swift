import SwiftUI

/// A row that starts with an icon.
public struct IconRow<Content: View>: View {
    private let symbolName: String
    private let color: Color
    private let content: Content

    /// The symbols differ in width. One width for all keeps the titles in line.
    @ScaledMetric private var iconWidth: CGFloat = 28
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    public init(symbolName: String, color: Color, @ViewBuilder content: () -> Content) {
        self.symbolName = symbolName
        self.color = color
        self.content = content()
    }

    /// With large text, an icon beside the title would leave too little width for a word.
    private var layout: AnyLayout {
        dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: 12))
    }

    public var body: some View {
        layout {
            Image(systemName: symbolName)
                .foregroundStyle(color)
                .frame(width: dynamicTypeSize.isAccessibilitySize ? nil : iconWidth)
            content
        }
    }
}
