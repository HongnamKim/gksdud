import Foundation

/// 변환 단축키: 키 코드와 보조 키. 보조 키까지 정확히 같아야 단축키다.
public struct Shortcut: Equatable, Codable, Sendable {
    public var keyCode: Int
    public var control, option, shift, command: Bool

    public init(keyCode: Int, control: Bool = false, option: Bool = false, shift: Bool = false, command: Bool = false) {
        self.keyCode = keyCode
        self.control = control
        self.option = option
        self.shift = shift
        self.command = command
    }

    public static let controlReturn = Shortcut(keyCode: 36, control: true)

    static let keyNames: [Int: String] = [36: "↩"]

    /// 메뉴와 기록에 쓰는 기호. 보조 키는 macOS 순서(⌃⌥⇧⌘)로 붙인다.
    public var symbol: String {
        (control ? "⌃" : "") + (option ? "⌥" : "") + (shift ? "⇧" : "") + (command ? "⌘" : "")
            + (Self.keyNames[keyCode] ?? "#\(keyCode)")
    }

    public var data: Data { try! PropertyListEncoder().encode(self) }

    /// 저장값이 없거나 읽을 수 없으면 Control+Return.
    public static func decode(_ data: Data?) -> Shortcut {
        guard let data, let s = try? PropertyListDecoder().decode(Shortcut.self, from: data) else { return .controlReturn }
        return s
    }
}
