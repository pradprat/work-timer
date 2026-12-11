import Foundation

/// What Upwork has recorded for the block that is running now.
public struct BlockSnapshot: Equatable, Sendable {
    public let blockStart: Date
    public let count: Int
    public let mouseMoved: Bool
    public let tracking: Bool
    public let lastEntry: Date?

    public init(blockStart: Date, count: Int, mouseMoved: Bool, tracking: Bool, lastEntry: Date?) {
        self.blockStart = blockStart
        self.count = count
        self.mouseMoved = mouseMoved
        self.tracking = tracking
        self.lastEntry = lastEntry
    }
}

/// Holds entries for the current block and aggregates them.
public struct ActivityStore {
    /// No entry for longer than this means Upwork is not tracking.
    public static let trackingTimeout: TimeInterval = 120

    private let calendar: Calendar
    private var entries: [ActivityEntry] = []
    private var lastEntry: Date?

    public init(calendar: Calendar = .current) {
        self.calendar = calendar
    }

    public mutating func add(_ new: [ActivityEntry]) {
        entries += new
        if let newest = new.map(\.time).max() {
            lastEntry = max(lastEntry ?? newest, newest)
        }
    }

    public mutating func snapshot(now: Date) -> BlockSnapshot {
        let start = BlockClock.blockStart(for: now, calendar: calendar)
        let end = start.addingTimeInterval(BlockClock.blockLength)
        entries.removeAll { $0.time < start }
        let inBlock = entries.filter { $0.time < end }
        let moved = inBlock.contains { e in
            guard let s = e.secondsSinceMouseMove else { return false }
            return e.time.addingTimeInterval(-TimeInterval(s)) >= start
        }
        let tracking = lastEntry.map { now.timeIntervalSince($0) <= Self.trackingTimeout } ?? false
        return BlockSnapshot(blockStart: start,
                             count: inBlock.reduce(0) { $0 + $1.count },
                             mouseMoved: moved,
                             tracking: tracking,
                             lastEntry: lastEntry)
    }
}
