import Testing
import Foundation
@testable import WorkTimerCore

func tempDir() -> URL {
    let d = FileManager.default.temporaryDirectory.appendingPathComponent("worktimer-\(UUID().uuidString)")
    try! FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
    return d
}
func write(_ s: String, _ name: String, in d: URL) {
    try! Data(s.utf8).write(to: d.appendingPathComponent(name))
}
func append(_ bytes: [UInt8], _ name: String, in d: URL) {
    let h = try! FileHandle(forWritingTo: d.appendingPathComponent(name))
    h.seekToEndOfFile(); h.write(Data(bytes)); try! h.close()
}
func append(_ s: String, _ name: String, in d: URL) { append(Array(s.utf8), name, in: d) }

let day10 = "upwork..20261210.log", day11 = "upwork..20261211.log"

@Test func locatorPicksNewestDay() {
    let d = tempDir()
    for n in [day10, day11, "upwork.cmon.20261212.log", "dash..upwork.20261212.log"] { write("", n, in: d) }
    #expect(LogLocator.newestLog(in: d)?.lastPathComponent == day11)
}
@Test func locatorReturnsNilForMissingDir() {
    #expect(LogLocator.newestLog(in: URL(fileURLWithPath: "/nonexistent/\(UUID().uuidString)")) == nil)
}
@Test func defaultDirectoryIsUpworkLogs() {
    #expect(LogLocator.defaultDirectory.path.hasSuffix("Library/Application Support/Upwork/Upwork/Logs"))
}
@Test func tailerReturnsWholeFileFirst() {
    let d = tempDir(); write("a\nb\n", day10, in: d)
    let t = LogTailer(directory: d)
    #expect(t.readNew() == "a\nb\n")
    #expect(t.readNew() == "")
}
@Test func tailerReturnsOnlyAppendedBytes() {
    let d = tempDir(); write("a\n", day10, in: d)
    let t = LogTailer(directory: d); _ = t.readNew()
    append("c", day10, in: d); #expect(t.readNew() == "c")
    append("\n", day10, in: d); #expect(t.readNew() == "\n")
}
@Test func tailerSwitchesToNewFile() {
    let d = tempDir(); write("a\n", day10, in: d)
    let t = LogTailer(directory: d); _ = t.readNew()
    write("x\n", day11, in: d)
    #expect(t.readNew() == "x\n")
}
@Test func tailerResetsOnTruncate() {
    let d = tempDir(); write("aaaa\nbbbb\n", day10, in: d)
    let t = LogTailer(directory: d); _ = t.readNew()
    write("z\n", day10, in: d)
    #expect(t.readNew() == "z\n")
}
@Test func tailerHoldsBackSplitMultibyteCharacter() {
    let d = tempDir(); write("", day10, in: d)
    let t = LogTailer(directory: d)
    let dot = Array("•".utf8)   // 3 bytes
    append([UInt8(ascii: "a")] + dot.prefix(2), day10, in: d)
    #expect(t.readNew() == "a")
    append(Array(dot.suffix(1)) + [UInt8(ascii: "\n")], day10, in: d)
    #expect(t.readNew() == "•\n")
}
@Test func tailerEmptyWhenNoFile() {
    #expect(LogTailer(directory: tempDir()).readNew() == "")
}
