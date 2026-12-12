import AppKit

/// 한글 상태에서 글자를 붙여넣으려고 클립보드를 잠시 빌린다. 원본은 모든 항목, 모든 타입을 그대로 저장한다.
public final class ClipboardSwap {
    static let transient = NSPasteboard.PasteboardType("org.nspasteboard.TransientType")

    let pasteboard: NSPasteboard
    var saved: [[NSPasteboard.PasteboardType: Data]]?
    var generation = 0

    public init(pasteboard: NSPasteboard = .general) {
        self.pasteboard = pasteboard
    }

    /// 연달아 불러도 원본은 처음 한 번만 저장한다.
    public func put(_ text: String) {
        if saved == nil {
            saved = (pasteboard.pasteboardItems ?? []).map { item in
                Dictionary(uniqueKeysWithValues: item.types.compactMap { t in item.data(forType: t).map { (t, $0) } })
            }
        }
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
        pasteboard.setData(Data(), forType: Self.transient)  // 클립보드 기록 앱이 남기지 않게
        generation += 1
    }

    /// `after`초 뒤 되돌린다. 그사이 put이 또 있었으면 그 put의 예약이 되돌린다.
    public func scheduleRestore(after delay: TimeInterval, onFailure: @escaping () -> Void) {
        let gen = generation
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [self] in
            guard gen == generation else { return }
            if !restoreNow() { onFailure() }
        }
    }

    /// 되돌릴 것이 없으면 true. 되돌리기에 실패하면 false.
    @discardableResult
    public func restoreNow() -> Bool {
        guard let items = saved else { return true }
        saved = nil
        pasteboard.clearContents()
        if items.isEmpty { return true }
        return pasteboard.writeObjects(items.map { types in
            let item = NSPasteboardItem()
            for (t, data) in types { item.setData(data, forType: t) }
            return item
        })
    }
}
