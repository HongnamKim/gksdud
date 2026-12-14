import Carbon
import GksdudEngine

/// 변환 단축키. 시스템 단축키로 받으므로 입력을 붙잡지 않는다.
public final class Hotkey {
    let handler: () -> Void
    var ref: EventHotKeyRef?
    var registered: Shortcut?

    public init(handler: @escaping () -> Void) {
        self.handler = handler
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, _, userData in
            Unmanaged<Hotkey>.fromOpaque(userData!).takeUnretainedValue().handler()
            return noErr
        }, 1, &spec, Unmanaged.passUnretained(self).toOpaque(), nil)
    }

    public static func carbonModifiers(_ s: Shortcut) -> UInt32 {
        UInt32((s.control ? controlKey : 0) | (s.option ? optionKey : 0) | (s.shift ? shiftKey : 0) | (s.command ? cmdKey : 0))
    }

    /// 같은 단축키가 이미 등록돼 있으면 아무 일도 하지 않는다. 다른 단축키면 풀고 새로 등록한다.
    @discardableResult
    public func register(_ shortcut: Shortcut) -> OSStatus {
        if registered == shortcut { return noErr }
        unregister()
        let id = EventHotKeyID(signature: OSType(Sender.marker), id: 1)
        let status = RegisterEventHotKey(
            UInt32(shortcut.keyCode), Self.carbonModifiers(shortcut), id, GetApplicationEventTarget(), 0, &ref)
        if ref != nil { registered = shortcut }
        return status
    }

    public func unregister() {
        guard let ref else { return }
        UnregisterEventHotKey(ref)
        self.ref = nil
        registered = nil
    }
}
