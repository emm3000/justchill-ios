import SwiftUI

extension View {
    /// In a row the message scrolls when the text is large. Without a fixed height the row cuts it off.
    public func fittingItsRow() -> some View {
        fixedSize(horizontal: false, vertical: true)
            .listRowBackground(Color.clear)
    }
}
