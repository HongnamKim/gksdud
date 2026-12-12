import Carbon

/// Ctrl+Return 단축키. 시스템 단축키로 받으므로 입력을 붙잡지 않는다.
public final class Hotkey {
    let handler: () -> Void
    var ref: EventHotKeyRef?

    public init(handler: @escaping () -> Void) {
        self.handler = handler
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, _, userData in
            Unmanaged<Hotkey>.fromOpaque(userData!).takeUnretainedValue().handler()
            return noErr
        }, 1, &spec, Unmanaged.passUnretained(self).toOpaque(), nil)
    }

    /// 이미 등록돼 있으면 아무 일도 하지 않는다.
    @discardableResult
    public func register() -> OSStatus {
        guard ref == nil else { return noErr }
        let id = EventHotKeyID(signature: OSType(Sender.marker), id: 1)
        return RegisterEventHotKey(UInt32(kVK_Return), UInt32(controlKey), id, GetApplicationEventTarget(), 0, &ref)
    }

    public func unregister() {
        guard let ref else { return }
        UnregisterEventHotKey(ref)
        self.ref = nil
    }
}
