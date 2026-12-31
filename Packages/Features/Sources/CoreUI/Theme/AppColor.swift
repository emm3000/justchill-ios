import SwiftUI
import UIKit

/// JustChill's own colours (ADR 022). Everything else is a system colour.
public enum AppColor {
    /// What the user does, and this Month. In light mode a fill under `onAccent`, or a line with a dark edge.
    public static let accent = Color(dark: 0xC9F24B, light: 0xC9F24B)
    /// Text over the accent.
    public static let onAccent = Color(dark: 0x14160A, light: 0x14160A)
    /// Money that came in, always with `+`.
    public static let income = Color(dark: 0x7BE3BC, light: 0x0A6647)
    /// Over the limit, or no Amount yet.
    public static let attention = Color(dark: 0xFFB454, light: 0x854800)
}

extension Color {
    fileprivate init(dark: UInt32, light: UInt32) {
        self.init(
            uiColor: UIColor { @Sendable traits in
                UIColor(rgb: traits.userInterfaceStyle == .dark ? dark : light)
            })
    }
}

extension UIColor {
    // The system may ask for a dynamic colour away from the main thread.
    nonisolated fileprivate convenience init(rgb: UInt32) {
        self.init(
            red: CGFloat((rgb >> 16) & 0xFF) / 255,
            green: CGFloat((rgb >> 8) & 0xFF) / 255,
            blue: CGFloat(rgb & 0xFF) / 255,
            alpha: 1)
    }
}

#if DEBUG
private struct AppColorSamples: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(verbatim: "accent, onAccent")
                .foregroundStyle(AppColor.onAccent)
                .padding()
                .background(AppColor.accent, in: .capsule)
            Text(verbatim: "+S/\u{00A0}1,234.56 income")
                .foregroundStyle(AppColor.income)
            Text(verbatim: "S/\u{00A0}1,234.56 attention")
                .foregroundStyle(AppColor.attention)
        }
        .padding()
        .background(Color(.systemBackground))
    }
}

#Preview("Dark") {
    AppColorSamples()
        .preferredColorScheme(.dark)
}

#Preview("Light") {
    AppColorSamples()
        .preferredColorScheme(.light)
}
#endif
