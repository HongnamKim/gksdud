import AppKit
import Carbon
import GksdudEngine
import GksdudMac

/// 키 기록, Ctrl+Enter, 글자 보내기, 기록 남기기를 잇는다. 모두 메인 스레드에서 돈다.
final class AppController {
    var record = TypingRecord()
    let log: EventLog
    let historyFile: URL
    let clipboard = ClipboardSwap()
    let settings = Settings()
    var hotkey: Hotkey!
    var lastPress: Date?
    var lastToggleKey: Date?  // 한/영 키(F13, Caps Lock)를 마지막으로 누른 때
    var lastSource = InputSource.currentID()

    init(log: EventLog, historyFile: URL) {
        self.log = log
        self.historyFile = historyFile
        hotkey = Hotkey { [weak self] in self?.press() }
    }

    var frontApp: String { NSWorkspace.shared.frontmostApplication?.bundleIdentifier ?? "?" }

    func start(version: String) {
        let listen = CGPreflightListenEventAccess(), post = CGPreflightPostEventAccess()
        if !listen { CGRequestListenEventAccess() }
        if !post { CGRequestPostEventAccess() }
        let status = updateHotkey()
        log.write("start", [
            "version": version, "listen": listen, "post": post, "ax": AXIsProcessTrusted(),
            "hotkey": Int(status), "enabled": settings.enabled, "source": InputSource.currentID(),
        ])
        KeyListener.start(
            onEvent: { [weak self] in self?.handle($0) },
            onRestart: { [weak self] why in
                // 그사이 놓친 키가 있을 수 있으니 기록을 비운다.
                self?.record.reset()
                self?.log.write("error", ["kind": "tap_restart", "why": why])
            })
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main
        ) { [weak self] _ in
            self?.record.reset()
            self?.updateHotkey()
        }
        InputSource.observe { [weak self] id in
            // 알림은 같은 입력 소스로 두 번씩, 앱을 바꿀 때마다도 온다: 실제로 바뀔 때만 남긴다.
            guard let self, id != lastSource else { return }
            lastSource = id
            var fields: [String: Any] = ["id": id, "app": frontApp]
            if let lastPress { fields["since_press_ms"] = Int(Date().timeIntervalSince(lastPress) * 1000) }
            // 직접 바꿨는지 저절로 바뀌었는지 가리려고, 한/영 키를 누른 지 얼마나 됐는지 남긴다.
            if let lastToggleKey { fields["since_toggle_key_ms"] = Int(Date().timeIntervalSince(lastToggleKey) * 1000) }
            log.write("source", fields)
        }
    }

    /// 켜져 있고 맨 앞 앱에서 끄지 않았을 때만 단축키를 등록한다. 끈 앱에서는 Ctrl+Enter가 그 앱으로 그대로 간다.
    @discardableResult
    func updateHotkey() -> OSStatus {
        guard settings.enabled && !settings.isDisabled(app: frontApp) else {
            hotkey.unregister()
            return noErr
        }
        let status = hotkey.register()
        if status != noErr { log.write("error", ["kind": "hotkey_register_failed", "status": Int(status)]) }
        return status
    }

    func setEnabled(_ on: Bool) {
        settings.enabled = on
        log.write("settings", ["enabled": on])
        updateHotkey()
    }

    func setDisabled(_ off: Bool, app: String) {
        settings.setDisabled(off, app: app)
        log.write("settings", ["app": app, "disabled": off])
        updateHotkey()
    }

    func handle(_ e: ObservedEvent) {
        let korean = InputSource.isKorean(InputSource.currentID())
        if e.isFlagsChanged {
            if let action = KeyAction.fromFlagsChanged(keyCode: e.keyCode) {
                if action == .toggle { lastToggleKey = Date() }
                record.apply(action, korean: korean)
            }
            return
        }
        guard e.isKey else { record.reset(); return }  // 마우스를 누르면 커서가 움직였을 수 있다
        let action = KeyAction.from(
            keyCode: e.keyCode, shift: e.shift, command: e.command, control: e.control, option: e.option,
            capsLock: e.capsLock, characters: e.characters)
        if action == .toggle { lastToggleKey = Date() }
        record.apply(action, korean: korean)
    }

    func press() {
        let app = frontApp
        if IsSecureEventInputEnabled() {
            log.write("press", ["app": app, "action": "skip", "why": "secure_input"])
            return
        }
        if !CGPreflightPostEventAccess() {
            log.write("press", ["app": app, "action": "skip", "why": "no_post_permission"])
            return
        }
        let started = Date()
        lastPress = started
        // 방금 친 글자가 없을 때만(클릭, Shift+화살표, Cmd+A는 기록을 비운다) 선택한 글자를 고친다.
        let selected = record.text.isEmpty ? Selection.selectedText() : nil
        if let selected { record = TypingRecord(text: selected) }
        let mode = selected == nil ? "keys" : "selection"
        let pieces = record.debug
        let source = InputSource.currentID()
        guard let fix = record.press(isWord: SpellDictionary.isWord) else {
            // 선택은 그대로 남아 있어서, 이어 치면 선택이 바뀐다: 기록과 화면이 어긋나지 않게 비운다.
            if selected != nil { record.reset() }
            log.write("press", ["app": app, "action": "none", "mode": mode, "pieces": pieces, "source": source])
            return
        }
        let korean = InputSource.isKorean(source)
        let delete: Int, insert: String, sent: Bool
        if let selected {
            (delete, insert) = (selected.count, fix.new)
            sent = Sender.replaceSelection(with: insert, clipboard: clipboard)
        } else {
            (delete, insert) = TypingRecord.diff(fix.old, fix.new)
            sent = Sender.send(delete: delete, insert: insert, korean: korean, clipboard: clipboard)
        }
        if (korean || selected != nil) && !insert.isEmpty {
            clipboard.scheduleRestore(after: 0.5) { [log] in
                log.write("error", ["kind": "clipboard_restore_failed", "app": app])
            }
        }
        if !sent { log.write("error", ["kind": "send_failed", "app": app]) }
        log.write("press", [
            "app": app, "action": fix.action.rawValue, "mode": mode, "old": fix.old, "new": fix.new,
            "delete": delete, "insert": insert, "pieces": pieces, "source": source,
            "words": fix.words.map { ["keys": $0.keys, "korean": $0.korean, "decision": $0.decision] },
            "ms": Int(Date().timeIntervalSince(started) * 1000),
        ])
        writeHistory(fix, app: app)
    }

    /// 변환 이력은 지우지 않고 쌓는다(v0.2 사전의 재료).
    func writeHistory(_ fix: Fix, app: String) {
        var row: [String: Any] = ["t": ISO8601DateFormatter().string(from: Date()), "app": app, "action": fix.action.rawValue]
        if fix.action == .fix {
            row["words"] = fix.words.compactMap { w in w.after.map { ["from": w.before, "to": $0] } }
        }
        do {
            try JSONLines.append(row, to: historyFile)
        } catch {
            log.write("error", ["kind": "history_write_failed"])
        }
    }
}
