import Foundation

/// Finds Upwork's current activity log: `upwork..YYYYMMDD.log`, one per local day.
public enum LogLocator {
    public static let defaultDirectory: URL = FileManager.default.homeDirectoryForCurrentUser
        .appendingPathComponent("Library/Application Support/Upwork/Upwork/Logs", isDirectory: true)

    nonisolated(unsafe) private static let name = /^upwork\.\.\d{8}\.log$/

    public static func newestLog(in dir: URL) -> URL? {
        guard let names = try? FileManager.default.contentsOfDirectory(atPath: dir.path) else { return nil }
        return names.filter { $0.wholeMatch(of: name) != nil }.max().map { dir.appendingPathComponent($0) }
    }
}

/// Returns text appended to the newest log since the last call. Switches to a
/// new day's file, restarts a truncated file, and holds back a trailing
/// incomplete UTF-8 character until the rest of it arrives.
public final class LogTailer {
    private let directory: URL
    private var file: URL?
    private var offset: UInt64 = 0

    public init(directory: URL) {
        self.directory = directory
    }

    public func readNew() -> String {
        guard let newest = LogLocator.newestLog(in: directory) else { return "" }
        if newest != file {
            file = newest
            offset = 0
        }
        guard let size = (try? FileManager.default.attributesOfItem(atPath: newest.path)[.size] as? NSNumber)?.uint64Value
        else { return "" }
        if size < offset { offset = 0 }
        guard size > offset, let h = try? FileHandle(forReadingFrom: newest) else { return "" }
        defer { try? h.close() }
        guard (try? h.seek(toOffset: offset)) != nil,
              var bytes = try? h.read(upToCount: Int(size - offset)), !bytes.isEmpty
        else { return "" }

        // Drop up to 3 trailing bytes of an unfinished UTF-8 sequence.
        var text = String(data: bytes, encoding: .utf8)
        var held = 0
        while text == nil, held < 3, bytes.count > 1 {
            bytes.removeLast(); held += 1
            text = String(data: bytes, encoding: .utf8)
        }
        guard let result = text else {
            // Genuinely invalid bytes: decode lossily rather than stall forever.
            let all = (try? h.seek(toOffset: offset)).flatMap { _ in try? h.read(upToCount: Int(size - offset)) } ?? Data()
            offset = size
            return String(decoding: all, as: UTF8.self)
        }
        offset += UInt64(bytes.count)
        return result
    }
}
