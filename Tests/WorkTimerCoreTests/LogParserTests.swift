import Testing
import Foundation
@testable import WorkTimerCore

let activityEntry = """
[2026-12-11T18:16:41.605] [INFO] fe.[default] - [INFO] <Redux> - action {
\t"type": "TRACKER_SAVE_USER_ACTIVITY",
\t"payload": {
\t\t"keyboardPresses": 102,
\t\t"mouseClicks": 0,
\t\t"secondsSinceLast": {
\t\t\t"input": 6,
\t\t\t"keyPress": 14,
\t\t\t"mouseClick": 74,
\t\t\t"mouseMove": 6
\t\t},
\t\t"activeWindowTitle": null,
\t\t"taskMemo": {
\t\t\t"memo": "",
\t\t\t"task": {
\t\t\t\t"id": "",
\t\t\t\t"description": ""
\t\t\t}
\t\t}
\t}
}

"""

let pendingEntry = """
[2026-12-11T18:16:20.276] [INFO] fe.[default] - [INFO] <Redux> - action {
\t"type": "TRACKER_SAVE_PENDING_LOG",
\t"payload": {
\t\t"nested": {
\t\t\t"keyboardPresses": 999
\t\t}
\t}
}

"""

let expected = ActivityEntry(time: local("2026-12-11 18:16:41.605"), keyPresses: 102, clicks: 0, secondsSinceMouseMove: 6)

@Test func parsesActivityEntry() {
    var p = LogParser(timeZone: cal.timeZone)
    #expect(p.feed(activityEntry) == [expected])
}

@Test func ignoresOtherActionTypes() {
    var p = LogParser(timeZone: cal.timeZone)
    #expect(p.feed(pendingEntry + activityEntry) == [expected])
}

@Test func ignoresNonActionLines() {
    var p = LogParser(timeZone: cal.timeZone)
    let noise = "[2026-12-11T18:16:30.000] [INFO] main - something happened\n[2026-12-11T18:16:31.000] [WARN] net - retry {x}\n"
    #expect(p.feed(noise + activityEntry + noise) == [expected])
}

@Test func partialEntryCompletesOnNextFeed() {
    var p = LogParser(timeZone: cal.timeZone)
    let cut = activityEntry.index(activityEntry.startIndex, offsetBy: 150)
    #expect(p.feed(String(activityEntry[..<cut])) == [])
    #expect(p.feed(String(activityEntry[cut...])) == [expected])
    #expect(p.feed("") == [])
}

@Test func malformedEntryIsSkipped() {
    var p = LogParser(timeZone: cal.timeZone)
    let broken = "[2026-12-11T18:15:41.605] [INFO] fe.[default] - [INFO] <Redux> - action {\n\t\"type\": \"TRACKER_SAVE_USER_ACTIVITY\",,,\n}\n"
    #expect(p.feed(broken + activityEntry) == [expected])
}

@Test func headerInterruptingOpenEntryDiscardsIt() {
    var p = LogParser(timeZone: cal.timeZone)
    let truncated = "[2026-12-11T18:15:41.605] [INFO] fe.[default] - [INFO] <Redux> - action {\n\t\"type\": \"TRACKER_SAVE_USER_ACTIVITY\",\n"
    #expect(p.feed(truncated + activityEntry) == [expected])
}
