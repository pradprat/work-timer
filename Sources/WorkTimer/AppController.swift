import AppKit
import ServiceManagement
import WorkTimerCore

@MainActor
final class AppController: NSObject, NSMenuDelegate {
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let tailer = LogTailer(directory: LogLocator.defaultDirectory)
    private var parser = LogParser()
    private var store = ActivityStore()
    private let notifier = Notifier()
    private var lastNotifiedBlock: Date?
    private var lastSnapshot: BlockSnapshot?
    private var timer: Timer?

    private let statusLine = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    private let loginItem = NSMenuItem(title: "Launch at Login", action: #selector(toggleLaunchAtLogin), keyEquivalent: "")

    private static let font = NSFont.monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: .regular)
    private static let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm:ss"
        return f
    }()

    override init() {
        super.init()
        buildMenu()
        enableLaunchAtLoginOnFirstRun()
        tick()
        startTimer()
    }

    private func buildMenu() {
        let menu = NSMenu()
        menu.delegate = self
        statusLine.isEnabled = false
        menu.addItem(statusLine)
        menu.addItem(.separator())
        loginItem.target = self
        menu.addItem(loginItem)
        let quit = NSMenuItem(title: "Quit Work Timer", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        menu.addItem(quit)
        statusItem.menu = menu
    }

    private func startTimer() {
        // First fire on the next whole second so the countdown flips in step with the clock.
        let first = Date(timeIntervalSinceReferenceDate: Date().timeIntervalSinceReferenceDate.rounded(.up))
        let t = Timer(fire: first, interval: 1, repeats: true) { _ in
            MainActor.assumeIsolated { self.tick() }
        }
        t.tolerance = 0.1
        RunLoop.main.add(t, forMode: .common)
        timer = t
    }

    private func tick() {
        let now = Date()
        store.add(parser.feed(tailer.readNew()))
        let snapshot = store.snapshot(now: now)
        lastSnapshot = snapshot
        let remaining = BlockClock.secondsRemaining(at: now)
        render(Presentation.display(snapshot, secondsRemaining: remaining))
        if Presentation.shouldNotify(snapshot, secondsRemaining: remaining, lastNotifiedBlock: lastNotifiedBlock) {
            notifier.post(Presentation.notificationBody)
            lastNotifiedBlock = snapshot.blockStart
        }
    }

    private func render(_ display: Display) {
        var attrs: [NSAttributedString.Key: Any] = [.font: Self.font]
        switch display.tint {
        case .normal: break
        case .orange: attrs[.foregroundColor] = NSColor.systemOrange
        case .red: attrs[.foregroundColor] = NSColor.systemRed
        }
        statusItem.button?.attributedTitle = NSAttributedString(string: display.text, attributes: attrs)
    }

    // MARK: Menu

    func menuWillOpen(_ menu: NSMenu) {
        if let s = lastSnapshot, s.tracking, let last = s.lastEntry {
            statusLine.title = "Last Upwork update \(Self.timeFormatter.string(from: last))"
        } else {
            statusLine.title = "Upwork not tracking"
        }
        loginItem.state = SMAppService.mainApp.status == .enabled ? .on : .off
    }

    @objc private func toggleLaunchAtLogin() {
        do {
            if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
        } catch {
            NSLog("Work Timer: launch at login change failed: \(error)")
        }
    }

    private func enableLaunchAtLoginOnFirstRun() {
        let key = "didSetLaunchAtLogin"
        guard !UserDefaults.standard.bool(forKey: key) else { return }
        do {
            try SMAppService.mainApp.register()
        } catch {
            NSLog("Work Timer: launch at login registration failed: \(error)")
        }
        if LaunchAtLogin.firstRunDone(after: SMAppService.mainApp.status) {
            UserDefaults.standard.set(true, forKey: key)
        }
    }
}
