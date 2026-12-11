import ServiceManagement

public enum LaunchAtLogin {
    /// Whether the first-run "turn on launch at login" step can be marked done.
    /// If registration did not take, it is retried on the next launch.
    public static func firstRunDone(after status: SMAppService.Status) -> Bool {
        status == .enabled || status == .requiresApproval
    }
}
