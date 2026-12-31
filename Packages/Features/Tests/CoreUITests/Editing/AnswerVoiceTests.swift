import Testing

@testable import CoreUI

/// When the answer of a page that edits is read aloud.
struct AnswerVoiceTests {
    private var voice = AnswerVoice()

    @Test("with nothing over the page each answer is read at once, also an equal one")
    mutating func readsAtOnce() {
        #expect(voice.said("No se guardó") == "No se guardó")
        #expect(voice.said("No se guardó") == "No se guardó")
    }

    @Test("under a sheet or a page it waits, and once it is gone the last answer is read, one time")
    mutating func waitsWhileCovered() {
        voice.cover()
        #expect(voice.said("Falta la cuenta") == nil)
        #expect(voice.said("No se guardó") == nil)

        #expect(voice.uncovered(with: "No se guardó") == "No se guardó")

        voice.cover()
        #expect(voice.uncovered(with: "No se guardó") == nil)
    }

    @Test("an answer that left while it was covered is not read")
    mutating func forgetsAnswerThatLeft() {
        voice.cover()
        _ = voice.said("Falta la cuenta")

        #expect(voice.uncovered(with: nil) == nil)
        #expect(voice.said("No se guardó") == "No se guardó")
    }
}
