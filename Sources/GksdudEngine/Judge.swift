/// 한 단어를 어떻게 할지: 그대로 말이 됨 / 어느 쪽도 말이 안 됨 / 양쪽 다 말이 됨 / 뒤집기 / 잘라서 뒤집기(영어 쪽 길이)
public enum Verdict: Equatable, Sendable {
    case keep, unknown, both, flip, split(Int)
}

/// 친 키가 영어로 말이 되는지, 한글로 말이 되는지 판단한다. 영어는 `isWord`(맞춤법 사전)로 본다.
public enum Judge {
    /// 혼자 떨어진 자모 없이 온전한 글자로만 조합됐는지.
    public static func clean(_ s: String) -> Bool {
        !s.isEmpty && !s.unicodeScalars.contains { (0x3131...0x318E).contains($0.value) }
    }

    /// 영어 쪽이 대문자 한 글자로 끝나는 자리(StatusD). Mac 사전은 CamelCase를 대문자 조각마다 따로 봐서 D도 단어로 친다.
    static func camelTail(_ p: [Character]) -> Bool {
        p.count >= 2 && p[p.count - 1].isUppercase && p[p.count - 2].isLowercase
    }

    /// 코드 이름처럼 생겼는지(CamelCase, 숫자, _).
    static func identifierish(_ p: [Character]) -> Bool {
        zip(p, p.dropFirst()).contains { $0.isLowercase && $1.isUppercase } || p.contains { $0.isNumber || $0 == "_" }
    }

    /// 섞인 단어를 자를 자리(영어 쪽 길이). nil이면 자르지 않는다.
    public static func splitPoint(_ k: String, korean: Bool, isWord: (String) -> Bool) -> Int? {
        if korean ? isWord(k) : clean(Dubeolsik.hangul(from: k)) { return nil }  // 전부 뒤집은 결과가 말이 됨
        let c = Array(k)
        guard c.count >= 3 else { return nil }
        let ns = Array(stride(from: c.count - 1, through: 2, by: -1))  // 영어 쪽이 긴 것부터
        func korOK(_ n: Int) -> Bool { clean(Dubeolsik.hangul(from: String(c[n...]))) }
        // 1) 사전에 있는 영어 쪽이 가장 긴 자리
        if let n = ns.first(where: { !camelTail(Array(c[..<$0])) && isWord(String(c[..<$0])) && korOK($0) }) {
            return n
        }
        // 2) 사전에 없는 코드 이름: 한글 쪽이 가장 길게 온전한 자리
        guard identifierish(c) else { return nil }
        return ns.reversed().first { n in
            let p = Array(c[..<n])
            return identifierish(p) && !camelTail(p) && !clean(Dubeolsik.hangul(from: String(p))) && korOK(n)
        }
    }

    public static func verdict(_ k: String, korean: Bool, isWord: (String) -> Bool) -> Verdict {
        let engOK = isWord(k), korOK = clean(Dubeolsik.hangul(from: k))
        if engOK && korOK { return .both }
        if korean ? korOK : engOK { return .keep }  // 지금 그대로 말이 됨
        if korean ? engOK : korOK { return .flip }  // 뒤집어야 말이 됨
        if let n = splitPoint(k, korean: korean, isWord: isWord) { return .split(n) }  // 섞인 단어
        return .unknown
    }
}
