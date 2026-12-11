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
@Test func remainingRoundsUp() {
    #expect(BlockClock.secondsRemaining(at: local("2026-12-11 18:19:59.200"), calendar: cal) == 1)
}
@Test func remainingOnBoundaryIsFull() {
    #expect(BlockClock.secondsRemaining(at: local("2026-12-11 18:20:00.000"), calendar: cal) == 600)
}
