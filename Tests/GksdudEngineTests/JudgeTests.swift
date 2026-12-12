import GksdudEngine
import Testing

private let dict = FakeDictionary()
private func verdict(_ k: String, korean: Bool) -> Verdict { Judge.verdict(k, korean: korean, isWord: dict.isWord) }

struct JudgeTests {
    @Test("혼자 떨어진 자모가 없어야 깔끔하다")
    func clean() {
        #expect(Judge.clean("했는데"))
        #expect(!Judge.clean("ㅇ데"))
        #expect(!Judge.clean(""))
    }

    @Test("양쪽 다 말이 되면 both")
    func both() {
        #expect(verdict("to", korean: false) == .both)
    }

    @Test("지금 그대로 말이 되면 keep")
    func keep() {
        #expect(verdict("deploy", korean: false) == .keep)
        #expect(verdict("ghkrdls", korean: true) == .keep)
    }

    @Test("뒤집어야 말이 되면 flip")
    func flip() {
        #expect(verdict("fhrmdls", korean: false) == .flip)
        #expect(verdict("deploy", korean: true) == .flip)
    }

    @Test("섞인 단어는 사전에 있는 가장 긴 영어 쪽에서 자른다")
    func splitAtLongestEnglish() {
        #expect(verdict("deploygoTsmsep", korean: false) == .split(6))
        #expect(verdict("deploygoTsmsep", korean: true) == .split(6))
    }

    @Test("전부 뒤집은 결과가 말이 되면 자르지 않는다")
    func wholeFlipBeatsSplit() {
        #expect(verdict("goTsmsep", korean: false) == .flip)
        #expect(verdict("sork", korean: false) == .flip)
    }

    @Test("사전에 없는 코드 이름은 한글 쪽이 가장 길게 깔끔한 자리에서 자른다")
    func codeNameSplit() {
        #expect(verdict("UserDtofmf", korean: false) == .split(7))
        #expect(verdict("UpdateConferenceExposureStatusDtofmf", korean: false) == .split(33))
    }

    @Test("대문자 한 글자로 끝나는 자리는 자르지 않는다")
    func noSplitAfterLoneCapital() {
        #expect(Judge.splitPoint("UpdateConferenceExposureStatusDtofmf", korean: false, isWord: dict.isWord) != 31)
    }

    @Test("어느 쪽도 아니면 unknown")
    func unknown() {
        #expect(verdict("kubectlfh", korean: false) == .unknown)
    }
}
