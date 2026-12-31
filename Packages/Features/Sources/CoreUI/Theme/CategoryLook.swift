import CoreDomain
import SwiftUI

/// How a Category looks: the system colour and the system symbol behind the two names it stores.
/// `docs/product/categories.md`, "Colours" and "Icons".
public struct CategoryLook: Equatable, Sendable {
    /// A Movement with no Category: an icon, and no colour of its own.
    public static let noCategory = CategoryLook(color: .secondary, symbolName: "wallet.bifold.fill")
    /// An icon that only a newer app knows. It cannot be chosen.
    static let unknownSymbolName = "tag.fill"

    public let color: Color
    public let symbolName: String

    private init(color: Color, symbolName: String) {
        self.color = color
        self.symbolName = symbolName
    }

    /// An unknown icon keeps the colour, and an unknown colour keeps the icon.
    public init(iconID: String, colorID: String) {
        self.init(
            color: Self.color(of: CategoryColor(colorID: colorID)),
            symbolName: Self.symbolNames[iconID] ?? Self.unknownSymbolName)
    }

    /// The one of `noCategory` with no Category.
    public init(of category: CoreDomain.Category?) {
        self = category.map { CategoryLook(iconID: $0.iconID, colorID: $0.colorID) } ?? .noCategory
    }

    public static func color(of color: CategoryColor) -> Color {
        switch color {
        case .red: .red
        case .orange: .orange
        case .yellow: .yellow
        case .green: .green
        case .teal: .teal
        case .blue: .blue
        case .purple: .purple
        case .pink: .pink
        case .brown: .brown
        case .gray: .gray
        }
    }

    private static let symbolNames = [
        "food": "fork.knife",
        "fast_food": "takeoutbag.and.cup.and.straw.fill",
        "coffee": "cup.and.saucer.fill",
        "bar": "wineglass.fill",
        "pizza": "oven.fill",
        "ice_cream": "snowflake",
        "bakery": "birthday.cake.fill",
        "groceries": "cart.fill",
        "water": "waterbottle.fill",
        "home": "house.fill",
        "rent": "key.fill",
        "mortgage": "building.columns.fill",
        "furniture": "sofa.fill",
        "repairs": "wrench.adjustable.fill",
        "cleaning": "bubbles.and.sparkles.fill",
        "utilities": "bolt.fill",
        "water_service": "spigot.fill",
        "internet": "wifi",
        "car": "car.fill",
        "taxi": "car.side.fill",
        "bus": "bus.fill",
        "train": "tram.fill",
        "bike": "bicycle",
        "fuel": "fuelpump.fill",
        "parking": "parkingsign.circle.fill",
        "flight": "airplane",
        "ship": "ferry.fill",
        "shopping": "bag.fill",
        "clothes": "tshirt.fill",
        "shoes": "shoe.fill",
        "electronics": "headphones",
        "phone": "smartphone",
        "computer": "desktopcomputer",
        "gift": "gift.fill",
        "games": "gamecontroller.fill",
        "movies": "movieclapper.fill",
        "music": "music.note",
        "concert": "music.microphone",
        "books": "book.fill",
        "streaming": "play.tv.fill",
        "party": "party.popper.fill",
        "hospital": "cross.case.fill",
        "pharmacy": "pills.fill",
        "fitness": "dumbbell.fill",
        "mental_health": "brain.fill",
        "dental": "mouth.fill",
        "salary": "banknote.fill",
        "freelance": "laptopcomputer",
        "business": "briefcase.fill",
        "bonus": "star.fill",
        "tips": "hand.thumbsup.fill",
        "taxes": "receipt.fill",
        "credit_card": "creditcard.fill",
        "savings": "tray.and.arrow.down.fill",
        "investment": "chart.line.uptrend.xyaxis",
        "loan": "arrow.left.arrow.right",
        "insurance": "umbrella.fill",
        "wallet": "wallet.bifold.fill",
        "family": "figure.2.and.child.holdinghands",
        "baby": "stroller.fill",
        "pets": "pawprint.fill",
        "beauty": "comb.fill",
        "education": "graduationcap.fill",
        "dating": "heart.fill",
        "tools": "hammer.fill",
        "subscriptions": "repeat",
        "cloud": "cloud.fill",
        "security": "shield.fill",
        "documents": "document.fill",
        "settings": "gearshape.fill",
    ]
}

#if DEBUG
/// Every icon, each in the next of the ten colours, and the one that nobody knows.
private struct CategoryLookSamples: View {
    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 44))], spacing: 16) {
            ForEach(Array((CategoryIcon.all.map(\.id) + ["spaceship"]).enumerated()), id: \.element) { index, iconID in
                let color = CategoryColor.allCases[index % CategoryColor.allCases.count]
                let look = CategoryLook(iconID: iconID, colorID: color.rawValue)
                Image(systemName: look.symbolName)
                    .font(.title3)
                    .foregroundStyle(look.color)
            }
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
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
