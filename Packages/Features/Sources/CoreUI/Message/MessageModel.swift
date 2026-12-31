import CoreDomain
import Observation

/// The messages of the whole app: what can be taken back with "Deshacer", and beside it one with no button.
/// It is told how to undo and knows nothing of what is undone. `docs/product/undo.md`.
@Observable
public final class MessageModel {
    public typealias Instant = ContinuousClock.Instant

    public struct Offer: Equatable, Identifiable {
        public enum Phase {
            case offered
            case undoing
            /// It failed and can be tried again.
            case failed
        }

        public let id: Int
        /// What was done: "Guardaste S/ 18.00 en Comida".
        public let text: String
        public fileprivate(set) var phase = Phase.offered
    }

    public enum Notice: Hashable {
        case done(String)
        /// "Deshacer" failed when its message had already ended.
        case undoFailed
    }

    private struct Undoing {
        let undo: () async throws(DomainError) -> Void
        let onUndone: () -> Void
    }

    static let timeToUndo = Duration.seconds(10)
    static let timeToReadNotice = Duration.seconds(4)

    public private(set) var offer: Offer?
    private var undoing: Undoing?
    /// Nil while "Deshacer" does not end by time.
    private var offerEndsAt: Instant?
    /// The ledger as the offer found it. Any other version means that something else was written.
    private var versionOffered: LedgerVersion?
    private var offersMade = 0

    private var lastNotice: Notice?
    /// Nil until it is seen: it waits while a pad or a page that edits is open.
    private var noticeEndsAt: Instant?

    private var isEditing = false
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
    }

    /// A message with no button.
    public func say(_ text: String) {
        show(.done(text))
    }

    public func undo() async {
        endWhatIsOver()
        guard let offer, let undoing, offer.phase != .undoing else { return }
        self.offer?.phase = .undoing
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
            self.offer?.phase = .failed
            startOfferTime()
        }
    }

    /// "Descartar". What was done stays done.
    public func dismissOffer() {
        guard offer?.phase != .undoing else { return }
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

    public func voiceOverChanged(isOn: Bool) {
        endWhatIsOver()
        guard isOn != isVoiceOverOn else { return }
        isVoiceOverOn = isOn
        guard let offer, offer.phase != .undoing else { return }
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
                if version != versionOffered, offer?.phase != .undoing { endOffer() }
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
        noticeEndsAt = isEditing ? nil : now().advanced(by: Self.timeToReadNotice)
    }

    private func endNotice() {
        lastNotice = nil
        noticeEndsAt = nil
    }
}
