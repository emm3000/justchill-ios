import CoreUI
import SwiftUI
import Testing
import UIKit

struct CategoryLookTests {
    @Test(
        "each colour name of the seed is the system colour of that name",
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
    func readsColorName(colorID: String, expected: Color) throws {
        let look = try #require(CategoryLook(iconID: "food", colorID: colorID))

        #expect(look.color == expected)
    }

    @Test(
        "each icon name of the seed is a symbol the system has",
        arguments: [
            "food", "car", "groceries", "party", "home", "hospital", "utilities",
            "clothes", "education", "gift", "wallet", "salary", "shopping", "tips",
        ])
    func readsIconName(iconID: String) throws {
        let look = try #require(CategoryLook(iconID: iconID, colorID: "blue"))

        #expect(UIImage(systemName: look.symbolName) != nil, "no system symbol is called \(look.symbolName)")
    }

    @Test(
        "an unknown name gives no look",
        arguments: [
            (iconID: "spaceship", colorID: "blue"),
            (iconID: "food", colorID: "ultraviolet"),
        ])
    func refusesUnknownName(iconID: String, colorID: String) {
        #expect(CategoryLook(iconID: iconID, colorID: colorID) == nil)
    }
}
