import ApplicationServices

/// 포커스된 입력 칸에서 선택한 글자를 읽는다(손쉬운 사용 권한 필요).
public enum Selection {
    /// 글자를 고칠 수 있는 칸에 선택이 있을 때만 그 글자를 돌려준다.
    public static func selectedText() -> String? {
        guard AXIsProcessTrusted() else { return nil }
        let system = AXUIElementCreateSystemWide()
        AXUIElementSetMessagingTimeout(system, 0.2)  // 바쁜 앱 때문에 Ctrl+Enter가 늦어지지 않게(모든 요소에 적용된다)
        var focused: CFTypeRef?
        guard AXUIElementCopyAttributeValue(system, kAXFocusedUIElementAttribute as CFString, &focused) == .success,
            let focused, CFGetTypeID(focused) == AXUIElementGetTypeID()
        else { return nil }
        let element = focused as! AXUIElement
        var settable: DarwinBoolean = false
        guard AXUIElementIsAttributeSettable(element, kAXSelectedTextRangeAttribute as CFString, &settable) == .success,
              settable.boolValue
        else { return nil }
        var rangeValue: CFTypeRef?
        var range = CFRange()
        guard AXUIElementCopyAttributeValue(element, kAXSelectedTextRangeAttribute as CFString, &rangeValue) == .success,
              let rangeValue, CFGetTypeID(rangeValue) == AXValueGetTypeID(),
              AXValueGetValue(rangeValue as! AXValue, .cfRange, &range), range.length > 0
        else { return nil }
        var text: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, kAXSelectedTextAttribute as CFString, &text) == .success,
              let s = text as? String, !s.isEmpty
        else { return nil }
        return s
    }
}
