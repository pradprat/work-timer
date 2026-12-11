import Testing
import ServiceManagement
@testable import WorkTimerCore

@Test func firstRunDoneOnlyWhenRegistered() {
    #expect(LaunchAtLogin.firstRunDone(after: .enabled))
    #expect(LaunchAtLogin.firstRunDone(after: .requiresApproval))
    #expect(!LaunchAtLogin.firstRunDone(after: .notRegistered))
    #expect(!LaunchAtLogin.firstRunDone(after: .notFound))
}
