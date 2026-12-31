import CoreDomain
import Foundation

extension SnapshotFile {
    /// 64 MiB. A ledger written by hand gets nowhere near it, and a video picked by mistake is far above.
    private static let largestByteCount = 67_108_864

    /// Asks the system for the file first: one in the cloud is downloaded, and with no internet it is refused.
    static func coordinatedBytes(at url: URL) async throws(DomainError) -> Data {
        let intent = NSFileAccessIntent.readingIntent(with: url)
        let read: Result<Data, DomainError> = await withCheckedContinuation { continuation in
            NSFileCoordinator().coordinate(with: [intent], queue: OperationQueue()) { failure in
                guard failure == nil else {
                    continuation.resume(returning: .failure(.snapshotRefused(.cannotBeOpened)))
                    return
                }
                continuation.resume(returning: Result { () throws(DomainError) in try bytes(at: intent.url) })
            }
        }
        return try read.get()
    }

    private static func bytes(at url: URL) throws(DomainError) -> Data {
        let handle: FileHandle
        do {
            handle = try FileHandle(forReadingFrom: url)
        } catch {
            throw DomainError.snapshotRefused(.cannotBeOpened)
        }
        defer { try? handle.close() }
        return try bytes(of: handle)
    }

    /// Reads one byte past the limit at most, so a huge file never fills the memory.
    static func bytes(of handle: FileHandle) throws(DomainError) -> Data {
        let bytes: Data
        do {
            bytes = try handle.read(upToCount: largestByteCount + 1) ?? Data()
        } catch {
            throw DomainError.snapshotRefused(.cannotBeOpened)
        }
        guard bytes.count <= largestByteCount else { throw DomainError.snapshotRefused(.tooLarge) }
        return bytes
    }

    static func read(_ fileBytes: Data) throws(DomainError) -> SnapshotReading {
        let bytes = fileBytes.withoutByteOrderMark
        guard !bytes.isBlank else { throw DomainError.snapshotRefused(.empty) }
        guard bytes.isUTF8Text, let version = try? JSONDecoder().decode(FileVersion.self, from: bytes) else {
            throw DomainError.snapshotRefused(refusalOfUnreadable(bytes))
        }
        switch version {
        case .newer: throw DomainError.snapshotRefused(.fromNewerApp)
        case .older: throw DomainError.snapshotRefused(.fromOlderApp)
        case .readable: break
        }
        guard let rows = try? JSONDecoder().decode(FileRows.self, from: bytes) else {
            throw DomainError.snapshotRefused(refusalOfUnreadable(bytes))
        }
        return SnapshotReading(rows)
    }

    /// A broken copy still has one of these names in it. Anything else was never a copy.
    private static func refusalOfUnreadable(_ bytes: Data) -> SnapshotRefusal {
        let namesOfCopy = ["\"schemaVersion\"", "\"exportedAt\""]
        return namesOfCopy.contains { bytes.firstRange(of: Data($0.utf8)) != nil } ? .damaged : .notSnapshot
    }
}

extension Data {
    private static let byteOrderMark = Data([0xEF, 0xBB, 0xBF])
    private static let spacesAndLineBreaks = Set(" \n\r".utf8)

    /// Some editors add one when they save, and the rest of the file is sound.
    fileprivate var withoutByteOrderMark: Data {
        starts(with: Data.byteOrderMark) ? dropFirst(Data.byteOrderMark.count) : self
    }

    fileprivate var isBlank: Bool {
        allSatisfy { Data.spacesAndLineBreaks.contains($0) }
    }

    /// `JSONDecoder` would also read UTF-16, which is full of zero bytes, and would let a broken byte pass.
    fileprivate var isUTF8Text: Bool {
        firstRange(of: Data([0])) == nil && String(validating: self, as: UTF8.self) != nil
    }
}
