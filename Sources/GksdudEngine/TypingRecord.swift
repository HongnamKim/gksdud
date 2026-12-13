/// 띄어쓰기나 변환 경계로 나뉜 키 묶음. 화면에는 조각마다 영문 또는 한글로 보인다.
public struct Piece: Equatable, Sendable {
    public var sep: String          // 앞 조각과의 사이: 띄어쓰기·숫자·문장부호 한 글자, 또는 ""(붙어 있음)
    public var keys: String
    public var flipped = false      // 뒤집혀 보이는 중인지
    public var composing = true     // 한글 상태에서 아직 조합 중인지(지우기가 자모 단위로 먹는지)
    public var korean = false       // 이 조각을 친 입력 소스. 키마다 기록하므로 중간에 한/영을 바꿔도 따라간다.
}

public enum FixAction: String, Sendable {
    case fix, undo
}

/// 단어 하나를 어떻게 판단했는지(기록용).
public struct WordDecision: Equatable, Sendable {
    public let keys: String
    public let korean: Bool
    public let decision: String  // keep, unknown, flip, both→flip, both→keep, split@N, last→flip

    public init(keys: String, korean: Bool, decision: String) {
        self.keys = keys
        self.korean = korean
        self.decision = decision
    }

    /// 고치기 전 화면 글자.
    public var before: String { korean ? Dubeolsik.hangul(from: keys) : keys }

    /// 고친 뒤 화면 글자. 바꾸지 않은 단어는 nil.
    public var after: String? {
        if decision.hasSuffix("flip") { return korean ? keys : Dubeolsik.hangul(from: keys) }
        if decision.hasPrefix("split@"), let n = Int(decision.dropFirst("split@".count)) {
            let c = Array(keys)
            return String(c[..<n]) + Dubeolsik.hangul(from: String(c[n...]))
        }
        return nil
    }
}

public struct Fix: Equatable, Sendable {
    public let old: String
    public let new: String
    public let action: FixAction
    public let words: [WordDecision]

    /// 고친 뒤 입력 소스 맞추기(섞어 쓰기에 맞추기): 한글로(true), 영문으로(false), 그대로(nil).
    /// 커서 앞 글자가 한글이면 한글, 한글 없이 두 단어 이상이면 영문. 한국어 문장 속 영어 단어(claude, 이거 hello world)는
    /// 다음에 칠 게 다시 한글이라 그대로 둔다. 되돌림은 앱이 원래 입력 소스로 돌린다.
    public var matchKorean: Bool? {
        guard action == .fix, let last = new.last(where: \.isLetter) else { return nil }
        if isHangul(last) { return true }
        if new.contains(where: isHangul) { return nil }
        let words = new.split(whereSeparator: \.isWhitespace).filter { $0.contains(where: \.isLetter) }
        return words.count >= 2 ? false : nil
    }
}

/// 한글 음절이나 자모(ㄱ, ㅏ).
func isHangul(_ ch: Character) -> Bool {
    let v = ch.unicodeScalars.first!.value
    return (0xAC00...0xD7A3).contains(v) || (0x3131...0x318E).contains(v)
}

/// 화면에 쳐진 글자를 키 기록으로 따라간다.
public struct TypingRecord: Sendable {
    var pieces: [Piece] = []
    var undo: [Piece]?  // 방금 고치기 전 상태. 아무 키도 안 치고 다시 누르면 되돌린다.

    public init() {}

    /// 선택한 글자로 기록을 만든다. 한글은 두벌식 키로 되돌리고, 띄어쓰기·숫자·문장부호는 사이 글자가 된다.
    public init(text: String) {
        for ch in text {
            let korean = isHangul(ch)
            if korean || (ch.isASCII && ch.isLetter) {
                let keys = korean ? Dubeolsik.qwerty(from: String(ch)) : String(ch)
                if let last = pieces.last, last.korean == korean || last.keys.isEmpty {
                    pieces[pieces.count - 1].korean = korean
                    pieces[pieces.count - 1].keys += keys
                } else {
                    pieces.append(Piece(sep: "", keys: keys, composing: false, korean: korean))
                }
            } else {
                if !pieces.isEmpty { pieces[pieces.count - 1].composing = false }
                pieces.append(Piece(sep: String(ch), keys: "", composing: false))
            }
        }
    }

    func shown(_ p: Piece) -> String {
        (p.korean != p.flipped) ? Dubeolsik.hangul(from: p.keys) : p.keys
    }

    public var text: String { pieces.map { $0.sep + shown($0) }.joined() }

    /// 기록용: [한/영, *는 뒤집힘 : 키]
    public var debug: String {
        pieces.map { "\($0.sep)[\($0.korean ? "한" : "영")\($0.flipped ? "*" : ""):\($0.keys)]" }.joined()
    }

    public mutating func reset() {
        pieces = []
        undo = nil
    }

    public mutating func apply(_ action: KeyAction, korean: Bool) {
        // 탭이 못 보는 키로 입력 소스가 바뀌었어도 입력기는 조합 중인 글자를 끝낸다.
        if let last = pieces.last, !last.keys.isEmpty, last.korean != korean { endComposing() }
        switch action {
        case .letter(let c): letter(c, korean: korean)
        case .separator(let s): separator(s)
        case .backspace: backspace()
        case .toggle: endComposing()
        case .hotkey: break
        case .reset: reset()
        }
    }

    /// 한/영 전환은 조합 중인 글자를 끝낸다.
    mutating func endComposing() {
        if !pieces.isEmpty { pieces[pieces.count - 1].composing = false }
    }

    mutating func letter(_ c: Character, korean k: Bool) {
        undo = nil
        if let last = pieces.last, last.keys.isEmpty {
            pieces[pieces.count - 1].korean = k  // 띄어쓰기 뒤 첫 글자: 이 조각의 입력 소스를 정한다
        } else if let last = pieces.last, !last.flipped, last.korean == k, !(k && !last.composing) {
            // 같은 조각에 이어 친다
        } else {
            pieces.append(Piece(sep: "", keys: "", korean: k))  // 뒤집힌 조각 뒤, 한/영을 바꾼 뒤, 조합이 끝난 한글 뒤
        }
        pieces[pieces.count - 1].keys.append(c)
    }

    mutating func separator(_ s: String) {
        undo = nil
        guard !pieces.isEmpty else { return }
        pieces[pieces.count - 1].composing = false
        pieces.append(Piece(sep: s, keys: ""))
    }

    mutating func backspace() {
        undo = nil
        while let last = pieces.last {
            if last.keys.isEmpty {
                pieces.removeLast()
                if !last.sep.isEmpty { return }  // 띄어쓰기나 문장부호 하나를 지웠다
                continue
            }
            var p = last
            if p.korean != p.flipped {  // 한글로 보이는 조각
                let s = Dubeolsik.hangul(from: p.keys)
                if !p.flipped && p.composing {
                    // 조합 중인 마지막 글자에서 자모 하나를 지운다. 앞 글자들은 그대로 남는다(해서 → 해ㅅ).
                    let head = String(s.dropLast())
                    let keys = Array(p.keys)
                    let headCount = Dubeolsik.qwerty(from: head).count
                    let tail = String(keys[headCount..<(keys.count - 1)])
                    let rest = String(keys.dropLast())
                    if Dubeolsik.hangul(from: rest) == head + Dubeolsik.hangul(from: tail) {
                        p.keys = rest
                        p.composing = !tail.isEmpty
                    } else {
                        // 남은 키를 한 조각으로 두면 받침이 다시 붙어 화면과 달라진다: 두 조각으로 나눈다.
                        p.keys = String(keys[..<headCount])
                        p.composing = false
                        pieces[pieces.count - 1] = p
                        pieces.append(Piece(sep: "", keys: tail, composing: true, korean: p.korean))
                        return
                    }
                } else {
                    p.keys = Dubeolsik.qwerty(from: String(s.dropLast()))
                }
            } else {
                p.keys = String(p.keys.dropLast())
            }
            pieces[pieces.count - 1] = p
            if p.keys.isEmpty && p.sep == "" { pieces.removeLast() }
            return
        }
    }

    /// Ctrl+Enter: 기록 안에서 잘못 친 것 같은 단어만 고친다. 바로 다시 누르면 되돌린다. 고칠 게 없으면 nil.
    public mutating func press(isWord: (String) -> Bool) -> Fix? {
        let old = text
        if let u = undo {
            pieces = u.map { var p = $0; p.composing = false; return p }
            undo = nil
            return Fix(old: old, new: text, action: .undo, words: [])
        }
        // 붙어 있는(사이 글자 없는) 안 뒤집힌 같은 입력 소스 조각은 한 단어로 합친다.
        var merged: [Piece] = []
        for p in pieces {
            if let last = merged.last, p.sep.isEmpty, !p.flipped, !last.flipped, !last.keys.isEmpty,
               p.korean == last.korean {
                merged[merged.count - 1].keys += p.keys
            } else {
                merged.append(p)
            }
        }
        let words = merged.indices.filter { !merged[$0].keys.isEmpty && !merged[$0].flipped }
        guard !words.isEmpty else { return nil }
        let first = words.map { Judge.verdict(merged[$0].keys, korean: merged[$0].korean, isWord: isWord) }
        func decided(_ x: Verdict) -> Bool? {
            switch x {
            case .both: return nil
            case .keep, .unknown: return false
            case .flip, .split: return true
            }
        }
        var v = first
        var names = first.map { x -> String in
            switch x {
            case .keep: return "keep"
            case .unknown: return "unknown"
            case .flip: return "flip"
            case .split(let n): return "split@\(n)"
            case .both: return "both"
            }
        }
        for i in v.indices {  // 양쪽 다 말이 되는 단어는 가까운 이웃(오른쪽 먼저)을 따른다
            guard case .both = first[i] else { continue }
            let right = first[(i + 1)...].lazy.compactMap(decided).first
            let left = first[..<i].reversed().lazy.compactMap(decided).first
            let flip = right ?? left ?? false
            v[i] = flip ? .flip : .keep
            names[i] = flip ? "both→flip" : "both→keep"
        }
        if v.allSatisfy({ decided($0) == false }) {
            // 고를 단어가 없을 때: 마지막 단어가 지금 그대로 말이 되면 아무것도 안 한다.
            // 양쪽 다 말이 되거나(to/새) 어느 쪽도 안 되면(kubectl로) 그 단어를 뒤집는다.
            switch first[first.count - 1] {
            case .both, .unknown:
                v[v.count - 1] = .flip
                names[names.count - 1] = "last→flip"
            default:
                return nil
            }
        }
        var out: [Piece] = []
        var w = 0
        for (i, p) in merged.enumerated() {
            var q = p
            q.composing = false
            guard w < words.count, words[w] == i else { out.append(q); continue }
            switch v[w] {
            case .flip:
                q.flipped = true
                out.append(q)
            case .split(let n):
                let c = Array(p.keys)
                // 결과는 늘 "영어 + 한글": 영문 상태면 뒤쪽을, 한글 상태면 앞쪽을 뒤집는다.
                out.append(Piece(sep: p.sep, keys: String(c[..<n]), flipped: p.korean, composing: false, korean: p.korean))
                out.append(Piece(sep: "", keys: String(c[n...]), flipped: !p.korean, composing: false, korean: p.korean))
            default:
                out.append(q)
            }
            w += 1
        }
        undo = pieces
        pieces = out
        let decisions = words.indices.map {
            WordDecision(keys: merged[words[$0]].keys, korean: merged[words[$0]].korean, decision: names[$0])
        }
        return Fix(old: old, new: text, action: .fix, words: decisions)
    }

    /// 화면을 old에서 new로 바꾸려면 몇 글자 지우고 무엇을 넣어야 하는지(공통 앞부분은 둔다).
    public static func diff(_ old: String, _ new: String) -> (delete: Int, insert: String) {
        let a = Array(old), b = Array(new)
        var p = 0
        while p < a.count && p < b.count && a[p] == b[p] { p += 1 }
        return (a.count - p, String(b[p...]))
    }
}
