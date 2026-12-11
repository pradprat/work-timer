import Foundation

/// Incrementally turns Upwork log text into activity entries.
///
/// Entries look like a header line ending in `- action {`, indented JSON lines,
/// and a closing `}` at column 0. Text may arrive in arbitrary chunks, so
/// unfinished lines and unfinished entries are kept until the next `feed`.
public struct LogParser {
    private static let activityType = "TRACKER_SAVE_USER_ACTIVITY"
    nonisolated(unsafe) private static let header = /^\[(\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d\.\d{3})\] .* - action \{$/

    private let formatter: DateFormatter
    private var pendingLine = ""
    private var openTime: Date?
    private var openBody: [String] = []

    public init(timeZone: TimeZone = .current) {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.timeZone = timeZone
        f.dateFormat = "yyyy-MM-dd'T'HH:mm:ss.SSS"
        formatter = f
    }

    public mutating func feed(_ text: String) -> [ActivityEntry] {
        pendingLine += text
        guard let lastNewline = pendingLine.lastIndex(of: "\n") else { return [] }
        let complete = pendingLine[..<lastNewline]
        pendingLine = String(pendingLine[pendingLine.index(after: lastNewline)...])

        var out: [ActivityEntry] = []
        for sub in complete.split(separator: "\n", omittingEmptySubsequences: false) {
            let line = sub.hasSuffix("\r") ? String(sub.dropLast()) : String(sub)
            if let m = line.wholeMatch(of: Self.header) {
                // A new header while an entry is open means the open one was cut short.
                openTime = formatter.date(from: String(m.1))
                openBody = ["{"]
                if openTime == nil { openBody = [] }
            } else if openTime != nil {
                openBody.append(line)
                if line == "}" {
                    if let e = Self.decode(openBody.joined(separator: "\n"), time: openTime!) { out.append(e) }
                    openTime = nil
                    openBody = []
                }
            }
        }
        return out
    }

    private static func decode(_ json: String, time: Date) -> ActivityEntry? {
        guard let data = json.data(using: .utf8),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              obj["type"] as? String == activityType,
              let payload = obj["payload"] as? [String: Any],
              let keys = payload["keyboardPresses"] as? Int,
              let clicks = payload["mouseClicks"] as? Int
        else { return nil }
        let since = payload["secondsSinceLast"] as? [String: Any]
        return ActivityEntry(time: time, keyPresses: keys, clicks: clicks,
                             secondsSinceMouseMove: since?["mouseMove"] as? Int)
    }
}
