import Carbon
import Foundation

public enum InputSource {
    public static func currentID() -> String {
        let source = TISCopyCurrentKeyboardInputSource().takeRetainedValue()
        guard let p = TISGetInputSourceProperty(source, kTISPropertyInputSourceID) else { return "?" }
        return Unmanaged<CFString>.fromOpaque(p).takeUnretainedValue() as String
    }

    public static func isKorean(_ id: String) -> Bool { id.hasPrefix("com.apple.inputmethod.Korean") }

    /// 입력 소스가 바뀔 때마다(한/영 키, 메뉴, 다른 앱) 메인 큐에서 새 입력 소스 ID를 알려준다.
    public static func observe(_ handler: @escaping (String) -> Void) {
        DistributedNotificationCenter.default().addObserver(
            forName: Notification.Name(kTISNotifySelectedKeyboardInputSourceChanged as String), object: nil, queue: .main
        ) { _ in handler(currentID()) }
    }
}
