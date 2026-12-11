import Testing
import Foundation
@testable import WorkTimerCore

@Test func blockStartFloorsToTen() {
    #expect(BlockClock.blockStart(for: local("2026-12-11 18:17:26.658"), calendar: cal) == local("2026-12-11 18:10:00.000"))
}
@Test func boundaryBelongsToNewBlock() {
    #expect(BlockClock.blockStart(for: local("2026-12-11 18:10:00.000"), calendar: cal) == local("2026-12-11 18:10:00.000"))
}
@Test func remainingAtExample() {
    #expect(BlockClock.secondsRemaining(at: local("2026-12-11 18:10:50.000"), calendar: cal) == 550)
}
@Test func remainingRoundsDownToZero() {
    #expect(BlockClock.secondsRemaining(at: local("2026-12-11 18:19:59.200"), calendar: cal) == 0)
}
@Test func remainingOnBoundaryIsMax() {
    #expect(BlockClock.secondsRemaining(at: local("2026-12-11 18:20:00.000"), calendar: cal) == 599)
}
@Test func ticksJustAfterSecondsShowEachValueOnce() {
    // The timer fires a few ms after each whole second.
    let shown = (0..<3).map { BlockClock.secondsRemaining(at: local("2026-12-11 18:19:58.000").addingTimeInterval(Double($0) + 0.004), calendar: cal) }
    #expect(shown == [1, 0, 599])
}
