# Work Timer

A macOS menu bar app for freelancers on Upwork's hourly contracts. It shows how
much time is left in the current Upwork 10-minute block and how much keyboard
and mouse input Upwork has recorded in it, and nudges you when a block is about
to end with none.

| Tracking | Under 5:00 left, nothing recorded | Under 2:00 left, nothing recorded |
|:---:|:---:|:---:|
| <img src="docs/images/menubar-tracking.png" alt="Menu bar showing 5:12 - 0 in white" width="228"> | <img src="docs/images/menubar-nudge.png" alt="Menu bar showing 4:58 - 0 in orange" width="228"> | <img src="docs/images/menubar-red.png" alt="Menu bar showing 1:44 - 0 in red" width="228"> |

## Why it exists

Upwork's desktop app tracks hourly work in 10-minute blocks that start on the
clock (:00, :10, :20 and so on). For each block it takes a screenshot and
records how much you typed and clicked. A block with no recorded input shows
up in your Work Diary with low or no activity, even if you were working.

Some real work produces very little input. Supervising coding agents is the
case this app was built for: you start an agent, read its output, think, and
several minutes can pass without a keypress. Other examples are reading a long
spec, reviewing a design or sitting in a call.

Upwork doesn't show you where you are in the current block or what it has
counted so far. Work Timer puts both in the menu bar, so when a block is
running out with nothing recorded, you notice in time to do the next real
piece of work: check on an agent, review its result or write the next prompt.

Work Timer is a timer and a reminder. It does not fake activity (see
[What it does not do](#what-it-does-not-do)).

## What you see

| Menu bar text | Meaning |
|---|---|
| `7:42 - 18` | 7 minutes 42 seconds left in this block; Upwork has recorded 18 keypresses and clicks in it so far. |
| `7:42 - 18 •` | Same, and the mouse moved during this block. Upwork records no count for movement, so it shows as a dot. |
| `7:42 - 0` | Tracking, but nothing recorded yet in this block. |
| `7:42 - off` | Upwork isn't tracking: it hasn't written an activity entry for over 2 minutes. |

The countdown runs from `9:59` to `0:00` and the count resets to 0 when a new
block starts.

### The nudge

When Upwork is tracking and the current block still has no keypresses or
clicks:

| Time left in block | What happens |
|---|---|
| under 5:00 | the text turns orange |
| 3:00 | one notification: "No activity this block. Check on your agents?" |
| under 2:00 | the text turns red |

A single keypress or click recorded by Upwork returns the text to normal for
the rest of the block. Mouse movement alone does not, on purpose: Upwork logs
no count for movement, and a block with only movement is the one worth a
second look. There is at most one notification
per block and none while Upwork is off.

### The menu

Click the menu bar text to see:

- when Upwork last wrote an activity entry (or "Upwork not tracking")
- **Launch at Login**, on by default
- **Quit Work Timer**

## Prerequisites

- **A Mac running macOS 15 (Sequoia) or later**, Apple silicon or Intel.
- **The Upwork desktop app**, installed, signed in and tracking time on an
  hourly contract. Work Timer reads the activity log this app writes. Without
  it, or while the timer is stopped, the menu bar shows `off`.
- **[Homebrew](https://brew.sh)** to install with one command, or a Swift 6
  toolchain to [build from source](#build-from-source).

Permissions: Work Timer only asks to show notifications. It doesn't need
Accessibility, Input Monitoring, Screen Recording or Full Disk Access, because
it never watches your input itself.

## Install

With [Homebrew](https://brew.sh):

```sh
brew install pradprat/tap/work-timer
open -a WorkTimer
```

The cask lives in [pradprat/homebrew-tap](https://github.com/pradprat/homebrew-tap).
Naming it in full adds the tap and trusts the cask in one step.

On first launch macOS asks for permission to show notifications (allow it to
get the 3:00 reminder), and the app turns on Launch at Login. The timer appears
at the right of the menu bar; there is no Dock icon or window.

The app is ad-hoc signed, not notarised. The cask removes the quarantine flag
so it opens normally. If you download the zip from the releases page by hand
instead, macOS will block it; run
`xattr -dr com.apple.quarantine WorkTimer.app` or build it yourself.

Update with `brew upgrade work-timer`. Remove with
`brew uninstall work-timer` (add `--zap` to delete its preferences too).

## How it works

### 1. The block clock

Upwork's blocks follow the wall clock in your local time zone: 10:00 to 10:10,
10:10 to 10:20, and so on. Work Timer works out the current block from the
system clock and redraws the countdown every second. A timestamp exactly on a
boundary, such as 10:10:00.000, belongs to the new block.

### 2. Reading Upwork's activity log

While its timer runs, the Upwork desktop app writes an entry to a daily log file
about once a minute:

```
~/Library/Application Support/Upwork/Upwork/Logs/upwork..YYYYMMDD.log
```

Each entry carries the keypresses and clicks since the previous entry and how
long ago the mouse last moved:

```
[2026-12-11T18:16:41.605] [INFO] fe.[default] - [INFO] <Redux> - action {
	"type": "TRACKER_SAVE_USER_ACTIVITY",
	"payload": {
		"keyboardPresses": 102,
		"mouseClicks": 0,
		"secondsSinceLast": { "input": 6, "keyPress": 14, "mouseClick": 74, "mouseMove": 6 },
		...
	}
}
```

Work Timer reads the newest `upwork..YYYYMMDD.log` file once at launch, then
every second reads only the bytes appended since the last read. It ignores
everything in the log except `TRACKER_SAVE_USER_ACTIVITY` entries. An entry
that is still being written is kept and finished on the next read, so nothing
is dropped or counted twice. When a new day's file appears after midnight, it
switches to that file.

### 3. Counting a block

- Each entry belongs to the block that contains its timestamp.
- **Count** = the sum of `keyboardPresses + mouseClicks` over the block's
  entries. Each entry covers only its own minute, so summing gives the block
  total, and the number matches what Upwork recorded.
- **Mouse dot**: shown when any entry says the mouse moved after the block
  started (entry time minus `secondsSinceLast.mouseMove`).
- **Tracking on/off**: Upwork writes an entry every minute even when you're
  idle (with zero counts), so a gap of more than 120 seconds means its timer is
  stopped or the Mac was asleep. The display shows `off` until the next entry
  arrives.

### Limits

- **The count lags by up to about a minute**, because Upwork writes once a
  minute. Input you make in the last minute of a block may appear only after
  the block has ended.
- **Edges of a block are approximate.** An entry covers roughly the minute
  before its timestamp, so the first entry of a new block may include some
  input from the end of the previous one.
- **The log format is not a public interface.** An Upwork update could change
  it. If the menu bar stays at `off` while Upwork is clearly tracking, the
  format has probably changed: please open an issue.

The full design notes are in
[`docs/superpowers/specs`](docs/superpowers/specs/2026-12-11-work-timer-design.md).

## What it does not do

- It never generates input: no mouse jiggling, no synthetic keypresses, no
  "keep active" mode.
- It never changes, deletes or writes to anything of Upwork's. It only reads
  the log.
- It makes no network requests and keeps no history. Nothing leaves your Mac.
- It doesn't show anything to your clients or change what they see.

## Troubleshooting

| Problem | What to check |
|---|---|
| Always shows `off` | Is the Upwork desktop app running with its timer started? Does `~/Library/Application Support/Upwork/Upwork/Logs/` contain an `upwork..YYYYMMDD.log` file for today? |
| The count lags behind what I typed | Expected: Upwork writes about once a minute. |
| No notification at 3:00 | Allow notifications for Work Timer in System Settings → Notifications. |
| macOS says the app can't be opened | You probably downloaded the zip by hand. Install with Homebrew, or run `xattr -dr com.apple.quarantine /Applications/WorkTimer.app`. |
| It doesn't start at login | Turn on **Launch at Login** in its menu, and check System Settings → General → Login Items. |

## Build from source

Needs a Swift 6 toolchain (Xcode or the Command Line Tools).

```sh
scripts/build-app.sh
open build/WorkTimer.app
```

The script builds a universal release binary and wraps it in an ad-hoc-signed
`build/WorkTimer.app`.

## Tests

```sh
swift test
```

## Project layout

| Path | What's there |
|---|---|
| `Sources/WorkTimerCore/` | The tested logic: block clock, log parser, per-block totals, display and nudge rules, log file locator and tailer. No UI. |
| `Sources/WorkTimer/` | The AppKit app: menu bar item, 1-second timer, notifications, launch at login. |
| `Tests/WorkTimerCoreTests/` | Unit tests for the core, using captured log excerpts. |
| `scripts/` | `build-app.sh` builds the `.app` (and release zip); `update-cask.sh` updates the Homebrew cask. |
| `Resources/Info.plist` | The app bundle's metadata. |

## Releasing

1. `git tag v0.2.0 && git push origin v0.2.0`. The `release` workflow runs the
   tests, builds `WorkTimer-0.2.0.zip` and publishes a
   GitHub release. The version comes from the tag.
2. `scripts/update-cask.sh 0.2.0` writes the new version and checksum into
   the cask in a `homebrew-tap` checkout next to this repo and commits it.
   Push that repo; `brew upgrade` picks it up.

## Disclaimer

Work Timer is an independent project. It is not affiliated with, endorsed by
or supported by Upwork. "Upwork" is a trademark of its owner.

## License

[MIT](LICENSE)
