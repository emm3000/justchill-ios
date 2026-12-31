import CoreUI
import SwiftUI
import Testing
import UIKit

struct AppColorTests {
    @Test("each token has its dark and light value of ADR 022")
    func followsColorScheme() {
        #expect(darkAndLight(AppColor.accent) == ["C9F24B", "C9F24B"])
        #expect(darkAndLight(AppColor.onAccent) == ["14160A", "14160A"])
        #expect(darkAndLight(AppColor.income) == ["7BE3BC", "0A6647"])
        #expect(darkAndLight(AppColor.attention) == ["FFB454", "854800"])
    }

    private func darkAndLight(_ color: Color) -> [String] {
        [hex(of: color, in: .dark), hex(of: color, in: .light)]
    }

    private func hex(of color: Color, in style: UIUserInterfaceStyle) -> String {
        let resolved = UIColor(color).resolvedColor(with: UITraitCollection(userInterfaceStyle: style))
        var red: CGFloat = 0
        var green: CGFloat = 0
        var blue: CGFloat = 0
        resolved.getRed(&red, green: &green, blue: &blue, alpha: nil)
        return [red, green, blue]
            .map { String(format: "%02X", Int(($0 * 255).rounded())) }
            .joined()
    }
}
