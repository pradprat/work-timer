import Foundation

/// Upwork scores time in 10-minute blocks aligned to the local clock
/// (:00, :10, :20, :30, :40, :50).
public enum BlockClock {
    public static let blockLength: TimeInterval = 600

    /// Start of the block containing `date`. A date exactly on a boundary
    /// belongs to the block that starts there.
    public static func blockStart(for date: Date, calendar: Calendar = .current) -> Date {
        var c = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: date)
        c.minute = (c.minute ?? 0) / 10 * 10
        c.second = 0
        c.nanosecond = 0
        return calendar.date(from: c) ?? date
    }

    /// Whole seconds until the next boundary, rounded up: 1...600.
    public static func secondsRemaining(at date: Date, calendar: Calendar = .current) -> Int {
        let end = blockStart(for: date, calendar: calendar).addingTimeInterval(blockLength)
        let left = Int(end.timeIntervalSince(date).rounded(.up))
        return min(max(left, 1), Int(blockLength))
    }
}
