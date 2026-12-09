/// 두벌식 자판에서 영문 키 입력과 한글을 서로 바꾼다.
public enum Dubeolsik {
    /// 영문 키 입력을 두벌식으로 조합한 한글로 바꾼다. `"aordmf"` → `"맥을"`
    public static func hangul(from keys: String) -> String {
        var out = ""
        var cho: Character?
        var jung: Character?
        var jong: Character?

        func flush() {
            if let c = cho, let v = jung {
                out.append(syllable(c, v, jong))
            } else if let jamo = cho ?? jung {
                out.append(jamo)
            }
            cho = nil
            jung = nil
            jong = nil
        }

        for key in keys {
            guard let jamo = jamoByKey[key] ?? key.lowercased().first.flatMap({ jamoByKey[$0] }) else {
                flush()
                out.append(key)
                continue
            }

            if jungseong.contains(jamo) {
                if let last = jong {
                    // 받침(겹받침이면 뒤 자음)을 떼어 새 글자의 초성으로 넘긴다.
                    let parts = finalParts[last]
                    jong = parts?.first
                    flush()
                    cho = parts?.last ?? last
                    jung = jamo
                } else if let v = jung {
                    if let combined = vowelCompound[String([v, jamo])] {
                        jung = combined
                    } else {
                        flush()
                        jung = jamo
                    }
                } else {
                    jung = jamo
                }
            } else if cho != nil, jung != nil {
                if let f = jong {
                    if let combined = finalCompound[String([f, jamo])] {
                        jong = combined
                    } else {
                        flush()
                        cho = jamo
                    }
                } else if jongseong.contains(jamo) {
                    jong = jamo
                } else {
                    flush()
                    cho = jamo
                }
            } else {
                flush()
                cho = jamo
            }
        }
        flush()
        return out
    }

    /// 한글을 두벌식에서 그 글자를 치는 영문 키로 바꾼다. `"ㅇ데ㅣㅐㅛ"` → `"deploy"`
    public static func qwerty(from text: String) -> String {
        var out = ""
        for ch in text {
            let scalars = ch.unicodeScalars
            if scalars.count == 1, let code = scalars.first?.value, (0xAC00...0xD7A3).contains(code) {
                let index = Int(code - 0xAC00)
                out += keys(for: choseong[index / 588])! + keys(for: jungseong[index % 588 / 28])!
                if index % 28 > 0 {
                    out += keys(for: jongseong[index % 28 - 1])!
                }
            } else {
                out += keys(for: ch) ?? String(ch)
            }
        }
        return out
    }

    // MARK: - 자판과 자모 표

    private static let jamoByKey: [Character: Character] = [
        "q": "ㅂ", "w": "ㅈ", "e": "ㄷ", "r": "ㄱ", "t": "ㅅ", "y": "ㅛ", "u": "ㅕ", "i": "ㅑ", "o": "ㅐ", "p": "ㅔ",
        "a": "ㅁ", "s": "ㄴ", "d": "ㅇ", "f": "ㄹ", "g": "ㅎ", "h": "ㅗ", "j": "ㅓ", "k": "ㅏ", "l": "ㅣ",
        "z": "ㅋ", "x": "ㅌ", "c": "ㅊ", "v": "ㅍ", "b": "ㅠ", "n": "ㅜ", "m": "ㅡ",
        "Q": "ㅃ", "W": "ㅉ", "E": "ㄸ", "R": "ㄲ", "T": "ㅆ", "O": "ㅒ", "P": "ㅖ",
    ]

    /// 유니코드 한글 음절 순서대로 나열한 초성 19자, 중성 21자, 종성 27자(받침 없음 제외).
    private static let choseong = Array("ㄱㄲㄴㄷㄸㄹㅁㅂㅃㅅㅆㅇㅈㅉㅊㅋㅌㅍㅎ")
    private static let jungseong = Array("ㅏㅐㅑㅒㅓㅔㅕㅖㅗㅘㅙㅚㅛㅜㅝㅞㅟㅠㅡㅢㅣ")
    private static let jongseong = Array("ㄱㄲㄳㄴㄵㄶㄷㄹㄺㄻㄼㄽㄾㄿㅀㅁㅂㅄㅅㅆㅇㅈㅊㅋㅌㅍㅎ")

    private static let vowelParts: [Character: String] = [
        "ㅘ": "ㅗㅏ", "ㅙ": "ㅗㅐ", "ㅚ": "ㅗㅣ", "ㅝ": "ㅜㅓ", "ㅞ": "ㅜㅔ", "ㅟ": "ㅜㅣ", "ㅢ": "ㅡㅣ",
    ]
    private static let finalParts: [Character: String] = [
        "ㄳ": "ㄱㅅ", "ㄵ": "ㄴㅈ", "ㄶ": "ㄴㅎ", "ㄺ": "ㄹㄱ", "ㄻ": "ㄹㅁ", "ㄼ": "ㄹㅂ",
        "ㄽ": "ㄹㅅ", "ㄾ": "ㄹㅌ", "ㄿ": "ㄹㅍ", "ㅀ": "ㄹㅎ", "ㅄ": "ㅂㅅ",
    ]
    private static let vowelCompound = Dictionary(uniqueKeysWithValues: vowelParts.map { ($1, $0) })
    private static let finalCompound = Dictionary(uniqueKeysWithValues: finalParts.map { ($1, $0) })

    private static let keyByJamo = Dictionary(uniqueKeysWithValues: jamoByKey.map { ($1, $0) })

    /// 자모 하나를 치는 키. 겹자모는 두 키로 나누고, 자모가 아니면 nil.
    private static func keys(for jamo: Character) -> String? {
        if let key = keyByJamo[jamo] {
            return String(key)
        }
        if let parts = vowelParts[jamo] ?? finalParts[jamo] {
            return parts.map { String(keyByJamo[$0]!) }.joined()
        }
        return nil
    }

    private static func syllable(_ cho: Character, _ jung: Character, _ jong: Character?) -> Character {
        let c = choseong.firstIndex(of: cho)!
        let v = jungseong.firstIndex(of: jung)!
        let f = jong.map { jongseong.firstIndex(of: $0)! + 1 } ?? 0
        return Character(Unicode.Scalar(0xAC00 + (c * 21 + v) * 28 + f)!)
    }
}
