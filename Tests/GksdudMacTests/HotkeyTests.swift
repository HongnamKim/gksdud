import Carbon
import GksdudEngine
import GksdudMac
import Testing

struct HotkeyTests {
    @Test("보조 키를 Carbon 값으로 바꾼다")
    func carbonModifiers() {
        #expect(Hotkey.carbonModifiers(.controlReturn) == UInt32(controlKey))
        #expect(Hotkey.carbonModifiers(Shortcut(keyCode: 36, option: true)) == UInt32(optionKey))
        #expect(Hotkey.carbonModifiers(Shortcut(keyCode: 36, command: true)) == UInt32(cmdKey))
        #expect(Hotkey.carbonModifiers(Shortcut(keyCode: 36, option: true, shift: true)) == UInt32(optionKey | shiftKey))
    }
}
