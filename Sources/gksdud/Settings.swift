import Foundation

/// 켜짐과 앱별로 끈 목록.
final class Settings {
    let defaults = UserDefaults.standard

    var enabled: Bool {
        get { defaults.object(forKey: "enabled") as? Bool ?? true }
        set { defaults.set(newValue, forKey: "enabled") }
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
