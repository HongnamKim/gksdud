/// 키 하나가 기록에 하는 일.
public enum KeyAction: Equatable, Sendable {
    case letter(Character)   // 영문자 키(한글 상태면 자모)
    case separator(String)   // 띄어쓰기, 숫자, 문장부호: 한글이든 영문이든 같은 글자로 찍힌다
    case backspace
    case toggle              // 한/영(F13)
    case hotkey              // 변환 단축키 자체
    case reset               // 그 밖의 키: 커서가 움직였을 수 있으니 기록을 비운다

    static let letters: [Int: Character] = [
        0: "a", 1: "s", 2: "d", 3: "f", 4: "h", 5: "g", 6: "z", 7: "x", 8: "c", 9: "v", 11: "b",
        12: "q", 13: "w", 14: "e", 15: "r", 16: "y", 17: "t", 31: "o", 32: "u", 34: "i", 35: "p",
        37: "l", 38: "j", 40: "k", 45: "n", 46: "m",
    ]

    /// (Shift 없이, Shift와 함께). \\(42)와 `(50)는 한글 상태에서 ₩가 될 수 있어 뺀다.
    static let separators: [Int: (String, String)] = [
        49: (" ", " "), 18: ("1", "!"), 19: ("2", "@"), 20: ("3", "#"), 21: ("4", "$"), 23: ("5", "%"),
        22: ("6", "^"), 26: ("7", "&"), 28: ("8", "*"), 25: ("9", "("), 29: ("0", ")"), 27: ("-", "_"),
        24: ("=", "+"), 33: ("[", "{"), 30: ("]", "}"), 41: (";", ":"), 39: ("'", "\""), 43: (",", "<"),
        47: (".", ">"), 44: ("/", "?"),
    ]

    /// `capsLock`: Caps Lock이 켜져 있음. `characters`: 이벤트에 실린 글자 수(텍스트 확장 앱은 한 이벤트에 여러 글자를 싣는다). `hotkey`: 고른 변환 단축키.
    public static func from(
        keyCode: Int, shift: Bool = false, command: Bool = false, control: Bool = false, option: Bool = false,
        capsLock: Bool = false, characters: Int = 1, hotkey: Shortcut = .controlReturn
    ) -> KeyAction {
        if Shortcut(keyCode: keyCode, control: control, option: option, shift: shift, command: command) == hotkey {
            return .hotkey
        }
        if keyCode == 105 { return .toggle }
        if command || control || option || characters > 1 { return .reset }
        if let c = letters[keyCode] { return capsLock ? .reset : .letter(shift ? Character(c.uppercased()) : c) }
        if let (plain, shifted) = separators[keyCode] { return .separator(shift ? shifted : plain) }
        if keyCode == 51 { return .backspace }
        return .reset
    }

    /// 보조 키만 눌렀을 때(flagsChanged). Caps Lock은 한/영 전환 키로 많이 쓴다.
    /// fn(🌐)은 입력 소스 전환, 이모지, 받아쓰기 중 무엇일지 몰라 기록을 비운다. 나머지 보조 키는 무시한다.
    public static func fromFlagsChanged(keyCode: Int) -> KeyAction? {
        switch keyCode {
        case 57: return .toggle
        case 63: return .reset
        default: return nil
        }
    }
}
