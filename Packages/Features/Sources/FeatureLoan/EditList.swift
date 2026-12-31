import CoreUI
import SwiftUI

struct EditList<Rows: View>: View {
    private static var answerID: String { "answer" }

    let answer: String?
    let answersGiven: Int
    let hasChanges: Bool
    let canSave: Bool
    let onSave: () -> Void
    let onForget: () -> Void
    @ViewBuilder let rows: Rows

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        ScrollViewReader { scroll in
            List {
                if scrollsAnswer, let line {
                    Section { line }
                        .listRowBackground(Color.clear)
                        .id(Self.answerID)
                }
                rows
            }
            .neutralTint()
            .safeAreaInset(edge: .bottom) {
                if hasChanges || pinnedLine != nil {
                    SaveChangesBar(
                        answer: pinnedLine,
                        hasChanges: hasChanges,
                        canSave: canSave,
                        onSave: onSave,
                        onForget: onForget
                    )
                }
            }
            .onChange(of: answersGiven) { scroll.scrollTo(Self.answerID, anchor: .top) }
        }
    }

    // With large text it would leave no room for the rows, so it goes over them.
    private var scrollsAnswer: Bool {
        dynamicTypeSize.isAccessibilitySize
    }

    private var pinnedLine: PadLine? {
        scrollsAnswer ? nil : line
    }

    private var line: PadLine? {
        answer.map { PadLine($0, tone: .failure) }
    }
}
