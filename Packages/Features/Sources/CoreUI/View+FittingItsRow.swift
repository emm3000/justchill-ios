import SwiftUI

extension View {
    public func fittingItsRow() -> some View {
        // In a row the message scrolls when the text is large, and without a fixed height the row cuts it off.
        fixedSize(horizontal: false, vertical: true)
            .listRowBackground(Color.clear)
    }
}
