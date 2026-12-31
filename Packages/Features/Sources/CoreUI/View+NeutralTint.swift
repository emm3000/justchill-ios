import SwiftUI

extension View {
    public func neutralTint() -> some View {
        // Without it, controls take the system's blue, which is not one of the app's colours.
        tint(.primary)
    }
}
