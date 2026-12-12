import GksdudMac
import Testing

@MainActor
struct SpellDictionaryTests {
    @Test("macOS 영어 사전으로 단어인지 본다")
    func usesEnglishDictionary() {
        #expect(SpellDictionary.isWord("deploy"))
        #expect(!SpellDictionary.isWord("goTsmsep"))
    }
}
