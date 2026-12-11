# Work Timer Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A macOS menu bar app showing `M:SS - N`: the countdown to the next 10-minute clock boundary and the keypresses + clicks Upwork logged in the current block, with an orange/red + notification nudge when the block has none.

**Architecture:** A Swift package with a pure, unit-tested core library (`WorkTimerCore`: block maths, log parsing, per-block aggregation, display rules, log file discovery and tailing) and a thin AppKit executable (`WorkTimer`: `NSStatusItem`, 1 s timer, notifications, launch at login). A shell script wraps the executable in an ad-hoc-signed `.app` bundle.

**Tech Stack:** Swift 6.4 (Swift 6 language mode), SwiftPM, swift-testing (`import Testing`), AppKit, UserNotifications, ServiceManagement. No third-party dependencies.

**Spec:** `docs/superpowers/specs/2026-12-11-work-timer-design.md`

## Global Constraints

- macOS deployment target 15 (`.macOS(.v15)`); built and run on macOS 27, Apple silicon.
- Unsandboxed `.app`, bundle id `local.worktimer.WorkTimer`, `LSUIElement = true` (no Dock icon).
- No Accessibility / Input Monitoring use. The app never generates input.
- Log dir: `~/Library/Application Support/Upwork/Upwork/Logs/`; files `upwork..YYYYMMDD.log` only (double dot). Ignore `upwork.cmon.*`, `dash..*`.
- Log header timestamps are local time, format `yyyy-MM-dd'T'HH:mm:ss.SSS`.
- Only `"type": "TRACKER_SAVE_USER_ACTIVITY"` entries are used; count = `keyboardPresses + mouseClicks`.
- Blocks: 10-minute local-clock blocks starting at :00 :10 :20 :30 :40 :50.
- Text: `M:SS - N`, ` •` suffix if mouse moved in block, `M:SS - off` when no entry in last 120 s. Monospaced digits.
- Nudge (tracking on, count 0; mouse movement alone does NOT stop it): orange when remaining < 300 s, red when remaining < 120 s, one notification per block when remaining ≤ 180 s. Notification body: `No activity this block. Check on your agents?`
- Commit messages: no `Co-Authored-By` or Claude attribution lines (user rule).

## Review Focus

1. **Entry half-written when read** (Upwork mid-append): must not be dropped or double-counted; completed on next read. → Task 2 `partialEntryCompletesOnNextFeed`, Task 5 `tailerReturnsOnlyAppendedBytes`.
2. **Midnight rollover**: new `upwork..YYYYMMDD.log` appears; tailer must switch files. → Task 5 `locatorPicksNewestDay`, `tailerSwitchesToNewFile`.
3. **Mac wakes from sleep hours later**: old entries must not leak into the new block; shows `off` until Upwork writes. → Task 3 `staleEntriesAfterSleep`.
4. **Upwork not installed / log dir missing**: show `off`, no crash. → Task 5 `locatorReturnsNilForMissingDir`; Task 4 `offText`.
5. **Entry timestamp exactly on a boundary** (`18:10:00.000`) belongs to the new block. → Task 1 `boundaryBelongsToNewBlock`, Task 3 `entryOnBoundaryCountsInNewBlock`.

---

## File Structure

```
Package.swift
Sources/WorkTimerCore/BlockClock.swift      block start / seconds remaining
Sources/WorkTimerCore/ActivityEntry.swift   parsed entry model
Sources/WorkTimerCore/LogParser.swift       incremental text → [ActivityEntry]
Sources/WorkTimerCore/BlockSnapshot.swift   aggregation for the current block
Sources/WorkTimerCore/Presentation.swift    text, tint, notify decision
Sources/WorkTimerCore/LogSource.swift       locate newest log file + tail appended bytes
Sources/WorkTimer/main.swift                NSApplication bootstrap (accessory policy)
Sources/WorkTimer/AppController.swift       status item, menu, 1 s timer, wiring
Sources/WorkTimer/Notifier.swift            UNUserNotificationCenter wrapper
Tests/WorkTimerCoreTests/*.swift            one test file per core file
Resources/Info.plist                        bundle metadata
scripts/build-app.sh                        swift build → build/WorkTimer.app, ad-hoc sign
```

---

### Task 1: Package scaffold and block clock

**Files:**
- Create: `Package.swift`, `Sources/WorkTimerCore/BlockClock.swift`, `Sources/WorkTimer/main.swift` (placeholder: `print("WorkTimer")`), `.gitignore` (`.build/`, `build/`)
- Test: `Tests/WorkTimerCoreTests/BlockClockTests.swift`, `Tests/WorkTimerCoreTests/TestSupport.swift`

**Interfaces:**
- Produces:
  - `public enum BlockClock { public static func blockStart(for date: Date, calendar: Calendar = .current) -> Date; public static func secondsRemaining(at date: Date, calendar: Calendar = .current) -> Int }`
  - `secondsRemaining` is `ceil` of time to next boundary, in `1...600` (exactly on a boundary → `600`).
  - Test helpers in `Tests/WorkTimerCoreTests/TestSupport.swift`, used by every later test file: `let cal: Calendar` (gregorian, `Asia/Jakarta`) and `func local(_ s: String) -> Date` parsing `yyyy-MM-dd HH:mm:ss.SSS` in a fixed `TimeZone(identifier: "Asia/Jakarta")`; tests pass a calendar with that zone.

Package.swift: tools 6.0; products: executable `WorkTimer`; targets `WorkTimerCore`, `WorkTimer` (depends on core), test target `WorkTimerCoreTests`.

- [ ] **Step 1: Write failing tests**

```swift
@Test func blockStartFloorsToTen() { #expect(BlockClock.blockStart(for: local("2026-12-11 18:17:26.658"), calendar: cal) == local("2026-12-11 18:10:00.000")) }
@Test func boundaryBelongsToNewBlock() { #expect(BlockClock.blockStart(for: local("2026-12-11 18:10:00.000"), calendar: cal) == local("2026-12-11 18:10:00.000")) }
@Test func remainingAtExample() { #expect(BlockClock.secondsRemaining(at: local("2026-12-11 18:10:50.000"), calendar: cal) == 550) }   // shows 9:10
@Test func remainingRoundsUp() { #expect(BlockClock.secondsRemaining(at: local("2026-12-11 18:19:59.200"), calendar: cal) == 1) }
@Test func remainingOnBoundaryIsFull() { #expect(BlockClock.secondsRemaining(at: local("2026-12-11 18:20:00.000"), calendar: cal) == 600) }
```

- [ ] **Step 2: Run** `swift test --filter BlockClockTests` → FAIL (`BlockClock` undefined)
- [ ] **Step 3: Implement** using `calendar.dateComponents([.year,.month,.day,.hour,.minute], from:)`, minute floored to a multiple of 10, seconds zeroed (calendar-based, not epoch-based, so half-hour time zones still align to local :00/:10).
- [ ] **Step 4: Run** `swift test --filter BlockClockTests` → PASS; `swift build` succeeds.
- [ ] **Step 5: Commit** `git add -A && git commit -m "Add package scaffold and block clock"`

---

### Task 2: Log parser

**Files:**
- Create: `Sources/WorkTimerCore/ActivityEntry.swift`, `Sources/WorkTimerCore/LogParser.swift`
- Test: `Tests/WorkTimerCoreTests/LogParserTests.swift` (fixtures as multi-line string literals copied from the spec's example format, tabs preserved)

**Interfaces:**
- Produces:
  - `public struct ActivityEntry: Equatable, Sendable { public let time: Date; public let keyPresses: Int; public let clicks: Int; public let secondsSinceMouseMove: Int?; public var count: Int { keyPresses + clicks } }`
  - `public struct LogParser { public init(timeZone: TimeZone = .current); public mutating func feed(_ text: String) -> [ActivityEntry] }` (tests pass `cal.timeZone`)

Algorithm (not determined by the signature):
- Keep an unterminated-line buffer across `feed` calls; process only complete lines (`\n`-terminated).
- A header line matches `^\[(\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d\.\d{3})\] .* - action \{$`; it opens an entry with body `{`.
- While an entry is open, append lines; a line that is exactly `}` (column 0) closes it. Nested objects close with indented `}` and don't end it.
- On close, `JSONSerialization` the body; keep it only if `type == "TRACKER_SAVE_USER_ACTIVITY"`; read `payload.keyboardPresses`, `payload.mouseClicks`, `payload.secondsSinceLast.mouseMove` (optional). Malformed JSON or a new header arriving while an entry is open → discard the open entry, no throw.

- [ ] **Step 1: Write failing tests**
  - `parsesActivityEntry`: the spec's example (header `[2026-12-11T18:16:41.605]`, 102 / 0 / mouseMove 6) → one entry, `time == local("2026-12-11 18:16:41.605")`, `keyPresses == 102`, `clicks == 0`, `secondsSinceMouseMove == 6`.
  - `ignoresOtherActionTypes`: a `TRACKER_SAVE_PENDING_LOG` entry with a nested indented object, followed by an activity entry → exactly 1 entry.
  - `ignoresNonActionLines`: random `[INFO]` lines between entries → unaffected.
  - `partialEntryCompletesOnNextFeed`: feed the example split mid-JSON in two calls → first returns `[]`, second returns 1 entry; feeding nothing more returns `[]` (no duplicate).
  - `malformedEntryIsSkipped`: broken JSON body then a valid entry → 1 entry.
- [ ] **Step 2: Run** `swift test --filter LogParserTests` → FAIL
- [ ] **Step 3: Implement** per algorithm above.
- [ ] **Step 4: Run** `swift test --filter LogParserTests` → PASS
- [ ] **Step 5: Commit** `git commit -am "Add Upwork log parser"` (add new files first)

---

### Task 3: Block snapshot

**Files:**
- Create: `Sources/WorkTimerCore/BlockSnapshot.swift`
- Test: `Tests/WorkTimerCoreTests/BlockSnapshotTests.swift`

**Interfaces:**
- Consumes: `ActivityEntry`, `BlockClock.blockStart`
- Produces:
  - `public struct BlockSnapshot: Equatable, Sendable { public let blockStart: Date; public let count: Int; public let mouseMoved: Bool; public let tracking: Bool; public let lastEntry: Date? }`
  - `public struct ActivityStore { public init(calendar: Calendar = .current); public mutating func add(_ entries: [ActivityEntry]); public mutating func snapshot(now: Date) -> BlockSnapshot }`
  - `snapshot` prunes entries older than the current block start, but keeps `lastEntry` (newest entry time ever seen).
  - Rules: `count` = sum over entries with `blockStart ≤ time < blockStart+600`; `mouseMoved` = any such entry with `time − secondsSinceMouseMove ≥ blockStart`; `tracking` = `lastEntry != nil && now − lastEntry ≤ 120`.

- [ ] **Step 1: Write failing tests**
  - `sumsCurrentBlockOnly`: entries at 18:09:30 (50), 18:11:20 (102+0), 18:12:20 (3+2); now 18:12:30 → `count == 107`, `tracking == true`.
  - `entryOnBoundaryCountsInNewBlock`: entry at 18:10:00.000 (4) → counted when now is 18:10:05.
  - `mouseDotOnlyWhenMoveInsideBlock`: entry 18:10:30 with `secondsSinceMouseMove: 45` → `mouseMoved == false`; with `20` → `true`; with `nil` → `false`.
  - `trackingOffAfter120s`: last entry 18:10:00, now 18:12:01 → `tracking == false`; now 18:12:00 → `true`.
  - `staleEntriesAfterSleep`: entries at 16:00–16:05, now 18:17 → `count == 0`, `mouseMoved == false`, `tracking == false`.
- [ ] **Step 2: Run** `swift test --filter BlockSnapshotTests` → FAIL
- [ ] **Step 3: Implement**
- [ ] **Step 4: Run** → PASS
- [ ] **Step 5: Commit** `"Add per-block activity aggregation"`

---

### Task 4: Presentation rules

**Files:**
- Create: `Sources/WorkTimerCore/Presentation.swift`
- Test: `Tests/WorkTimerCoreTests/PresentationTests.swift`

**Interfaces:**
- Consumes: `BlockSnapshot`
- Produces:
  - `public enum Tint: Sendable { case normal, orange, red }`
  - `public struct Display: Equatable, Sendable { public let text: String; public let tint: Tint }`
  - `public enum Presentation { public static func display(_ s: BlockSnapshot, secondsRemaining: Int) -> Display; public static func shouldNotify(_ s: BlockSnapshot, secondsRemaining: Int, lastNotifiedBlock: Date?) -> Bool }`
  - Countdown text: `M:SS` (minutes unpadded) of `min(secondsRemaining, 599)`, so the shown range is `9:59`…`0:01`, then it flips back to `9:59` at the boundary (the exact-boundary second shows `9:59`, not `10:00`).
  - `notificationBody = "No activity this block. Check on your agents?"` as `public static let`.

- [ ] **Step 1: Write failing tests**
  - `normalText`: count 2, tracking, no mouse, 550 s → `Display(text: "9:10 - 2", tint: .normal)`
  - `mouseDot`: count 2, mouseMoved → `"9:10 - 2 •"`
  - `offText`: tracking false, count 0, 550 → `Display(text: "9:10 - off", tint: .normal)`
  - `clampsFullBlock`: 600 → text starts with `"9:59"`
  - `tintThresholds` (count 0, tracking): 300 → `.normal`; 299 → `.orange`; 120 → `.orange`; 119 → `.red`
  - `mouseOnlyStillNudges`: count 0, mouseMoved true, 100 → `.red`
  - `anyInputClearsTint`: count 1, 100 → `.normal`
  - `notifyRules`: count 0 tracking 180 nil → `true`; 181 → `false`; `lastNotifiedBlock == s.blockStart` → `false`; count 1 → `false`; tracking false → `false`; mouseMoved true, count 0 → `true`
- [ ] **Step 2: Run** `swift test --filter PresentationTests` → FAIL
- [ ] **Step 3: Implement**
- [ ] **Step 4: Run** → PASS
- [ ] **Step 5: Commit** `"Add display and nudge rules"`

---

### Task 5: Log file locating and tailing

**Files:**
- Create: `Sources/WorkTimerCore/LogSource.swift`
- Test: `Tests/WorkTimerCoreTests/LogSourceTests.swift` (uses a fresh temp dir per test via `FileManager.default.temporaryDirectory`)

**Interfaces:**
- Produces:
  - `public enum LogLocator { public static let defaultDirectory: URL  /* ~/Library/Application Support/Upwork/Upwork/Logs */; public static func newestLog(in dir: URL) -> URL? }` — matches `^upwork\.\.\d{8}\.log$`, picks the greatest name.
  - `public final class LogTailer { public init(directory: URL); public func readNew() -> String }` — each call: locate newest log; if it differs from the current file, start the new one from offset 0; if file size < offset (truncated), reset to 0; return bytes from offset to EOF decoded as UTF-8 (lossy), advance offset. Returns `""` when there's no file. Uses `stat`-size check first so unchanged files cost no read.

- [ ] **Step 1: Write failing tests**
  - `locatorPicksNewestDay`: dir with `upwork..20261210.log`, `upwork..20261211.log`, `upwork.cmon.20261212.log`, `dash..upwork.20261212.log` → `upwork..20261211.log`
  - `locatorReturnsNilForMissingDir`: nonexistent dir → `nil`
  - `tailerReturnsWholeFileFirst`: file `"a\nb\n"` → `"a\nb\n"`, then `""`
  - `tailerReturnsOnlyAppendedBytes`: append `"c"` → `"c"`; append `"\n"` → `"\n"`
  - `tailerSwitchesToNewFile`: after reading day 10, create day 11 with `"x\n"` → `"x\n"`
  - `tailerResetsOnTruncate`: overwrite with shorter content `"z\n"` → `"z\n"`
- [ ] **Step 2: Run** `swift test --filter LogSourceTests` → FAIL
- [ ] **Step 3: Implement**
- [ ] **Step 4: Run** `swift test` (all) → PASS
- [ ] **Step 5: Commit** `"Add log file locator and tailer"`

---

### Task 6: Menu bar app, notifications, launch at login, bundle

**Files:**
- Modify: `Sources/WorkTimer/main.swift`
- Create: `Sources/WorkTimer/AppController.swift`, `Sources/WorkTimer/Notifier.swift`, `Resources/Info.plist`, `scripts/build-app.sh`

**Interfaces:**
- Consumes: `LogTailer`, `LogParser`, `ActivityStore`, `BlockClock.secondsRemaining`, `Presentation.display/shouldNotify/notificationBody`, `LogLocator.defaultDirectory`
- Produces: `build/WorkTimer.app`

Decisions:
- `main.swift`: `NSApplication.shared`, `setActivationPolicy(.accessory)`, delegate creates `@MainActor final class AppController`, `app.run()`.
- `AppController`: `NSStatusBar.system.statusItem(withLength: .variableLength)`; title via `attributedTitle` with `NSFont.monospacedDigitSystemFont(ofSize: NSFont.systemFontSize, weight: .regular)`; tint `.normal` → no colour attribute (system default), `.orange` → `NSColor.systemOrange`, `.red` → `NSColor.systemRed`.
- Tick: `Timer` every 1.0 s, `tolerance = 0.1`, added to `RunLoop.main` in `.common` mode, first fire at the next whole second. Each tick: `store.add(parser.feed(tailer.readNew()))`, `snapshot(now:)`, update title; if `shouldNotify` → `notifier.post(Presentation.notificationBody)` and set `lastNotifiedBlock = snapshot.blockStart`.
- Menu: status line (`"Last Upwork update HH:mm:ss"` or `"Upwork not tracking"`, disabled item, refreshed in `menuWillOpen`), separator, `"Launch at Login"` checkmark toggling `SMAppService.mainApp.register()/unregister()`, `"Quit Work Timer"` (⌘Q).
- First run (`UserDefaults` key `didSetLaunchAtLogin` absent): register launch at login, set key.
- `Notifier`: on init `requestAuthorization(options: [.alert, .sound])`; `post(_ body: String)` sends `UNNotificationRequest` with title `"Work Timer"`, immediate trigger.
- `Info.plist`: `CFBundleIdentifier local.worktimer.WorkTimer`, `CFBundleName Work Timer`, `CFBundleExecutable WorkTimer`, `CFBundlePackageType APPL`, `LSUIElement true`, `LSMinimumSystemVersion 15.0`, `CFBundleShortVersionString 0.1.0`, `CFBundleVersion 1`.
- `build-app.sh`: `set -euo pipefail`; `swift build -c release`; assemble `build/WorkTimer.app/Contents/{MacOS,Info.plist}`; `codesign --force --sign - build/WorkTimer.app`.

- [ ] **Step 1: Implement** the files above.
- [ ] **Step 2: Build** `scripts/build-app.sh` → exits 0; `codesign -v build/WorkTimer.app` → no output (valid).
- [ ] **Step 3: Run** `open build/WorkTimer.app`. Check: no Dock icon; menu bar shows `M:SS - N`, counting down each second; the notification permission prompt appears once.
- [ ] **Step 4: Cross-check the count against the log** with Upwork tracking:

```bash
python3 -I - <<'EOF'
import re,os,json,datetime as d
p=os.path.expanduser("~/Library/Application Support/Upwork/Upwork/Logs/upwork..%s.log"%d.date.today().strftime("%Y%m%d"))
now=d.datetime.now(); start=now.replace(minute=now.minute//10*10,second=0,microsecond=0)
t=open(p,errors="replace").read(); n=0
for m in re.finditer(r'^\[(\S+)\] .* - action \{\n(.*?)^\}$',t,re.M|re.S):
    ts=d.datetime.fromisoformat(m.group(1)); j=json.loads("{"+m.group(2)+"}")
    if j.get("type")=="TRACKER_SAVE_USER_ACTIVITY" and ts>=start: n+=j["payload"]["keyboardPresses"]+j["payload"]["mouseClicks"]
print(start.time(), n)
EOF
```
Expected: printed number equals the menu bar number (re-run right after an Upwork write if they differ by one entry).
- [ ] **Step 5: Nudge check**: with Upwork tracking, don't type or click from a block boundary; confirm the text turns orange at 4:59, a notification arrives at 3:00, the text turns red at 1:59, and one keypress (after Upwork's next write) returns it to normal. Moving the mouse only adds ` •` and keeps the colour.
- [ ] **Step 6: Off check**: pause the Upwork timer; within ~2 minutes the text shows `M:SS - off`, normal colour.
- [ ] **Step 7: Menu check**: status line correct; Launch at Login shows checked; `SMAppService.mainApp.status == .enabled` (System Settings › General › Login Items lists Work Timer); Quit works.
- [ ] **Step 8: Commit** `"Add menu bar app, notifications and bundle script"`
