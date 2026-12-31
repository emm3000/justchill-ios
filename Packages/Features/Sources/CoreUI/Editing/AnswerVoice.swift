import SwiftUI

public struct AnswerVoice {
    private var isCovered = false
    private var isWaiting = false

    public init() {}

    public mutating func cover() {
        isCovered = true
    }

    public mutating func uncover(saying answer: String?) {
        announce(uncovered(with: answer))
    }

    public mutating func say(_ answer: String?) {
        announce(said(answer))
    }

    mutating func uncovered(with answer: String?) -> String? {
        isCovered = false
        guard isWaiting else { return nil }
        isWaiting = false
        return answer
    }

    mutating func said(_ answer: String?) -> String? {
        // Closing what covers the page cuts off what VoiceOver is saying, so the answer waits until it is gone.
        guard isCovered else { return answer }
        isWaiting = true
        return nil
    }

    private func announce(_ text: String?) {
        guard let text else { return }
        AccessibilityNotification.Announcement(text).post()
    }
}
