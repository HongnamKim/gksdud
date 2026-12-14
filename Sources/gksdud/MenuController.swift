import AppKit
import GksdudEngine
import ServiceManagement

/// 메뉴 막대 아이콘과 메뉴. 열 때마다 새로 그린다.
final class MenuController: NSObject, NSMenuDelegate {
    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    let version: String
    let controller: AppController

    init(version: String, controller: AppController) {
        self.version = version
        self.controller = controller
        super.init()
        item.button?.title = "gk"
        let menu = NSMenu()
        menu.delegate = self
        item.menu = menu
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        menu.addItem(label("gksdud  v\(version)"))
        menu.addItem(.separator())
        let listen = CGPreflightListenEventAccess()
        let access = CGPreflightPostEventAccess() && AXIsProcessTrusted()
        menu.addItem(permission("입력 모니터링", on: listen, pane: "Privacy_ListenEvent"))
        menu.addItem(permission("손쉬운 사용", on: access, pane: "Privacy_Accessibility"))
        if !listen || !access {
            // 인증서가 바뀌면 설정에는 켜진 채로 남은 예전 항목이 듣지 않는다.
            menu.addItem(label("설정에 켜져 있는데 꺼짐이면 목록에서 지우고 다시 추가"))
        }
        if !listen || !access || !controller.startedWithPermissions {
            menu.addItem(action("권한을 켠 뒤 다시 시작", #selector(relaunch)))
        }
        menu.addItem(.separator())
        menu.addItem(action("켜짐", #selector(toggleEnabled), on: controller.settings.enabled))
        let fix = label("잘못 친 단어 고치기")
        fix.keyEquivalent = "\r"
        fix.keyEquivalentModifierMask = modifiers(controller.settings.hotkey)
        menu.addItem(fix)
        menu.addItem(hotkeyMenu())
        menu.addItem(action("고친 뒤 입력 소스 맞추기", #selector(toggleMatchSource), on: controller.settings.matchSource))
        menu.addItem(.separator())
        let counts = controller.log.todayCounts()
        menu.addItem(label("오늘 변환 \(counts.fixes)번 · 되돌림 \(counts.undos)번"))
        menu.addItem(action("기록 폴더 열기", #selector(openLogs)))
        menu.addItem(.separator())
        if let front = NSWorkspace.shared.frontmostApplication, let id = front.bundleIdentifier,
           id != Bundle.main.bundleIdentifier
        {
            let name = front.localizedName ?? id
            let off = controller.settings.isDisabled(app: id)
            let toggle = action(off ? "\(name)에서 켜기" : "\(name)에서 끄기", #selector(toggleApp(_:)))
            toggle.representedObject = id
            menu.addItem(toggle)
        }
        menu.addItem(action("로그인할 때 열기", #selector(toggleLogin), on: SMAppService.mainApp.status == .enabled))
        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "gksdud 종료", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))
    }

    private func label(_ title: String) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        item.isEnabled = false
        return item
    }

    /// 켜진 권한은 보여주기만 하고, 꺼진 권한은 누르면 시스템 설정의 그 화면을 연다.
    private func permission(_ name: String, on: Bool, pane: String) -> NSMenuItem {
        guard !on else { return label("\(name): 켜짐") }
        let item = action("\(name): 꺼짐 — 설정 열기", #selector(openSettings(_:)))
        item.representedObject = pane
        return item
    }

    /// 단축키 프리셋. 모두 Return이라 표시 글자는 "\r"로 둔다.
    private func hotkeyMenu() -> NSMenuItem {
        let presets: [(String, Shortcut)] = [
            ("Control + Return", .controlReturn),
            ("Option + Return", Shortcut(keyCode: 36, option: true)),
            ("Command + Return (보내기와 겹침)", Shortcut(keyCode: 36, command: true)),
        ]
        let sub = NSMenu()
        for (title, s) in presets {
            let item = action(title, #selector(chooseHotkey(_:)), on: s == controller.settings.hotkey)
            item.keyEquivalent = "\r"
            item.keyEquivalentModifierMask = modifiers(s)
            item.representedObject = s
            sub.addItem(item)
        }
        let item = NSMenuItem(title: "단축키", action: nil, keyEquivalent: "")
        item.submenu = sub
        return item
    }

    private func modifiers(_ s: Shortcut) -> NSEvent.ModifierFlags {
        var flags: NSEvent.ModifierFlags = []
        if s.control { flags.insert(.control) }
        if s.option { flags.insert(.option) }
        if s.shift { flags.insert(.shift) }
        if s.command { flags.insert(.command) }
        return flags
    }

    private func action(_ title: String, _ selector: Selector, on: Bool? = nil) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: selector, keyEquivalent: "")
        item.target = self
        if let on { item.state = on ? .on : .off }
        return item
    }

    @objc private func toggleEnabled() { controller.setEnabled(!controller.settings.enabled) }

    @objc private func chooseHotkey(_ sender: NSMenuItem) {
        guard let s = sender.representedObject as? Shortcut else { return }
        controller.setHotkey(s)
    }

    @objc private func toggleMatchSource() { controller.setMatchSource(!controller.settings.matchSource) }

    @objc private func toggleApp(_ sender: NSMenuItem) {
        guard let id = sender.representedObject as? String else { return }
        controller.setDisabled(!controller.settings.isDisabled(app: id), app: id)
    }

    @objc private func openSettings(_ sender: NSMenuItem) {
        guard let pane = sender.representedObject as? String,
              let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?\(pane)") else { return }
        NSWorkspace.shared.open(url)
    }

    @objc private func openLogs() {
        let dir = controller.log.directory
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        NSWorkspace.shared.open(dir)
    }

    @objc private func toggleLogin() {
        let service = SMAppService.mainApp
        do {
            if service.status == .enabled { try service.unregister() } else { try service.register() }
            controller.log.write("settings", ["login_item": service.status == .enabled])
        } catch {
            controller.log.write("error", ["kind": "login_item_failed", "message": "\(error)"])
        }
    }

    /// 권한을 켠 뒤 키 듣기를 새로 시작하려면 앱을 다시 열어야 한다.
    @objc private func relaunch() {
        let open = Process()
        open.executableURL = URL(fileURLWithPath: "/usr/bin/open")
        open.arguments = ["-n", Bundle.main.bundlePath]
        try? open.run()
        NSApp.terminate(nil)
    }
}
