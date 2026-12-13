import GksdudMac
import Testing

struct InputSourceTests {
    @Test("영문으로 맞출 때 쓸 영문 자판을 찾는다")
    func findsEnglishLayout() throws {
        let id = try #require(InputSource.defaultID(korean: false))
        #expect(!InputSource.isKorean(id))
    }

    @Test("한글로 맞출 때 쓸 한글 입력기는 켜 둔 것 중에서 찾는다(이 Mac은 두벌식)")
    func findsKoreanInputMethod() throws {
        let id = try #require(InputSource.defaultID(korean: true))
        #expect(InputSource.isKorean(id))
    }
}
