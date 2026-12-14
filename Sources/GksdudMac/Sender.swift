import AppKit
import CoreGraphics

/// 화면 글자를 고치려고 키 이벤트를 보낸다. 보낸 이벤트에는 표시를 붙여 키 기록에서 거른다.
public enum Sender {
    public static let marker: Int64 = 0x676B7364
    static let source = CGEventSource(stateID: .privateState)

    @discardableResult
    static func post(_ event: CGEvent?, flags: CGEventFlags = []) -> Bool {
        guard let event else { return false }
        event.flags = flags  // 사용자가 누르고 있는 Ctrl이 섞이지 않게
        event.setIntegerValueField(.eventSourceUserData, value: marker)
        event.post(tap: .cghidEventTap)
        return true
    }

    @discardableResult
    static func key(_ code: CGKeyCode, flags: CGEventFlags = []) -> Bool {
        let down = post(CGEvent(keyboardEventSource: source, virtualKey: code, keyDown: true), flags: flags)
        let up = post(CGEvent(keyboardEventSource: source, virtualKey: code, keyDown: false), flags: flags)
        return down && up
    }

    @discardableResult
    static func text(_ s: String) -> Bool {
        var units = Array(s.utf16)
        var ok = true
        for down in [true, false] {
            let event = CGEvent(keyboardEventSource: source, virtualKey: 0, keyDown: down)
            event?.keyboardSetUnicodeString(stringLength: units.count, unicodeString: &units)
            ok = post(event) && ok
        }
        return ok
    }

    /// `delete`글자 지우고 `insert`를 넣는다. 입력 소스는 바꾸지 않는다.
    /// 한글 상태: 띄어쓰기로 조합 중인 글자를 끝내고, 그 띄어쓰기까지 지운 뒤 붙여넣는다(되돌리기는 부르는 쪽이 예약한다).
    /// 영문 상태: 지운 뒤 글자를 하나씩 보낸다. `paste`면 붙여넣는다(곧 한글 입력기로 바꿀 때: 늦게 닿은 글자가 ㅁ으로 읽히지 않게).
    public static func send(delete: Int, insert: String, korean: Bool, paste: Bool, clipboard: ClipboardSwap) -> Bool {
        var ok = true
        if korean {
            ok = key(49) && ok
            for _ in 0..<(delete + 1) { ok = key(51) && ok }
        } else {
            for _ in 0..<delete { ok = key(51) && ok }
        }
        if korean || paste {
            if !insert.isEmpty {
                clipboard.put(insert)
                ok = key(9, flags: .maskCommand) && ok  // Cmd+V
            }
        } else {
            for ch in insert { ok = text(String(ch)) && ok }
        }
        return ok
    }

    /// 선택한 글자를 `text`로 바꾼다. 붙여넣기는 선택을 바로 바꾸고, 줄바꿈이 있어도 보내기로 오인되지 않는다.
    /// (되돌리기는 부르는 쪽이 예약한다.)
    public static func replaceSelection(with text: String, clipboard: ClipboardSwap) -> Bool {
        clipboard.put(text)
        return key(9, flags: .maskCommand)  // Cmd+V
    }
}
