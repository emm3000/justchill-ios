import CoreDomain
import Observation

/// The messages of the whole app: what can be taken back with "Deshacer", and beside it one with no button.
/// It is told how to undo and knows nothing of what is undone. `docs/product/undo.md`.
@Observable
public final class MessageModel {
    public typealias Instant = ContinuousClock.Instant

    public struct Offer: Equatable, Identifiable {
        public let id: Int
        /// What was done: "Guardaste S/ 18.00 en Comida".
        public let text: String
        fileprivate(set) var isUndoing = false
        /// It stays while it is tried again, so that the failure is not taken back before it is known.
        fileprivate(set) var hasFailed = false
    }

    public enum Notice: Hashable {
        case done(String)
        /// "Deshacer" failed when its message had already ended.
        case undoFailed
    }

    /// What VoiceOver reads. Its id tells it from an equal one before it.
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
    /// The last one: each new offer, each failure, and each message with no button when it is seen.
    public private(set) var announcement: Announcement?
    private var undoing: Undoing?
    /// Nil while "Deshacer" does not end by time.
    private var offerEndsAt: Instant?
    /// The ledger as the offer found it. Any other version means that something else was written.
    private var versionOffered: LedgerVersion?
    private var offersMade = 0

    private var lastNotice: Notice?
    /// Nil until it is seen: it waits while a pad or a page that edits is open, and while the app is in the background.
    private var noticeEndsAt: Instant?

    private var isEditing = false
    private var isInBackground = false
    private var isVoiceOverOn = false

    private let ledger: any LedgerVersionRepository
    /// It goes on in the background, and does not move when the person changes the hour of the phone.
    private let now: () -> Instant

    public init(ledger: any LedgerVersionRepository, now: @escaping () -> Instant) {
        self.ledger = ledger
        self.now = now
    }

    /// False until the first version is read, and what is written before that is not seen here.
    var isFollowing: Bool {
        versionOffered != nil
    }

    public var notice: Notice? {
        noticeEndsAt == nil ? nil : lastNotice
    }

    /// When the screen has to call `endWhatIsOver()`. Nil when nothing ends by time.
    public var nextEnd: Instant? {
        [offerEndsAt, noticeEndsAt].compactMap(\.self).min()
    }

    /// Takes the place of the offer before it, which can no longer be undone.
    /// `onUndone` is not called when the offer ended while it was undoing.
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

    /// A message with no button.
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

    /// "Descartar". What was done stays done.
    public func dismissOffer() {
        guard offer?.isUndoing != true else { return }
        endOffer()
    }

    public func endWhatIsOver() {
        let now = now()
        if let offerEndsAt, offerEndsAt <= now { endOffer() }
        if let noticeEndsAt, noticeEndsAt <= now { endNotice() }
    }

    /// A pad, or a page that edits or splits, opened over the app or closed.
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

    /// The app went to the background, or came back. What was already on screen keeps its time.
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

    /// Ends the offer on screen with the next write to the ledger. Called again for each offer.
    public func followLedger() async {
        guard let offerID = offer?.id else { return }
        do {
            for try await version in ledger.versions {
                guard offer?.id == offerID else { return }
                guard let versionOffered else {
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
