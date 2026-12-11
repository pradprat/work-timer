# Work Timer — design

Date: 2026-12-11
Status: draft, awaiting approval

## Intent

While coding agents run, the user often goes several minutes without touching
the keyboard or mouse. Upwork's desktop tracker scores time in 10-minute blocks,
and a block with no input is recorded as idle even though the work is real.

Work Timer is a macOS menu bar app that shows, at a glance, how much time is
left in the current Upwork block and how much input Upwork has recorded in it.
If the count is still 0 late in a block, that is the cue to do real work:
check an agent, review its output, write the next prompt.

## What it shows

One line in the menu bar:

```
9:10 - 2
```

- `9:10` — `M:SS` countdown to the next 10-minute clock boundary
  (:00, :10, :20, :30, :40, :50). Range `9:59` … `0:00`. Ticks every second.
- `2` — keypresses + mouse clicks Upwork has logged in the current block.
  Resets to 0 at each boundary.
- ` •` suffix — shown when the mouse moved during the current block (Upwork
  treats movement as activity but does not log a count for it).
- `9:10 - off` — Upwork is not tracking (no activity entry in the last
  ~120 s). The countdown keeps running; no colours or notifications while off.

Digits use a monospaced-digit font so the item does not change width each second.

### Attention ("nudge")

Only when tracking is on and the block count is 0. Mouse movement alone (the
` •` dot) does **not** count: a block with only movement still gets the nudge
(user's decision — stricter on purpose).

| Time left | Effect |
|---|---|
| < 5:00 | text turns orange |
| < 2:00 | text turns red |
| ≤ 3:00 | one macOS notification per block: "No activity this block. Check on your agents?" |

Any keypress or click recorded in the block returns the text to the normal colour and
cancels the pending notification for that block.

### Menu (on click)

- Status line, e.g. "Last Upwork update 18:17:26" or "Upwork not tracking"
- Launch at login (toggle, on by default after first run)
- Quit

## Data source

Upwork's own log, so the number matches what Upwork recorded. No input
monitoring of our own.

- Directory: `~/Library/Application Support/Upwork/Upwork/Logs/`
- File: `upwork..YYYYMMDD.log` (note the double dot), one per local day.
  Use the newest file by date in the name; switch when a new day's file appears.
  Do not read `upwork.cmon.*` or `dash..*` files.
- Upwork appends about once per minute an entry like:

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

- The header timestamp is **local time** (no zone suffix). Each entry
  is attributed to the block that contains its header timestamp.
  (An entry covers roughly the minute before it, so the first entry after a
  boundary slightly over-credits the new block. Accepted: it is how the data
  arrives, and the alternative is guessing.)
- Block count = sum of `keyboardPresses + mouseClicks` over the block's entries.
- Mouse dot = any entry in the block where
  `headerTime − secondsSinceLast.mouseMove ≥ blockStart`.
- Tracking "on" = newest entry's header timestamp is within the last 120 s.
  Upwork writes an entry every minute even with zero input (verified: 294 of
  364 entries on 2026-12-11 were zeros), so idle shows as count 0, and "off"
  only appears when Upwork really stops tracking.
- Each entry's counts cover only its own interval (not a running total), so
  summing per block is correct (verified against the 2026-12-11 log).
- The log also contains many other action types and multi-line JSON; parse
  only `TRACKER_SAVE_USER_ACTIVITY` entries and tolerate malformed or partial
  (still being written) entries by skipping them and retrying on the next read.
- On launch, read the current day's file from the start of the current block
  (scanning back is fine; files are a few MB). After that, read only appended
  bytes.

## Goals

- Countdown and count are always visible, accurate to Upwork's own data.
- A 0-count block gets noticed in time to do something about it.
- Runs all day unnoticed: near-zero CPU, no Dock icon, starts at login.

## Non-goals

- History, charts, daily totals, earnings.
- Showing anything to the client, or changing what Upwork records.
- Supporting trackers other than Upwork, or Windows/Linux.
- Distribution (App Store, notarisation). Personal use on this Mac.

## Anti-goals (failure even if it works)

- Generating any input (no mouse jiggling, no synthetic keypresses, no
  "keep active" mode). The app only reads and displays.
- A count that disagrees with what Upwork recorded.
- Noticeable battery or CPU cost, or frequent notifications.

## Constraints

- macOS 27 (Apple silicon), Xcode with Swift 6.4 installed.
- Must be an unsandboxed `.app` bundle: it reads another app's
  Application Support folder, and notifications + launch-at-login need a
  real bundle with a bundle identifier.
- No Accessibility or Input Monitoring permission. Only the notification
  permission prompt on first run.

## Approaches considered

1. **Native Swift menu bar app** — chosen. Cheapest to run all day, real
   notifications and colours, can react to log appends immediately.
2. SwiftBar plugin — quick to write, but needs SwiftBar installed, a per-second
   script run for the countdown, and notification workarounds.
3. Electron/Tauri — dropped; a web runtime for one line of text.

Also decided: read Upwork's log rather than monitoring input directly
(matches Upwork exactly, no permissions; trade-off: count can lag up to ~60 s,
and mouse movement is a dot, not a number).

## Decided by the user

- Countdown is `M:SS` to the next 10-minute boundary.
- Count is keypresses + clicks (mouse movement wanted too; shown as a dot
  because Upwork logs no count for it).
- Data from Upwork's log (approach A).
- Nudge: colours plus one notification per idle block.
- Only keypresses and clicks stop the nudge; mouse movement alone does not.
- Native Swift.

## Calls made by the assistant (correctable)

- Thresholds: orange < 5:00, red < 2:00, notification at 3:00 left.
- "off" after 120 s with no entry.
- Menu contents above; launch at login on by default.
- Mouse-move dot rather than no movement signal at all.

## Left to the builder

- Project layout and build method (Swift Package + a script that assembles
  and ad-hoc signs the `.app`, or an Xcode project).
- How appends are detected (file-system event source vs. checking file size on
  the 1 s tick — both are fine at this scale).
- Bundle identifier, app icon, exact notification wording.
- Unit tests for the parser and block maths using captured log excerpts.
