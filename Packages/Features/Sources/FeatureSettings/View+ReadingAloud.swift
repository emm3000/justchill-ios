import SwiftUI

extension View {
    /// VoiceOver reads `text` when it appears, and again each time that `count` goes up: the same answer can come twice.
    func readingAloud(_ text: String?, count: Int) -> some View {
        modifier(ReadingAloud(answer: ReadingAloud.Answer(text: text, count: count)))
    }
}

private struct ReadingAloud: ViewModifier {
    struct Answer: Equatable {
        let text: String?
        let count: Int
    }

    let answer: Answer

    func body(content: Content) -> some View {
        content
            // From the start: an answer can wait for the person to come back to the page.
            .onChange(of: answer, initial: true) {
                guard let text = answer.text else { return }
                var announcement = AttributedString(text)
                // Or what VoiceOver says of the dialog that closes would cut it off.
                announcement.accessibilitySpeechAnnouncementPriority = .high
                AccessibilityNotification.Announcement(announcement).post()
            }
    }
}
