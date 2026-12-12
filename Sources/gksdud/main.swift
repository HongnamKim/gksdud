import AppKit
import GksdudEngine
import GksdudMac

let appVersion = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "dev"
let logDirectory = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Logs/gksdud")

final class AppDelegate: NSObject, NSApplicationDelegate {
    let log = EventLog(directory: logDirectory)
    var controller: AppController?
    var menu: MenuController?

    func applicationDidFinishLaunching(_: Notification) {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let controller = AppController(log: log, historyFile: support.appendingPathComponent("gksdud/history.jsonl"))
        controller.start(version: appVersion)
        self.controller = controller
        menu = MenuController(version: appVersion, controller: controller)
    }

    func applicationWillTerminate(_: Notification) {
        log.write("stop")
    }
}

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = AppDelegate()
app.delegate = delegate
app.run()
