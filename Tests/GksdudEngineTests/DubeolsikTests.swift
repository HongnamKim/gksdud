import GksdudEngine
import Testing

@Suite("영문 키 → 한글")
struct HangulFromKeysTests {
    @Test("초성·중성·종성을 한 글자로 조합한다")
    func composesSyllables() {
        #expect(Dubeolsik.hangul(from: "aordmf") == "맥을")
        #expect(Dubeolsik.hangul(from: "dkssud") == "안녕")
    }

    @Test("받침 뒤에 모음이 오면 받침이 다음 글자의 초성으로 넘어간다")
    func finalMovesToNextSyllable() {
        #expect(Dubeolsik.hangul(from: "rkdl") == "가이")
        #expect(Dubeolsik.hangul(from: "gktpdy") == "하세요")
    }

    @Test("겹받침을 만든다")
    func composesCompoundFinal() {
        #expect(Dubeolsik.hangul(from: "ekfr") == "닭")
        #expect(Dubeolsik.hangul(from: "dlfrdj") == "읽어")
    }

    @Test("겹받침 뒤에 모음이 오면 뒤 자음만 다음 글자로 넘어간다")
    func compoundFinalSplitsBeforeVowel() {
        #expect(Dubeolsik.hangul(from: "ekfrk") == "달가")
    }

    @Test("겹모음을 만든다")
    func composesCompoundVowel() {
        #expect(Dubeolsik.hangul(from: "dho") == "왜")
        #expect(Dubeolsik.hangul(from: "ghkd") == "황")
        #expect(Dubeolsik.hangul(from: "dml") == "의")
    }

    @Test("Shift를 누른 Q W E R T O P는 쌍자음과 ㅒ ㅖ가 된다")
    func shiftedKeysMakeDoubleJamo() {
        #expect(Dubeolsik.hangul(from: "tkTsmsep") == "샀는데")
        #expect(Dubeolsik.hangul(from: "dP") == "예")
    }

    @Test("받침이 될 수 없는 ㄸ ㅃ ㅉ은 새 글자를 시작한다")
    func doubleConsonantsWithoutFinalFormStartNewSyllable() {
        #expect(Dubeolsik.hangul(from: "dkQk") == "아빠")
        #expect(Dubeolsik.hangul(from: "rkEk") == "가따")
    }

    @Test("나머지 대문자는 소문자와 같은 자모가 된다")
    func otherUppercaseKeysMatchLowercase() {
        #expect(Dubeolsik.hangul(from: "GKS") == "한")
    }

    @Test("글자를 이루지 못한 자모는 낱자로 남는다")
    func leftoverJamoStayStandalone() {
        #expect(Dubeolsik.hangul(from: "deploy") == "ㅇ데ㅣㅐㅛ")
        #expect(Dubeolsik.hangul(from: "zzz") == "ㅋㅋㅋ")
        #expect(Dubeolsik.hangul(from: "rt") == "ㄱㅅ")
    }

    @Test("자판에 없는 글자는 그대로 두고 조합을 끊는다")
    func nonLetterKeysPassThroughAndBreakComposition() {
        #expect(Dubeolsik.hangul(from: "dkssud gktpdy!") == "안녕 하세요!")
        #expect(Dubeolsik.hangul(from: "rkd1l") == "강1ㅣ")
    }
}

@Suite("한글 → 영문 키")
struct QwertyFromHangulTests {
    @Test("한글 상태에서 친 영어를 원래 키로 되돌린다")
    func restoresEnglishTypedInHangulMode() {
        #expect(Dubeolsik.qwerty(from: "ㅇ데ㅣㅐㅛ") == "deploy")
    }

    @Test("완성된 글자를 초성·중성·종성 키로 나눈다")
    func splitsSyllablesIntoKeys() {
        #expect(Dubeolsik.qwerty(from: "맥을") == "aordmf")
        #expect(Dubeolsik.qwerty(from: "안녕") == "dkssud")
    }

    @Test("겹모음과 겹받침은 두 키로 나눈다")
    func splitsCompoundJamoIntoTwoKeys() {
        #expect(Dubeolsik.qwerty(from: "닭") == "ekfr")
        #expect(Dubeolsik.qwerty(from: "왜") == "dho")
        #expect(Dubeolsik.qwerty(from: "ㄳ") == "rt")
        #expect(Dubeolsik.qwerty(from: "ㅘ") == "hk")
    }

    @Test("쌍자음과 ㅒ ㅖ는 대문자 키가 된다")
    func doubleJamoBecomeUppercaseKeys() {
        #expect(Dubeolsik.qwerty(from: "샀는데") == "tkTsmsep")
        #expect(Dubeolsik.qwerty(from: "ㄲ") == "R")
        #expect(Dubeolsik.qwerty(from: "예") == "dP")
    }

    @Test("한글이 아닌 글자는 그대로 둔다")
    func nonHangulPassesThrough() {
        #expect(Dubeolsik.qwerty(from: "deploy했는데") == "deploygoTsmsep")
        #expect(Dubeolsik.qwerty(from: "1, 2!") == "1, 2!")
    }

    @Test(
        "키로 되돌린 뒤 다시 조합하면 원래 글자가 된다",
        arguments: ["안녕하세요", "닭갈비", "괜찮아", "읽었다", "샀는데", "ㅋㅋㅋ", "ㅇ데ㅣㅐㅛ"]
    )
    func roundTrip(word: String) {
        #expect(Dubeolsik.hangul(from: Dubeolsik.qwerty(from: word)) == word)
    }
}
