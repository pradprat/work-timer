import Testing
import Foundation
@testable import WorkTimerCore

func entry(_ t: String, _ keys: Int, _ clicks: Int = 0, move: Int? = nil) -> ActivityEntry {
    ActivityEntry(time: local("2026-12-11 \(t)"), keyPresses: keys, clicks: clicks, secondsSinceMouseMove: move)
}

@Test func sumsCurrentBlockOnly() {
    var s = ActivityStore(calendar: cal)
    s.add([entry("18:09:30.000", 50), entry("18:11:20.000", 102, 0), entry("18:12:20.000", 3, 2)])
    let snap = s.snapshot(now: local("2026-12-11 18:12:30.000"))
    #expect(snap.count == 107)
    #expect(snap.tracking)
    #expect(snap.blockStart == local("2026-12-11 18:10:00.000"))
    #expect(snap.lastEntry == local("2026-12-11 18:12:20.000"))
}

@Test func entryOnBoundaryCountsInNewBlock() {
    var s = ActivityStore(calendar: cal)
    s.add([entry("18:10:00.000", 4)])
    #expect(s.snapshot(now: local("2026-12-11 18:10:05.000")).count == 4)
}

@Test func mouseDotOnlyWhenMoveInsideBlock() {
    let now = local("2026-12-11 18:10:40.000")
    for (move, want) in [(45, false), (20, true)] as [(Int?, Bool)] + [(nil, false)] {
        var s = ActivityStore(calendar: cal)
        s.add([entry("18:10:30.000", 0, move: move)])
        #expect(s.snapshot(now: now).mouseMoved == want, "move \(String(describing: move))")
    }
}

@Test func trackingOffAfter120s() {
    var s = ActivityStore(calendar: cal)
    s.add([entry("18:10:00.000", 0)])
    #expect(s.snapshot(now: local("2026-12-11 18:12:00.000")).tracking)
    #expect(!s.snapshot(now: local("2026-12-11 18:12:01.000")).tracking)
}

@Test func staleEntriesAfterSleep() {
    var s = ActivityStore(calendar: cal)
    s.add((0...5).map { entry(String(format: "16:0%d:00.000", $0), 10, 1, move: 1) })
    let snap = s.snapshot(now: local("2026-12-11 18:17:00.000"))
    #expect(snap.count == 0)
    #expect(!snap.mouseMoved)
    #expect(!snap.tracking)
}

@Test func noEntriesEver() {
    var s = ActivityStore(calendar: cal)
    let snap = s.snapshot(now: local("2026-12-11 18:17:00.000"))
    #expect(snap.count == 0 && !snap.tracking && snap.lastEntry == nil)
}
