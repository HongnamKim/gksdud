import Foundation

/// JSON 한 줄씩 파일 끝에 붙인다.
public enum JSONLines {
    struct InvalidObject: Error {}

    public static func append(_ object: [String: Any], to url: URL) throws {
        guard JSONSerialization.isValidJSONObject(object) else { throw InvalidObject() }
        var data = try JSONSerialization.data(withJSONObject: object, options: [.sortedKeys, .withoutEscapingSlashes])
        data.append(0x0A)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        if let handle = try? FileHandle(forWritingTo: url) {
            defer { try? handle.close() }
            try handle.seekToEnd()
            try handle.write(contentsOf: data)
        } else {
            try data.write(to: url)
        }
    }
}

/// 문제를 찾기 위한 기록. 하루 한 파일(`yyyy-MM-dd.jsonl`), `keepDays`일이 지나면 지운다.
public final class EventLog {
    public let directory: URL
    let keepDays: Int
    let now: () -> Date
    public private(set) var failures = 0
    private var lastFile: URL?

    private let dayFormat: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.calendar = Calendar(identifier: .gregorian)
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    private let timeFormat: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        f.timeZone = .current
        return f
    }()

    public init(directory: URL, keepDays: Int = 30, now: @escaping () -> Date = Date.init) {
        self.directory = directory
        self.keepDays = keepDays
        self.now = now
    }

    public var todayFile: URL {
        directory.appendingPathComponent(dayFormat.string(from: now()) + ".jsonl")
    }

    /// 실패해도 던지지 않는다(기록 때문에 변환이 멈추면 안 된다). 실패 횟수만 센다.
    /// 날짜가 바뀌면(켠 직후 포함) 오래된 파일을 지운다.
    public func write(_ event: String, _ fields: [String: Any] = [:]) {
        let file = todayFile
        if file != lastFile {
            lastFile = file
             prune()
        }
        var object = fields
        object["t"] = timeFormat.string(from: now())
        object["event"] = event
        do {
            try JSONLines.append(object, to: file)
        } catch {
            failures += 1
        }
    }

    public func prune() {
        let fm = FileManager.default
        guard let names = try? fm.contentsOfDirectory(atPath: directory.path),
              let cutoff = Calendar.current.date(byAdding: .day, value: -keepDays, to: now())
        else { return }
        for name in names where name.hasSuffix(".jsonl") {
            guard let date = dayFormat.date(from: String(name.dropLast(".jsonl".count))), date < cutoff else { continue }
            try? fm.removeItem(at: directory.appendingPathComponent(name))
        }
    }

    public func todayCounts() -> (fixes: Int, undos: Int) {
        guard let text = try? String(contentsOf: todayFile, encoding: .utf8) else { return (0, 0) }
        var fixes = 0, undos = 0
        for line in text.split(separator: "\n") {
            guard let row = try? JSONSerialization.jsonObject(with: Data(line.utf8)) as? [String: Any],
                  row["event"] as? String == "press"
            else { continue }
            switch row["action"] as? String {
            case "fix": fixes += 1
            case "undo": undos += 1
            default: break
            }
        }
        return (fixes, undos)
    }
}
