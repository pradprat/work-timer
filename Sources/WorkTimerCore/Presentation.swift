import Foundation

public enum Tint: Sendable { case normal, orange, red }

public struct Display: Equatable, Sendable {
    public let text: String
    public let tint: Tint

    public init(text: String, tint: Tint) {
        self.text = text
        self.tint = tint
    }
}

/// Menu bar text and the nudge rules. Only keypresses and clicks stop the
/// nudge; mouse movement alone (the dot) does not.
public enum Presentation {
    public static let notificationBody = "No activity this block. Check on your agents?"
    static let orangeBelow = 300
    static let redBelow = 120
    static let notifyAtOrBelow = 180

    public static func display(_ s: BlockSnapshot, secondsRemaining: Int) -> Display {
        let shown = min(max(secondsRemaining, 0), 599)
        let clock = "\(shown / 60):" + String(format: "%02d", shown % 60)
        guard s.tracking else { return Display(text: "\(clock) - off", tint: .normal) }
        let text = "\(clock) - \(s.count)" + (s.mouseMoved ? " •" : "")
        let tint: Tint
        if s.count > 0 || secondsRemaining >= orangeBelow { tint = .normal }
        else if secondsRemaining >= redBelow { tint = .orange }
        else { tint = .red }
        return Display(text: text, tint: tint)
    }

    public static func shouldNotify(_ s: BlockSnapshot, secondsRemaining: Int, lastNotifiedBlock: Date?) -> Bool {
        s.tracking && s.count == 0 && secondsRemaining <= notifyAtOrBelow && lastNotifiedBlock != s.blockStart
    }
}
