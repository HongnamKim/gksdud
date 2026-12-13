import Foundation

/// 켜짐, 고친 뒤 입력 소스 맞추기, 앱별로 끈 목록.
final class Settings {
    let defaults = UserDefaults.standard

    var enabled: Bool {
        get { defaults.object(forKey: "enabled") as? Bool ?? true }
        set { defaults.set(newValue, forKey: "enabled") }
    }

    /// 고친 뒤 다음에 칠 언어로 입력 소스를 맞출지(섞어 쓰기에 맞추기). 끄면 그대로 둔다.
    var matchSource: Bool {
        get { defaults.object(forKey: "matchSource") as? Bool ?? true }
        set { defaults.set(newValue, forKey: "matchSource") }
    }

    func isDisabled(app bundleID: String) -> Bool {
        (defaults.stringArray(forKey: "disabledApps") ?? []).contains(bundleID)
    }

    func setDisabled(_ off: Bool, app bundleID: String) {
        var apps = Set(defaults.stringArray(forKey: "disabledApps") ?? [])
        if off { apps.insert(bundleID) } else { apps.remove(bundleID) }
        defaults.set(apps.sorted(), forKey: "disabledApps")
    }
}
