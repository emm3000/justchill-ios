import SwiftUI

extension View {
    /// Without it, controls take the system's blue, which is not one of the app's colours.
    public func neutralTint() -> some View {
        tint(.primary)
    }
}
