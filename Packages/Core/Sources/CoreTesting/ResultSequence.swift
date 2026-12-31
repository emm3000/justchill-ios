import CoreDomain

struct ResultSequence<Element: Sendable>: AsyncSequence {
    typealias Failure = DomainError

    struct AsyncIterator: AsyncIteratorProtocol {
        var base: AsyncStream<Result<Element, DomainError>>.Iterator

        mutating func next(isolation actor: isolated (any Actor)?) async throws(DomainError) -> Element? {
            try await base.next(isolation: actor)?.get()
        }
    }

    private let base: AsyncStream<Result<Element, DomainError>>

    init(_ base: AsyncStream<Result<Element, DomainError>>) {
        self.base = base
    }

    func makeAsyncIterator() -> AsyncIterator {
        AsyncIterator(base: base.makeAsyncIterator())
    }
}
