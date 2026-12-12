/// macOS 영어 맞춤법 사전처럼 판단하는 테스트용 사전.
/// 숫자가 든 낱말은 맞는 것으로 치고, CamelCase는 조각마다 본다(대문자 한 글자 조각도 맞는 것으로 친다).
struct FakeDictionary {
    static let basic: Set<String> = [
        "to", "go", "so", "do", "de", "deploy", "build", "free", "code", "claude", "enter", "monitoring", "test",
        "docker", "compose", "update", "conference", "exposure", "status", "user", "service", "api", "pr",
    ]

    let words: Set<String>

    init(_ words: Set<String> = FakeDictionary.basic) { self.words = words }

    func isWord(_ w: String) -> Bool {
        if w.contains(where: \.isNumber) { return true }
        return chunks(w).allSatisfy { $0.count == 1 && $0.first!.isUppercase || words.contains($0.lowercased()) }
    }

    /// `userServiceTest` → user|Service|Test, `APIClient` → API|Client
    private func chunks(_ w: String) -> [String] {
        let c = Array(w)
        var out: [String] = []
        var cur = ""
        for i in c.indices {
            let boundary = i > 0 && c[i].isUppercase
                && (c[i - 1].isLowercase || (i + 1 < c.count && c[i + 1].isLowercase && c[i - 1].isUppercase))
            if boundary { out.append(cur); cur = "" }
            cur.append(c[i])
        }
        out.append(cur)
        return out
    }
}
