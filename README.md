# Work Timer

A macOS menu bar app that shows how much time is left in the current Upwork
10-minute block and how much input Upwork has recorded in it.

```
7:42 - 18 •
```

- `7:42` is the countdown to the next 10-minute clock boundary (:00, :10, :20 …).
- `18` is the keypresses plus mouse clicks Upwork has logged in this block. It resets to 0 at each boundary.
- `•` means the mouse moved during the block. Upwork logs no count for movement, so it shows as a dot.
- `7:42 - off` means Upwork is not tracking (no activity entry in the last 2 minutes).

When tracking is on and the block still has no keypresses or clicks, the text
turns orange under 5:00 and red under 2:00, and one notification appears at
3:00 left. Mouse movement alone does not clear this.

It was built for long stretches of supervising coding agents, where real work
can go several minutes without a keypress.

## What it does not do

Work Timer only reads and displays. It never generates input (no mouse
jiggling, no synthetic keypresses), never changes what Upwork records, and
makes no network requests.

## How it works

Upwork's desktop app writes an activity entry to its log about once a minute:

```
~/Library/Application Support/Upwork/Upwork/Logs/upwork..YYYYMMDD.log
```

Work Timer tails the newest of these files and sums `keyboardPresses +
mouseClicks` from the `TRACKER_SAVE_USER_ACTIVITY` entries in the current
block, so the number matches what Upwork recorded. Because Upwork writes once
a minute, the count can lag by up to about 60 seconds.

The log format is not a public Upwork interface and may change with an Upwork
update. If the count stops updating, the format has probably changed.

The design notes are in [`docs/superpowers/specs`](docs/superpowers/specs/2026-12-11-work-timer-design.md).

## Requirements

- macOS 15 or later (Apple silicon or Intel)
- The Upwork desktop app, signed in and tracking

## Install

With [Homebrew](https://brew.sh):

```sh
brew tap pradprat/work-timer https://github.com/pradprat/work-timer
brew trust --cask pradprat/work-timer/work-timer
brew install --cask work-timer
open -a WorkTimer
```

The `brew trust` step is needed on Homebrew 7 and later, which refuses casks
from third-party taps until you trust them.

On first launch macOS asks for notification permission, and the app turns on
Launch at Login (toggle it in the menu).

The app is ad-hoc signed, not notarised. The cask removes the quarantine flag
so it opens normally. If you download the zip from the releases page by hand
instead, macOS will block it; run
`xattr -dr com.apple.quarantine WorkTimer.app` or build it yourself.

Update with `brew upgrade --cask work-timer`. Remove with
`brew uninstall --cask work-timer` (add `--zap` to delete its preferences too).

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

The core logic (block maths, log parsing, per-block totals, display rules,
log tailing) lives in `Sources/WorkTimerCore` and is covered by tests. The
AppKit menu bar code is in `Sources/WorkTimer`.

## Releasing

1. `git tag v0.2.0 && git push origin v0.2.0`. The `release` workflow runs the
   tests, builds `WorkTimer-0.2.0.zip` and publishes a
   GitHub release. The version comes from the tag.
2. `scripts/update-cask.sh 0.2.0` writes the new version and checksum into
   `Casks/work-timer.rb`. Commit and push it; `brew upgrade` picks it up.

## Disclaimer

Work Timer is an independent project. It is not affiliated with, endorsed by
or supported by Upwork. "Upwork" is a trademark of its owner.

## License

[MIT](LICENSE)
