import Foundation

/// One `TRACKER_SAVE_USER_ACTIVITY` record from Upwork's log (about one per minute).
public struct ActivityEntry: Equatable, Sendable {
    public let time: Date
    public let keyPresses: Int
    public let clicks: Int
    public let secondsSinceMouseMove: Int?

    public init(time: Date, keyPresses: Int, clicks: Int, secondsSinceMouseMove: Int?) {
        self.time = time
        self.keyPresses = keyPresses
        self.clicks = clicks
        self.secondsSinceMouseMove = secondsSinceMouseMove
    }

    public var count: Int { keyPresses + clicks }
}
