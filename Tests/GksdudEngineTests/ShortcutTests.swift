import Foundation
import GksdudEngine
import Testing

struct ShortcutTests {
    @Test("기본 단축키는 Control+Return")
    func defaultIsControlReturn() {
        #expect(Shortcut.controlReturn == Shortcut(keyCode: 36, control: true))
    }

    @Test("보조 키를 ⌃⌥⇧⌘ 순서로 보여 준다")
    func symbol() {
        #expect(Shortcut.controlReturn.symbol == "⌃↩")
        #expect(Shortcut(keyCode: 36, option: true).symbol == "⌥↩")
        #expect(Shortcut(keyCode: 36, command: true).symbol == "⌘↩")
        #expect(Shortcut(keyCode: 36, option: true, shift: true, command: true).symbol == "⌥⇧⌘↩")
    }

    @Test("저장한 값을 그대로 읽는다")
    func roundTrip() {
        let s = Shortcut(keyCode: 36, option: true)
        #expect(Shortcut.decode(s.data) == s)
    }

    @Test("저장값이 없거나 깨졌으면 Control+Return")
    func fallback() {
        #expect(Shortcut.decode(nil) == .controlReturn)
        #expect(Shortcut.decode(Data("x".utf8)) == .controlReturn)
    }
}
