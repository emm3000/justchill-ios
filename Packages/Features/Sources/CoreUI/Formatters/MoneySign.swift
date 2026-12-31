import SwiftUI

public enum MoneySign: Sendable {
    case unsigned
    case positive
    case negative

    public var tint: Color {
        switch self {
        case .positive: AppColor.income
        case .unsigned, .negative: .primary
        }
    }

    var symbol: String {
        switch self {
        case .unsigned: ""
        case .positive: "+"
        case .negative: "\u{2212}"
        }
    }

    var spokenWord: String? {
        switch self {
        case .unsigned: nil
        case .positive: "más"
        case .negative: "menos"
        }
    }
}
