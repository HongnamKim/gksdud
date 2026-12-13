import CoreGraphics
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

    @Test("켜 둔 \"이전 입력 소스 선택\" 단축키를 읽는다")
    func readsShortcut() throws {
        let f13: [String: Any] = ["enabled": true, "value": ["parameters": [65535, 105, 8388608], "type": "standard"]]
        let s = try #require(InputSource.shortcut(f13))
        #expect(s.key == 105)
        #expect(s.flags == .maskSecondaryFn)
        #expect(InputSource.shortcut(["enabled": false, "value": ["parameters": [65535, 105, 8388608]]]) == nil)
        #expect(InputSource.shortcut(nil) == nil)
    }

    @Test("이 Mac은 F13으로 한/영을 바꾼다")
    func thisMacUsesF13() {
        #expect(InputSource.previousSourceShortcut()?.key == 105)
    }
}
