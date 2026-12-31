import SwiftUI

extension AccessibilityNotification.Announcement {
    public static func postAsPadOpens(_ text: String) {
        var announced = AttributedString(text)
        // What VoiceOver says of the pad itself would cut a usual one off.
        announced.accessibilitySpeechAnnouncementPriority = .high
        AccessibilityNotification.Announcement(announced).post()
    }
}
