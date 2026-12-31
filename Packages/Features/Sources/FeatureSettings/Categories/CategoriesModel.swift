import CoreDomain
import Observation

/// Lists the Categories of one type at a time. `docs/product/categories.md`, "The list".
@Observable
public final class CategoriesModel {
    enum Phase: Equatable {
        case loading
        /// Outdated when a later read failed. What was read before stays.
        case loaded(CategoriesContents, isOutdated: Bool)
        case failed
    }

    private enum Reading {
        case waiting
        case read(CategoryList, isOutdated: Bool)
        case failed
    }

    /// The type on screen.
    var type = CategoryType.spend
    /// When it changes, the screen starts `observe()` again.
    private(set) var readAttempt = 1

    private var reading = Reading.waiting
    private let repository: any CategoryRepository

    public init(categories: any CategoryRepository) {
        repository = categories
    }

    var phase: Phase {
        switch reading {
        case .waiting: return .loading
        case .failed: return .failed
        case .read(let list, let isOutdated):
            let contents = CategoriesContents(list, of: type)
            // With no row to keep, nobody knows whether there is one now.
            guard contents.hasRows || !isOutdated else { return .failed }
            return .loaded(contents, isOutdated: isOutdated)
        }
    }

    /// Reads the Categories, and every change in them, until the screen leaves.
    func observe() async {
        do {
            for try await list in repository.list {
                reading = .read(list, isOutdated: false)
            }
        } catch {
            guard !Task.isCancelled else { return }
            if case .read(let list, _) = reading {
                reading = .read(list, isOutdated: true)
            } else {
                reading = .failed
            }
        }
    }

    /// "Reintentar". The rows that were read stay until the answer comes.
    func readAgain() {
        readAttempt += 1
        if case .failed = reading { reading = .waiting }
    }

    /// A read that failed gets another try.
    func comeBack() {
        switch reading {
        case .waiting, .read(_, isOutdated: false): return
        case .read(_, isOutdated: true), .failed: readAgain()
        }
    }
}
