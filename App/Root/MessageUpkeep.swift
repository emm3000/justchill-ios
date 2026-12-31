import CoreUI
import SwiftUI

/// What the messages need from the app, once for all the tabs: their time, the ledger, and VoiceOver.
struct MessageUpkeep: ViewModifier {
    let messages: MessageModel

    @Environment(\.accessibilityVoiceOverEnabled) private var isVoiceOverOn

    func body(content: Content) -> some View {
        content
            .onChange(of: isVoiceOverOn, initial: true) { messages.voiceOverChanged(isOn: isVoiceOverOn) }
            .onChange(of: messages.offer) { before, offer in
                if offer?.id != before?.id || offer?.shownText != before?.shownText { announce(offer?.shownText) }
            }
            .onChange(of: messages.notice) { announce(messages.notice?.text) }
            .task(id: messages.offer?.id) { await messages.followLedger() }
            .task(id: messages.nextEnd) { await endOnTime() }
    }

    private func endOnTime() async {
        guard let end = messages.nextEnd else { return }
        // Its clock goes on while the app is stopped in the background.
        try? await Task.sleep(until: end, clock: .continuous)
        guard !Task.isCancelled else { return }
        messages.endWhatIsOver()
    }

    private func announce(_ text: String?) {
        guard let text else { return }
        var announcement = AttributedString(text)
        // Or what VoiceOver says of the page or the pad that closes would cut it off.
        announcement.accessibilitySpeechAnnouncementPriority = .high
        AccessibilityNotification.Announcement(announcement).post()
    }
}
