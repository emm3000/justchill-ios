import CoreDomain
import Observation

@Observable
public final class MessageModel {
    public typealias Instant = ContinuousClock.Instant

    public struct Offer: Equatable, Identifiable {
        public let id: Int
        public let text: String
        fileprivate(set) var isUndoing = false
        fileprivate(set) var hasFailed = false
    }

    public enum Notice: Hashable {
        case done(String)
        case undoFailed
    }

    public struct Announcement: Equatable {
        let id: Int
        public let text: String
    }

    private struct Undoing {
        let undo: () async throws(DomainError) -> Void
        let onUndone: () -> Void
    }

    static let timeToUndo = Duration.seconds(10)
    static let timeToReadNotice = Duration.seconds(4)

    public private(set) var offer: Offer?
    public private(set) var announcement: Announcement?
    private var undoing: Undoing?
    private var offerEndsAt: Instant?
    private var versionOffered: LedgerVersion?
    private var offersMade = 0

    private var lastNotice: Notice?
    private var noticeEndsAt: Instant?

    private var isEditing = false
    private var isInBackground = false
    private var isVoiceOverOn = false

    private let ledger: any LedgerVersionRepository
    // It goes on in the background, and does not move when the person changes the hour of the phone.
    private let now: () -> Instant

    public init(ledger: any LedgerVersionRepository, now: @escaping () -> Instant) {
        self.ledger = ledger
        self.now = now
    }

    var isFollowing: Bool {
        versionOffered != nil
    }

    public var notice: Notice? {
        noticeEndsAt == nil ? nil : lastNotice
    }

    public var nextEnd: Instant? {
        [offerEndsAt, noticeEndsAt].compactMap(\.self).min()
    }

    public func offerUndo(
        of text: String,
        undo: @escaping () async throws(DomainError) -> Void,
        onUndone: @escaping () -> Void = {}
    ) {
        endOffer()
        offersMade += 1
        offer = Offer(id: offersMade, text: text)
        undoing = Undoing(undo: undo, onUndone: onUndone)
        startOfferTime()
        announce(offer?.shownText)
    }

    public func say(_ text: String) {
        show(.done(text))
    }

    public func undo() async {
        endWhatIsOver()
        guard let offer, let undoing, !offer.isUndoing else { return }
        self.offer?.isUndoing = true
        offerEndsAt = nil
        do {
            try await undoing.undo()
            guard self.offer?.id == offer.id else { return }
            endOffer()
            undoing.onUndone()
        } catch {
            // The write that made it fail may not have been told yet.
            if await isWrittenSinceOffer(), self.offer?.id == offer.id { endOffer() }
            guard self.offer?.id == offer.id else {
                show(.undoFailed)
                return
            }
            self.offer?.isUndoing = false
            self.offer?.hasFailed = true
            startOfferTime()
            announce(self.offer?.shownText)
        }
    }

    public func dismissOffer() {
        guard offer?.isUndoing != true else { return }
        endOffer()
    }

    public func endWhatIsOver() {
        let now = now()
        if let offerEndsAt, offerEndsAt <= now { endOffer() }
        if let noticeEndsAt, noticeEndsAt <= now { endNotice() }
    }

    public func editingChanged(isEditing: Bool) {
        guard isEditing != self.isEditing else { return }
        self.isEditing = isEditing
        if isEditing {
            endOffer()
            if noticeEndsAt != nil { endNotice() }
        } else if let lastNotice {
            show(lastNotice)
        }
    }

    public func backgroundChanged(isInBackground: Bool) {
        guard isInBackground != self.isInBackground else { return }
        self.isInBackground = isInBackground
        guard !isInBackground, noticeEndsAt == nil, let lastNotice else { return }
        show(lastNotice)
    }

    public func voiceOverChanged(isOn: Bool) {
        endWhatIsOver()
        guard isOn != isVoiceOverOn else { return }
        isVoiceOverOn = isOn
        guard let offer, !offer.isUndoing else { return }
        startOfferTime()
    }

    public func followLedger() async {
        guard let offerID = offer?.id else { return }
        do {
            for try await version in ledger.versions {
                guard offer?.id == offerID else { return }
                guard let versionOffered else {
                    // What was written before this first read is not seen here. The undo checks the ledger itself.
                    versionOffered = version
                    continue
                }
                // While it undoes, the write can be its own.
                if version != versionOffered, offer?.isUndoing != true { endOffer() }
            }
        } catch {
            // The undo itself checks the ledger again before it writes.
        }
    }

    private func isWrittenSinceOffer() async -> Bool {
        guard let versionOffered else { return false }
        do {
            for try await version in ledger.versions {
                return version != versionOffered
            }
        } catch {
            return false
        }
        return false
    }

    private func startOfferTime() {
        offerEndsAt = isVoiceOverOn ? nil : now().advanced(by: Self.timeToUndo)
    }

    private func endOffer() {
        offer = nil
        undoing = nil
        offerEndsAt = nil
        versionOffered = nil
    }

    private func show(_ notice: Notice) {
        lastNotice = notice
        guard !isEditing, !isInBackground else {
            noticeEndsAt = nil
            return
        }
        noticeEndsAt = now().advanced(by: Self.timeToReadNotice)
        announce(notice.text)
    }

    private func announce(_ text: String?) {
        guard let text else { return }
        announcement = Announcement(id: (announcement?.id ?? 0) + 1, text: text)
    }

    private func endNotice() {
        lastNotice = nil
        noticeEndsAt = nil
    }
}
