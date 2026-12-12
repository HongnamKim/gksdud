import CoreGraphics
import Foundation

public struct ObservedEvent {
    public let isKey: Bool           // keyDown
    public let isFlagsChanged: Bool  // 보조 키만 누름(Caps Lock, fn 등)
    public let keyCode: Int
    public let shift, command, control, option, capsLock: Bool
    public let characters: Int       // 이벤트에 실린 글자 수
}

/// 듣기 전용 키 탭. 입력을 붙잡지 않는다(.listenOnly). 우리가 보낸 이벤트는 거른다.
public enum KeyListener {
    static var tap: CFMachPort?
    static var onEvent: ((ObservedEvent) -> Void)?
    static var onRestart: ((String) -> Void)?

    static let callback: CGEventTapCallBack = { _, type, event, _ in
        if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
            if let tap { CGEvent.tapEnable(tap: tap, enable: true) }
            let why = type == .tapDisabledByTimeout ? "timeout" : "user_input"
            DispatchQueue.main.async { onRestart?(why) }
            return Unmanaged.passUnretained(event)
        }
        guard event.getIntegerValueField(.eventSourceUserData) != Sender.marker else {
            return Unmanaged.passUnretained(event)
        }
        let flags = event.flags
        var length = 0
        if type == .keyDown {
            var units = [UniChar](repeating: 0, count: 8)
            event.keyboardGetUnicodeString(maxStringLength: units.count, actualStringLength: &length, unicodeString: &units)
        }
        let observed = ObservedEvent(
            isKey: type == .keyDown, isFlagsChanged: type == .flagsChanged,
            keyCode: Int(event.getIntegerValueField(.keyboardEventKeycode)),
            shift: flags.contains(.maskShift), command: flags.contains(.maskCommand),
            control: flags.contains(.maskControl), option: flags.contains(.maskAlternate),
            capsLock: flags.contains(.maskAlphaShift), characters: length)
        DispatchQueue.main.async { onEvent?(observed) }
        return Unmanaged.passUnretained(event)
    }

    /// 백그라운드 스레드에서 탭을 만든다. 권한이 없어 실패하면 2초마다 다시 시도한다. 알림은 메인 큐에서 온다.
    public static func start(onEvent: @escaping (ObservedEvent) -> Void, onRestart: @escaping (String) -> Void) {
        self.onEvent = onEvent
        self.onRestart = onRestart
        Thread {
            let types: [CGEventType] = [.keyDown, .flagsChanged, .leftMouseDown, .rightMouseDown, .otherMouseDown]
            let mask = types.reduce(CGEventMask(0)) { $0 | (CGEventMask(1) << $1.rawValue) }
            while true {
                if let t = CGEvent.tapCreate(
                    tap: .cgSessionEventTap, place: .tailAppendEventTap, options: .listenOnly,
                    eventsOfInterest: mask, callback: callback, userInfo: nil)
                {
                    tap = t
                    CFRunLoopAddSource(CFRunLoopGetCurrent(), CFMachPortCreateRunLoopSource(nil, t, 0), .commonModes)
                    CGEvent.tapEnable(tap: t, enable: true)
                    CFRunLoopRun()
                    return
                }
                Thread.sleep(forTimeInterval: 2)
            }
        }.start()
    }
}
