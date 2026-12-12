import AppKit

/// macOS 영어 맞춤법 사전. CamelCase는 조각마다 보고, 숫자가 든 낱말은 맞는 것으로 친다.
public enum SpellDictionary {
    public static func isWord(_ w: String) -> Bool {
        NSSpellChecker.shared.checkSpelling(
            of: w, startingAt: 0, language: "en", wrap: false, inSpellDocumentWithTag: 0, wordCount: nil
        ).location == NSNotFound
    }
}
