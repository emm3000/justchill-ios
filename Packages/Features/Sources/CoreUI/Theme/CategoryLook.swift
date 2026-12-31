import CoreDomain
import SwiftUI

/// How a Category looks: the system colour and the system symbol behind the two names it stores.
public struct CategoryLook: Equatable, Sendable {
    /// A Movement with no Category: an icon, and no colour of its own.
    public static let noCategory = CategoryLook(color: .secondary, symbolName: "wallet.bifold.fill")

    public let color: Color
    public let symbolName: String

    private init(color: Color, symbolName: String) {
        self.color = color
        self.symbolName = symbolName
    }

    /// Nothing when either name is unknown.
    public init?(iconID: String, colorID: String) {
        guard let symbolName = Self.symbolNames[iconID], let color = Self.colors[colorID] else { return nil }
        self.init(color: color, symbolName: symbolName)
    }

    /// The one of `noCategory` with no Category, and when a name is unknown.
    public init(of category: CoreDomain.Category?) {
        self = category.flatMap { CategoryLook(iconID: $0.iconID, colorID: $0.colorID) } ?? .noCategory
    }

    private static let colors: [String: Color] = [
        "red": .red,
        "orange": .orange,
        "yellow": .yellow,
        "green": .green,
        "teal": .teal,
        "blue": .blue,
        "purple": .purple,
        "pink": .pink,
        "brown": .brown,
        "gray": .gray,
    ]

    private static let symbolNames = [
        "food": "fork.knife",
        "car": "car.fill",
        "groceries": "cart.fill",
        "party": "party.popper.fill",
        "home": "house.fill",
        "hospital": "cross.case.fill",
        "utilities": "bolt.fill",
        "clothes": "tshirt.fill",
        "education": "graduationcap.fill",
        "gift": "gift.fill",
        "wallet": "wallet.bifold.fill",
        "salary": "banknote.fill",
        "shopping": "bag.fill",
        "tips": "hand.thumbsup.fill",
    ]
}

#if DEBUG
/// One row for each icon, one column for each colour.
private struct CategoryLookSamples: View {
    private let iconIDs = [
        "food", "car", "groceries", "party", "home", "hospital", "utilities",
        "clothes", "education", "gift", "wallet", "salary", "shopping", "tips",
    ]
    private let colorIDs = [
        "red", "orange", "yellow", "green", "teal", "blue", "purple", "pink", "brown", "gray",
    ]

    var body: some View {
        Grid(horizontalSpacing: 8, verticalSpacing: 16) {
            ForEach(iconIDs, id: \.self) { iconID in
                GridRow {
                    ForEach(colorIDs, id: \.self) { colorID in
                        if let look = CategoryLook(iconID: iconID, colorID: colorID) {
                            Image(systemName: look.symbolName)
                                .foregroundStyle(look.color)
                        }
                    }
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
    }
}

#Preview("Dark") {
    CategoryLookSamples()
        .preferredColorScheme(.dark)
}

#Preview("Light") {
    CategoryLookSamples()
        .preferredColorScheme(.light)
}
#endif
