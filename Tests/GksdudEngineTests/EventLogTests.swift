import Foundation
import GksdudEngine
import Testing

private func day(_ y: Int, _ m: Int, _ d: Int, hour: Int = 12) -> Date {
    Calendar.current.date(from: DateComponents(year: y, month: m, day: d, hour: hour))!
}

private func tempDir() -> URL {
    FileManager.default.temporaryDirectory.appendingPathComponent("gksdud-test-\(UUID().uuidString)")
}

private func lines(_ url: URL) throws -> [[String: Any]] {
    try String(contentsOf: url, encoding: .utf8).split(separator: "\n").map {
        try JSONSerialization.jsonObject(with: Data($0.utf8)) as! [String: Any]
    }
}

struct EventLogTests {
    @Test("한 줄에 한 건, t와 event가 들어간다")
    func oneLinePerEvent() throws {
        let log = EventLog(directory: tempDir(), now: { day(2026, 12, 12) })
        log.write("start", ["version": "0.1.0"])
        let rows = try lines(log.todayFile)
        #expect(rows.count == 1)
        #expect(rows[0]["event"] as? String == "start")
        #expect(rows[0]["version"] as? String == "0.1.0")
        #expect(rows[0]["t"] is String)
        #expect(log.todayFile.lastPathComponent == "2026-12-12.jsonl")
    }

    @Test("날짜가 바뀌면 새 파일")
    func newFilePerDay() throws {
        var now = day(2026, 12, 12)
        let dir = tempDir()
        let log = EventLog(directory: dir, now: { now })
        log.write("start")
        now = day(2026, 12, 13)
        log.write("stop")
        let files = try FileManager.default.contentsOfDirectory(atPath: dir.path).sorted()
        #expect(files == ["2026-12-12.jsonl", "2026-12-13.jsonl"])
    }

    @Test("30일 지난 파일만 지운다")
    func pruneOldFiles() throws {
        let dir = tempDir()
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        for name in ["2026-11-01.jsonl", "2026-11-20.jsonl", "2026-12-12.jsonl"] {
            try Data().write(to: dir.appendingPathComponent(name))
        }
        EventLog(directory: dir, now: { day(2026, 12, 12) }).prune()
        let files = try FileManager.default.contentsOfDirectory(atPath: dir.path).sorted()
        #expect(files == ["2026-11-20.jsonl", "2026-12-12.jsonl"])
    }

    @Test("날짜가 바뀌면 오래된 파일을 지운다(켜 둔 채 지내도)")
    func prunesWhenDayChanges() throws {
        var now = day(2026, 11, 1)
        let dir = tempDir()
        let log = EventLog(directory: dir, now: { now })
        log.write("start")
        now = day(2026, 12, 12)
        log.write("press", ["action": "none"])
        let files = try FileManager.default.contentsOfDirectory(atPath: dir.path).sorted()
        #expect(files == ["2026-12-12.jsonl"])
    }

    @Test("오늘 고침·되돌림 횟수")
    func todayCounts() {
        let log = EventLog(directory: tempDir(), now: { day(2026, 12, 12) })
        log.write("press", ["action": "fix"])
        log.write("press", ["action": "fix"])
        log.write("press", ["action": "undo"])
        log.write("press", ["action": "none"])
        log.write("source", ["id": "x"])
        let counts = log.todayCounts()
        #expect(counts.fixes == 2)
        #expect(counts.undos == 1)
    }

    @Test("쓸 수 없는 폴더여도 던지지 않는다")
    func writeFailureDoesNotThrow() throws {
        let file = tempDir()
        try Data().write(to: file)  // 폴더 자리에 파일이 있다
        let log = EventLog(directory: file.appendingPathComponent("logs"), now: { day(2026, 12, 12) })
        log.write("start")
        #expect(log.failures == 1)
    }
}
