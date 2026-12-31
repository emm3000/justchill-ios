import CoreUI
import SwiftUI

/// What the messages need from the app, once for the welcome and all the tabs: their time, the ledger, the background,
/// and VoiceOver.
struct MessageUpkeep: ViewModifier {
    let messages: MessageModel

    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityVoiceOverEnabled) private var isVoiceOverOn

    func body(content: Content) -> some View {
        content
            .onChange(of: isVoiceOverOn, initial: true) { messages.voiceOverChanged(isOn: isVoiceOverOn) }
            .onChange(of: scenePhase, initial: true) {
                messages.backgroundChanged(isInBackground: scenePhase == .background)
            }
            .onChange(of: messages.announcement) { announce(messages.announcement) }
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

    private func announce(_ announcement: MessageModel.Announcement?) {
        guard let announcement else { return }
        var text = AttributedString(announcement.text)
        // Or what VoiceOver says of the page or the pad that closes would cut it off.
        text.accessibilitySpeechAnnouncementPriority = .high
        AccessibilityNotification.Announcement(text).post()
    }
}
