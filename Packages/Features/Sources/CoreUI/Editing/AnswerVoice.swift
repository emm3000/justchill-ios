import SwiftUI

/// Reads aloud what a page that edits answers. Closing a sheet or a page over it cuts off what VoiceOver is saying, so
/// what one leaves behind is said once it is gone.
public struct AnswerVoice {
    private var isCovered = false
    private var isWaiting = false

    public init() {}

    /// When a sheet or a page opens over the page.
    public mutating func cover() {
        isCovered = true
    }

    /// Once nothing is over the page. `answer` is the one it shows by then.
    public mutating func uncover(saying answer: String?) {
        announce(uncovered(with: answer))
    }

    /// With each new answer.
    public mutating func say(_ answer: String?) {
        announce(said(answer))
    }

    mutating func uncovered(with answer: String?) -> String? {
        isCovered = false
        guard isWaiting else { return nil }
        isWaiting = false
        return answer
    }

    /// Nil while something covers the page.
    mutating func said(_ answer: String?) -> String? {
        guard isCovered else { return answer }
        isWaiting = true
        return nil
    }

    private func announce(_ text: String?) {
        guard let text else { return }
        AccessibilityNotification.Announcement(text).post()
    }
}
