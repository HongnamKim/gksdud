# 변환 단축키 고르기 (프리셋) 구현 계획

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**목표:** 메뉴에서 변환 단축키를 ⌃↩, ⌥↩, ⌘↩ 중에서 고른다. 기본값은 ⌃↩이고, 고르면 바로 적용된다.

**구조:** 엔진에 단축키 값 `Shortcut`(키 코드 + 보조 키)을 둔다. 이 값 하나를 세 곳이 따른다.
- Carbon 등록(`Hotkey`)
- 타이핑 기록에서 단축키 알아보기(`KeyAction.from`)
- 메뉴 표시

저장은 `Shortcut`을 프로퍼티 리스트로 인코딩해 `UserDefaults`에 넣는다.

**기술:** Swift Package(tools 6.0, macOS 13+), Carbon `RegisterEventHotKey`, AppKit `NSMenu`, swift-testing.

**설계:** `docs/superpowers/specs/2026-12-14-hotkey-presets-design.md`

## 전체 제약

- 기본값은 ⌃↩(키 코드 36 + Control). 저장값이 없거나 읽을 수 없으면 ⌃↩.
- 프리셋은 세 개다.
  - ⌃↩ "Control + Return"
  - ⌥↩ "Option + Return"
  - ⌘↩ "Command + Return (보내기와 겹침)"
- 단축키는 보조 키까지 정확히 같아야 한다(⇧⌥↩는 ⌥↩가 아니다).
- 기록 필드 이름은 `shortcut`이다. 시작 기록의 `hotkey`는 등록 결과 코드로 그대로 둔다.
- 버전 0.1.3, 빌드 4. Info.plist는 sed로 값만 바꾼다(키 순서 유지).
- 커밋과 푸시는 사용자가 요청할 때만 한다. 작업마다 커밋하지 않는다.
- 입력을 가로채는 앱을 설치하거나 실행하기 전에 사용자에게 묻는다.
- 바꾼 코드 때문에 안 쓰게 된 것은 지운다. 관계없는 코드는 손대지 않는다.

## 검토할 것 (테스트가 다루지 않는 입력)

1. 이 앱에서 끈 앱이 앞에 있을 때 프리셋을 바꾼다 → 새 키도 등록되지 않고, 그 앱으로 그대로 가야 한다. `setHotkey`가 `updateHotkey()`를 거치면 지켜진다. 작업 4에서 확인한다.
2. "켜짐"을 끈 상태에서 프리셋을 바꾼다 → 등록되지 않아야 한다. 1과 같은 경로다.
3. 바꾼 직후 예전 키(⌃↩)를 누른다 → 아무것도 고치지 않고, 앞의 앱이 그 키를 받는다. 작업 4에서 확인한다.
4. 0.1.2에서 올라온 경우(저장값 없음) → ⌃↩. 작업 1의 `decode(nil)` 테스트가 다룬다.
5. ⌘↩로 바꾼 뒤 Slack·Claude에서 보내기가 안 되는 것은 설계대로다. 메뉴 문구로만 알린다.

---

### Task 1: 엔진 — `Shortcut`과 `KeyAction.from`

**파일:**
- 새로 만들기: `Sources/GksdudEngine/Shortcut.swift`
- 고치기: `Sources/GksdudEngine/KeyAction.swift` (`.hotkey` 주석, `from`의 단축키 줄)
- 테스트: `Tests/GksdudEngineTests/ShortcutTests.swift`(새 파일), `Tests/GksdudEngineTests/TypingRecordTests.swift`의 `KeyActionTests`

**인터페이스:**
- 만드는 것:
  - `public struct Shortcut: Equatable, Codable, Sendable { public var keyCode: Int; public var control, option, shift, command: Bool }`
  - `public init(keyCode: Int, control: Bool = false, option: Bool = false, shift: Bool = false, command: Bool = false)`
  - `public static let controlReturn: Shortcut`
  - `public var symbol: String` — 보조 키 기호를 ⌃⌥⇧⌘ 순서로 붙이고 키 이름을 붙인다. 키 이름은 36 → "↩"이고, 그 밖의 키는 "#\(keyCode)"이다.
  - `public var data: Data` — 프로퍼티 리스트로 인코딩한 값
  - `public static func decode(_ data: Data?) -> Shortcut` — nil이거나 읽을 수 없으면 `.controlReturn`
  - `KeyAction.from(keyCode:shift:command:control:option:capsLock:characters:hotkey:)` — 마지막 매개변수는 `hotkey: Shortcut = .controlReturn`

- [ ] **1단계: 실패하는 테스트를 쓴다**

`ShortcutTests.swift`:
```swift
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
```

`KeyActionTests`에 추가:
```swift
    @Test("고른 단축키를 단축키로 알아보고, 예전 Control+Return은 기록을 비운다")
    func chosenHotkey() {
        let option = Shortcut(keyCode: 36, option: true)
        let command = Shortcut(keyCode: 36, command: true)
        #expect(KeyAction.from(keyCode: 36, option: true, hotkey: option) == .hotkey)
        #expect(KeyAction.from(keyCode: 36, control: true, hotkey: option) == .reset)
        #expect(KeyAction.from(keyCode: 36, command: true, hotkey: command) == .hotkey)
        #expect(KeyAction.from(keyCode: 36, command: true, option: true, hotkey: command) == .reset)
        #expect(KeyAction.from(keyCode: 36, shift: true, option: true, hotkey: option) == .reset)
    }
```
기존 `mapping`, `onlyPlainControlReturnIsHotkey`는 기본값(⌃↩)으로 그대로 통과해야 한다.

- [ ] **2단계: 실패를 확인한다**

실행: `swift test --filter "ShortcutTests|KeyActionTests" 2>&1 | tail -20`
기대: `Shortcut`과 `hotkey:` 인자가 없어서 컴파일 오류가 난다.

- [ ] **3단계: `Shortcut.swift`를 만들고 `KeyAction.from`을 고친다**

`from`의 첫 줄을 이렇게 바꾼다. `keyCode == hotkey.keyCode`이고 control·option·shift·command 네 값이 모두 `hotkey`와 같으면 `.hotkey`. `case hotkey` 주석의 "Ctrl+Enter"는 "변환 단축키"로 바꾼다. 인코딩은 `PropertyListEncoder`/`PropertyListDecoder`(Foundation)로 한다.

- [ ] **4단계: 통과를 확인한다**

실행: `swift test 2>&1 | tail -5`
기대: 모든 테스트 통과(86 + 새 테스트 5개 = 91).

---

### Task 2: Mac — `Hotkey`가 `Shortcut`을 등록한다

**파일:**
- 고치기: `Sources/GksdudMac/Hotkey.swift`
- 테스트: `Tests/GksdudMacTests/HotkeyTests.swift`(새 파일)

**인터페이스:**
- 가져다 쓰는 것: `Shortcut`(작업 1)
- 만드는 것:
  - `public static func carbonModifiers(_ s: Shortcut) -> UInt32` — control → `controlKey`, option → `optionKey`, shift → `shiftKey`, command → `cmdKey`
  - `public func register(_ shortcut: Shortcut) -> OSStatus`(`@discardableResult`)
    - 같은 단축키가 이미 등록돼 있으면 아무 일도 하지 않는다.
    - 다른 단축키가 등록돼 있으면 먼저 등록을 풀고 새로 등록한다.
    - 등록한 단축키는 내부 `var registered: Shortcut?`에 둔다.
  - `unregister()`는 `registered`도 비운다.

- [ ] **1단계: 실패하는 테스트를 쓴다**

```swift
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
```
`GksdudMacTests` 대상의 의존성에 `GksdudEngine`이 없으면 `Package.swift`에 더한다.

- [ ] **2단계: 실패를 확인한다**

실행: `swift test --filter HotkeyTests 2>&1 | tail -20`
기대: `carbonModifiers`가 없어서 컴파일 오류가 난다.

- [ ] **3단계: `Hotkey`를 고친다**

맨 위 주석의 "Ctrl+Return 단축키"를 "변환 단축키"로 바꾼다. `register()`(인자 없음)는 `register(_:)`로 대신한다. 다시 등록하는 동작은 단위 테스트로 보지 않는다. 진짜 전역 단축키를 잡기 때문이다. 대신 작업 4에서 앱으로 확인한다.

- [ ] **4단계: 통과를 확인한다**

실행: `swift test 2>&1 | tail -5`
기대: 모든 테스트 통과(92). 앱 대상은 아직 `register()`를 부르므로 `swift build`가 실패해도 된다. 작업 3에서 고친다.

---

### Task 3: 앱 — 설정, 메뉴, 기록

**파일:**
- 고치기: `Sources/gksdud/Settings.swift`, `Sources/gksdud/AppController.swift`, `Sources/gksdud/MenuController.swift`, `App/Info.plist`

**인터페이스:**
- 가져다 쓰는 것: `Shortcut`, `Shortcut.decode`, `.data`, `.symbol`(작업 1), `Hotkey.register(_:)`(작업 2)
- 만드는 것:
  - `Settings.hotkey: Shortcut` — 키 `"hotkey"`. get은 `Shortcut.decode(defaults.data(forKey:))`, set은 `.data`를 저장한다. 맨 위 주석에 "변환 단축키"를 더한다.
  - `AppController.setHotkey(_ s: Shortcut)` — 저장하고, `settings` 기록에 `["shortcut": s.symbol]`을 남기고, `updateHotkey()`를 부른다.

- [ ] **1단계: `Settings.hotkey`를 더한다**

- [ ] **2단계: `AppController`를 고친다**
  - `updateHotkey()`: `hotkey.register(settings.hotkey)`.
  - `handle(_:)`: `KeyAction.from(..., hotkey: settings.hotkey)`.
  - `start` 기록에 `"shortcut": settings.hotkey.symbol`을 더한다.
  - `setHotkey(_:)`를 더한다.
  - 주석의 "Ctrl+Enter"는 변환 단축키를 뜻하는 곳만 "단축키"로 바꾼다. 맨 위 주석과 `updateHotkey` 주석이 해당한다.

- [ ] **3단계: 메뉴를 고친다**
  - "잘못 친 단어 고치기"의 `keyEquivalent`는 `"\r"`을 그대로 둔다. 프리셋이 모두 Return이기 때문이다. `keyEquivalentModifierMask`는 `settings.hotkey`에서 만든다. `NSEvent.ModifierFlags`로 바꾸는 private 함수 하나를 둔다.
  - 그 바로 아래에 "단축키" 항목을 두고 하위 메뉴에 프리셋 세 개를 넣는다(전체 제약의 문구).
    - 각 항목에 `keyEquivalent "\r"`과 그 프리셋의 보조 키 마스크를 넣어 기호가 오른쪽에 보이게 한다.
    - 지금 단축키와 같으면 `.on`으로 체크한다.
    - `representedObject`에 `Shortcut`을 넣는다.
    - 누르면 `controller.setHotkey`를 부른다.

- [ ] **4단계: 버전을 올린다**

sed로 `CFBundleShortVersionString` 0.1.2 → 0.1.3, `CFBundleVersion` 3 → 4로 바꾼다.

- [ ] **5단계: 빌드하고 테스트한다**

실행: `swift build 2>&1 | tail -5 && swift test 2>&1 | tail -5`
기대: 빌드 경고·오류 없음, 테스트 92개 통과.

---

### Task 4: 설치하고 앱에서 확인

설치하고 다시 시작하기 전에 사용자에게 묻는다.

- [ ] **1단계:** `scripts/build-app.sh --install`(서명 포함, /Applications)
- [ ] **2단계:** 사용자와 함께 확인한다.
  - 메뉴에 "단축키 ▸"가 있고 ⌃↩에 체크돼 있다.
  - ⌥↩를 고르면 체크와 "잘못 친 단어 고치기" 옆 표시가 바뀐다.
  - ⌥↩로 고쳐진다. ⌃↩는 아무것도 고치지 않는다.
  - 다시 ⌃↩로 돌리면 원래대로 된다.
  - 끈 앱이 앞에 있을 때 프리셋을 바꿔도 그 앱에서는 새 키가 그 앱으로 간다.
  - 다시 시작해도 고른 키가 남아 있다.
- [ ] **3단계:** 기록에서 `settings`의 `shortcut`과 `start`의 `shortcut`을 확인한다.
