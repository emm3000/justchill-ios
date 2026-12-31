import SwiftUI

extension AccessibilityNotification.Announcement {
    /// Reads `text` when a pad opens. What VoiceOver says of the pad itself would cut a usual one off.
    public static func postAsPadOpens(_ text: String) {
        var announced = AttributedString(text)
        announced.accessibilitySpeechAnnouncementPriority = .high
        AccessibilityNotification.Announcement(announced).post()
    }
}
