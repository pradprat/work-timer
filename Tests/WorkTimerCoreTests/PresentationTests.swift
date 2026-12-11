import Testing
import Foundation
@testable import WorkTimerCore

let block = local("2026-12-11 18:10:00.000")
func snap(count: Int = 0, moved: Bool = false, tracking: Bool = true) -> BlockSnapshot {
    BlockSnapshot(blockStart: block, count: count, mouseMoved: moved, tracking: tracking, lastEntry: block)
}

@Test func normalText() {
    #expect(Presentation.display(snap(count: 2), secondsRemaining: 550) == Display(text: "9:10 - 2", tint: .normal))
}
@Test func mouseDot() {
    #expect(Presentation.display(snap(count: 2, moved: true), secondsRemaining: 550).text == "9:10 - 2 •")
}
@Test func offText() {
    #expect(Presentation.display(snap(tracking: false), secondsRemaining: 550) == Display(text: "9:10 - off", tint: .normal))
}
@Test func offTextIgnoresDotAndColour() {
    #expect(Presentation.display(snap(moved: true, tracking: false), secondsRemaining: 60) == Display(text: "1:00 - off", tint: .normal))
}
@Test func clampsFullBlock() {
    #expect(Presentation.display(snap(count: 1), secondsRemaining: 600).text == "9:59 - 1")
}
@Test func padsSeconds() {
    #expect(Presentation.display(snap(count: 0), secondsRemaining: 5).text == "0:05 - 0")
}
@Test func tintThresholds() {
    #expect(Presentation.display(snap(), secondsRemaining: 300).tint == .normal)
    #expect(Presentation.display(snap(), secondsRemaining: 299).tint == .orange)
    #expect(Presentation.display(snap(), secondsRemaining: 120).tint == .orange)
    #expect(Presentation.display(snap(), secondsRemaining: 119).tint == .red)
}
@Test func mouseOnlyStillNudges() {
    #expect(Presentation.display(snap(moved: true), secondsRemaining: 100).tint == .red)
}
@Test func anyInputClearsTint() {
    #expect(Presentation.display(snap(count: 1), secondsRemaining: 100).tint == .normal)
}
@Test func notifyRules() {
    #expect(Presentation.shouldNotify(snap(), secondsRemaining: 180, lastNotifiedBlock: nil))
    #expect(!Presentation.shouldNotify(snap(), secondsRemaining: 181, lastNotifiedBlock: nil))
    #expect(!Presentation.shouldNotify(snap(), secondsRemaining: 100, lastNotifiedBlock: block))
    #expect(Presentation.shouldNotify(snap(), secondsRemaining: 100, lastNotifiedBlock: block.addingTimeInterval(-600)))
    #expect(!Presentation.shouldNotify(snap(count: 1), secondsRemaining: 100, lastNotifiedBlock: nil))
    #expect(!Presentation.shouldNotify(snap(tracking: false), secondsRemaining: 100, lastNotifiedBlock: nil))
    #expect(Presentation.shouldNotify(snap(moved: true), secondsRemaining: 100, lastNotifiedBlock: nil))
}
@Test func notificationCopy() {
    #expect(Presentation.notificationBody == "No activity this block. Check on your agents?")
}
