import AppKit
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
        var missing: [String] = []
        if !CGPreflightListenEventAccess() { missing.append("입력 모니터링") }
        if !CGPreflightPostEventAccess() { missing.append("손쉬운 사용") }
        if !missing.isEmpty {
            menu.addItem(label("권한 필요: " + missing.joined(separator: ", ")))
            menu.addItem(action("다시 시작", #selector(relaunch)))
            menu.addItem(.separator())
        }
        menu.addItem(label("gksdud  v\(version)"))
        menu.addItem(.separator())
        menu.addItem(action("켜짐", #selector(toggleEnabled), on: controller.settings.enabled))
        let fix = label("잘못 친 단어 고치기")
        fix.keyEquivalent = "\r"
        fix.keyEquivalentModifierMask = .control
        menu.addItem(fix)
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

    private func action(_ title: String, _ selector: Selector, on: Bool? = nil) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: selector, keyEquivalent: "")
        item.target = self
        if let on { item.state = on ? .on : .off }
        return item
    }

    @objc private func toggleEnabled() { controller.setEnabled(!controller.settings.enabled) }

    @objc private func toggleApp(_ sender: NSMenuItem) {
        guard let id = sender.representedObject as? String else { return }
        controller.setDisabled(!controller.settings.isDisabled(app: id), app: id)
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
