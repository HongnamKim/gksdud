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
