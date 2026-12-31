import CoreDomain
import SwiftUI
import Testing
import UIKit

@testable import CoreUI

struct CategoryLookTests {
    @Test(
        "each colour name is the system colour of that name",
        arguments: [
            ("red", Color.red),
            ("orange", Color.orange),
            ("yellow", Color.yellow),
            ("green", Color.green),
            ("teal", Color.teal),
            ("blue", Color.blue),
            ("purple", Color.purple),
            ("pink", Color.pink),
            ("brown", Color.brown),
            ("gray", Color.gray),
        ])
    func readsColorName(colorID: String, expected: Color) {
        let look = CategoryLook(iconID: "food", colorID: colorID)

        #expect(look.color == expected)
    }

    @Test("each icon that can be chosen has a symbol of its own, and the system has it", arguments: CategoryIcon.all)
    func readsIconName(icon: CategoryIcon) {
        let look = CategoryLook(iconID: icon.id, colorID: "blue")

        #expect(look.symbolName != CategoryLook.unknownSymbolName)
        #expect(UIImage(systemName: look.symbolName) != nil, "no system symbol is called \(look.symbolName)")
    }

    @Test("no two icons share a symbol")
    func tellsIconsApart() {
        let symbolNames = CategoryIcon.all.map { CategoryLook(iconID: $0.id, colorID: "blue").symbolName }

        #expect(Set(symbolNames).count == CategoryIcon.all.count)
    }

    @Test("no Category looks like the wallet icon, with no colour of its own")
    func looksLikeWalletWithoutCategory() {
        let wallet = CategoryLook(iconID: "wallet", colorID: "gray")

        #expect(CategoryLook.noCategory.symbolName == wallet.symbolName)
        #expect(CategoryLook.noCategory.color == .secondary)
    }

    @Test("an icon that nobody knows is a tag, and keeps its colour")
    func showsUnknownIcon() {
        let look = CategoryLook(iconID: "spaceship", colorID: "teal")

        #expect(look.symbolName == "tag.fill")
        #expect(look.color == .teal)
        #expect(UIImage(systemName: look.symbolName) != nil)
    }

    @Test("a colour that nobody knows is gray, and keeps its icon")
    func showsUnknownColor() {
        let look = CategoryLook(iconID: "food", colorID: "ultraviolet")

        #expect(look.symbolName == "fork.knife")
        #expect(look.color == .gray)
    }
}
