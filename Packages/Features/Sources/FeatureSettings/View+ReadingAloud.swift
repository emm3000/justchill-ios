import SwiftUI

extension View {
    /// VoiceOver reads `text` when it appears, and again each time that `count` goes up: the same answer can come twice.
    /// Under another page it waits until this one is back.
    func readingAloud(_ text: String?, count: Int) -> some View {
        modifier(ReadingAloud(text: text, count: count))
    }
}

private struct ReadingAloud: ViewModifier {
    private struct Answer: Equatable {
        let text: String?
        let count: Int
    }

    let text: String?
    let count: Int

    @State private var isOnScreen = false

    func body(content: Content) -> some View {
        content
            .onAppear { isOnScreen = true }
            .onDisappear { isOnScreen = false }
            .onChange(of: answer) {
                guard let text = answer.text else { return }
                var announcement = AttributedString(text)
                // Or what VoiceOver says of the dialog that closes would cut it off.
                announcement.accessibilitySpeechAnnouncementPriority = .high
                AccessibilityNotification.Announcement(announcement).post()
            }
    }

    private var answer: Answer {
        Answer(text: isOnScreen ? text : nil, count: count)
    }
}
