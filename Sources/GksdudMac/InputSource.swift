import Carbon
import Foundation

public enum InputSource {
    public static func currentID() -> String { id(of: TISCopyCurrentKeyboardInputSource().takeRetainedValue()) }

    public static func isKorean(_ id: String) -> Bool { id.hasPrefix("com.apple.inputmethod.Korean") }

    /// 고친 뒤 맞출 입력 소스. 한글은 켜 둔 것 중 처음 한글 입력기, 영문은 지금 쓰는 영문 자판(ABC 등).
    public static func defaultID(korean: Bool) -> String? {
        if !korean { return TISCopyCurrentASCIICapableKeyboardLayoutInputSource().map { id(of: $0.takeRetainedValue()) } }
        return list([kTISPropertyInputSourceIsSelectCapable as String: true]).lazy.map(id).first(where: isKorean)
    }

    /// 켜 둔 입력 소스 중 `id`를 고른다.
    @discardableResult
    public static func select(_ id: String) -> Bool {
        guard let source = list([kTISPropertyInputSourceID as String: id]).first else { return false }
        return TISSelectInputSource(source) == noErr
    }

    /// 고친 뒤 `id`로 바꾼다. 켜 둔 "이전 입력 소스 선택" 단축키가 있으면 그 키를 보낸다: 사용자가 한/영을 누른 것과 같아서
    /// 앞의 앱도 따라 바뀐다. 백그라운드 앱이 `select`로 한글 입력기를 고르면 메뉴 막대만 바뀌고 앞의 앱은 영문 그대로일 때가 있다.
    /// 단축키가 없으면 직접 고른다. 어떻게 바꿨는지("shortcut", "select")를, 못 바꿨으면 nil을 돌려준다.
    /// (단축키는 바로 전 입력 소스로 가므로, 입력 소스를 둘만 켜 둔 Mac에서 맞다.)
    public static func switchTo(_ id: String) -> String? {
        if let s = previousSourceShortcut(), Sender.key(s.key, flags: s.flags) { return "shortcut" }
        return select(id) ? "select" : nil
    }

    /// 시스템 설정 > 키보드 > 단축키 > 입력 소스 > "이전 입력 소스 선택". 꺼져 있으면 nil.
    public static func previousSourceShortcut() -> (key: CGKeyCode, flags: CGEventFlags)? {
        let hotkeys = UserDefaults(suiteName: "com.apple.symbolichotkeys")?.dictionary(forKey: "AppleSymbolicHotKeys")
        return shortcut(hotkeys?["60"] as? [String: Any])
    }

    /// 단축키 항목 하나: ["enabled": true, "value": ["parameters": [문자, 키코드, 수정키]]]. 수정키 값은 CGEventFlags와 같다.
    public static func shortcut(_ entry: [String: Any]?) -> (key: CGKeyCode, flags: CGEventFlags)? {
        guard let entry, entry["enabled"] as? Bool == true,
              let p = (entry["value"] as? [String: Any])?["parameters"] as? [Int], p.count == 3 else { return nil }
        return (CGKeyCode(p[1]), CGEventFlags(rawValue: UInt64(p[2])))
    }

    private static func list(_ filter: [String: Any]) -> [TISInputSource] {
        TISCreateInputSourceList(filter as CFDictionary, false)?.takeRetainedValue() as? [TISInputSource] ?? []
    }

    private static func id(of source: TISInputSource) -> String {
        guard let p = TISGetInputSourceProperty(source, kTISPropertyInputSourceID) else { return "?" }
        return Unmanaged<CFString>.fromOpaque(p).takeUnretainedValue() as String
    }

    /// 입력 소스가 바뀔 때마다(한/영 키, 메뉴, 다른 앱) 메인 큐에서 새 입력 소스 ID를 알려준다.
    public static func observe(_ handler: @escaping (String) -> Void) {
        DistributedNotificationCenter.default().addObserver(
            forName: Notification.Name(kTISNotifySelectedKeyboardInputSourceChanged as String), object: nil, queue: .main
        ) { _ in handler(currentID()) }
    }
}
