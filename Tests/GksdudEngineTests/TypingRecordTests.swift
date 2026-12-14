import GksdudEngine
import Testing

private let dict = FakeDictionary()

/// 키 입력을 흉내 낸다. `<` 지우기, `^` 한/영, `~` 탭이 못 보는 한/영(Caps Lock, 🌐), `!` Ctrl+Enter,
/// 영문자는 글자, 나머지는 사이 글자.
/// Ctrl+Enter마다 그때 화면 글자(고칠 게 없으면 nil)를 모아 돌려준다.
@discardableResult
private func play(_ script: String, korean start: Bool, into record: inout TypingRecord) -> [String?] {
    var korean = start
    var out: [String?] = []
    for c in script {
        switch c {
        case "<": record.apply(.backspace, korean: korean)
        case "^": korean.toggle(); record.apply(.toggle, korean: korean)
        case "~": korean.toggle()
        case "!": out.append(record.press(isWord: dict.isWord)?.new)
        default: record.apply(c.isLetter ? .letter(c) : .separator(String(c)), korean: korean)
        }
    }
    return out
}

private func text(_ script: String, korean: Bool) -> String {
    var r = TypingRecord()
    play(script, korean: korean, into: &r)
    return r.text
}

struct KeyActionTests {
    @Test("키코드를 기록 동작으로 바꾼다")
    func mapping() {
        #expect(KeyAction.from(keyCode: 0) == .letter("a"))
        #expect(KeyAction.from(keyCode: 0, shift: true) == .letter("A"))
        #expect(KeyAction.from(keyCode: 36, control: true) == .hotkey)
        #expect(KeyAction.from(keyCode: 105) == .toggle)
        #expect(KeyAction.from(keyCode: 49) == .separator(" "))
        #expect(KeyAction.from(keyCode: 18, shift: true) == .separator("!"))
        #expect(KeyAction.from(keyCode: 51) == .backspace)
        #expect(KeyAction.from(keyCode: 42) == .reset)
        #expect(KeyAction.from(keyCode: 50) == .reset)
        #expect(KeyAction.from(keyCode: 0, command: true) == .reset)
        #expect(KeyAction.from(keyCode: 36) == .reset)
        #expect(KeyAction.from(keyCode: 123) == .reset)
    }

    @Test("Ctrl 말고 다른 보조 키가 섞인 Return은 단축키가 아니다")
    func onlyPlainControlReturnIsHotkey() {
        #expect(KeyAction.from(keyCode: 36, shift: true, control: true) == .reset)
        #expect(KeyAction.from(keyCode: 36, command: true, control: true) == .reset)
        #expect(KeyAction.from(keyCode: 36, control: true, option: true) == .reset)
    }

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

    @Test("Caps Lock이 켜진 글자는 따라가지 않는다")
    func capsLockOnResets() {
        #expect(KeyAction.from(keyCode: 0, capsLock: true) == .reset)
    }

    @Test("키 하나에 글자가 여럿 실린 이벤트(텍스트 확장 앱)는 따라가지 않는다")
    func multiCharacterEventResets() {
        #expect(KeyAction.from(keyCode: 0, characters: 5) == .reset)
        #expect(KeyAction.from(keyCode: 0, characters: 1) == .letter("a"))
    }

    @Test("Caps Lock은 한/영, fn(🌐)은 reset, 다른 보조 키는 무시")
    func flagsChanged() {
        #expect(KeyAction.fromFlagsChanged(keyCode: 57) == .toggle)
        #expect(KeyAction.fromFlagsChanged(keyCode: 63) == .reset)
        #expect(KeyAction.fromFlagsChanged(keyCode: 56) == nil)
        #expect(KeyAction.fromFlagsChanged(keyCode: 59) == nil)
    }
}

struct TypingRecordTests {
    @Test("한글 상태 기록은 한글로 보인다")
    func koreanShowsHangul() {
        #expect(text("dkssud", korean: true) == "안녕")
    }

    @Test("단어 첫 글자를 지우고 다시 쳐도 이어서 조합한다")
    func retypeFirstLetter() {
        #expect(text("rk t<th", korean: true) == "가 소")
    }

    @Test("띄어쓰기로 끝난 채 고친 뒤 이어 쳐도 조합한다")
    func typeAfterFixEndingInSpace() {
        #expect(text("deploy !th", korean: true) == "deploy 소")
    }

    @Test("띄어쓰기 뒤 지우기는 띄어쓰기만 지운다")
    func backspaceAfterSpace() {
        #expect(text("to <", korean: false) == "to")
    }

    @Test("조합 중 지우기는 자모 하나씩")
    func composingBackspace() {
        #expect(text("rkt<<", korean: true) == "ㄱ")
        #expect(text("rk <", korean: true) == "가")
    }

    @Test("조합 중 지우기로 받침이 다시 붙지 않는다")
    func composingBackspaceKeepsSyllables() {
        #expect(text("gotj<", korean: true) == "해ㅅ")
        #expect(text("gotj<j", korean: true) == "해서")
    }

    @Test("한/영을 바꾸면 조각이 나뉘고 앞 조각의 조합이 끝난다")
    func toggleSplitsPieces() {
        #expect(text("deploy^goTdj", korean: true) == "ㅇ데ㅣㅐㅛgoTdj")
    }

    @Test("탭이 못 본 한/영 전환도 조합을 끝낸다")
    func unseenToggleEndsComposing() {
        // 화면: "fhrmdls 안녕" → ABC로 바꾸고 지우기 → "fhrmdls 안" → abc
        #expect(text("fhrmdls ~dkssud~<abc", korean: false) == "fhrmdls 안abc")
    }

    @Test("reset 뒤에는 비어 있다")
    func resetClears() {
        var r = TypingRecord()
        play("abc", korean: false, into: &r)
        r.reset()
        #expect(r.text == "")
    }
}

/// Ctrl+Enter 결과. 기대값은 2026-12 시험 앱 결과다.
struct PressTests {
    private func presses(_ script: String, korean: Bool) -> [String?] {
        var r = TypingRecord()
        return play(script, korean: korean, into: &r)
    }

    @Test("이웃 단어를 따라 세 단어를 고치고, 바로 다시 누르면 되돌린다")
    func threeWordsFollowNeighbor() {
        #expect(presses("to xoq dla!!", korean: false) == ["새 탭 임", "to xoq dla"])
    }

    @Test("앞 단어만 틀리면 앞 단어만 고친다")
    func frontWordOnly() {
        #expect(presses("buildgksms wnd!", korean: true) == ["build하는 중"])
    }

    @Test("중간에 지운 뒤에도 고친다")
    func typoThenBackspace() {
        #expect(presses("bb<uildgksms wnd!", korean: true) == ["build하는 중"])
    }

    @Test("문장 속 섞인 단어")
    func mixedInSentence() {
        #expect(presses("gksdudwjsghksdl freegkrp ehlqslek!", korean: false) == ["한영전환이 free하게 됩니다"])
    }

    @Test("문장부호는 그대로 지나간다")
    func punctuationPasses() {
        #expect(presses("skQmwl dksgdmsep?!", korean: false) == ["나쁘지 않은데?"])
    }

    @Test("양쪽 다 말이 되는 단어는 이웃을 따른다")
    func bothFollowsNeighbor() {
        #expect(presses("rmrj go wnj!", korean: false) == ["그거 해 줘"])
    }

    @Test("코드 이름 + 조사")
    func codeNameSplit() {
        #expect(presses("UpdateConferenceExposureStatusDtofmf rmeofh!", korean: false)
            == ["UpdateConferenceExposureStatusDto를 그대로"])
    }

    @Test("고칠 게 없으면 아무것도 하지 않는다")
    func nothingToFix() {
        #expect(presses("xptmxm gkaus dkffuwnjqhk!", korean: true) == [nil])
    }

    @Test("양쪽 다 말이 되는 한 단어는 뒤집고, 다시 누르면 되돌린다")
    func lonelyBothFlips() {
        #expect(presses("to!!", korean: false) == ["새", "to"])
    }

    @Test("한글 상태에서 친 섞인 단어")
    func mixedKorean() {
        #expect(presses("deploygoTdj!", korean: true) == ["deploy했어"])
    }

    @Test("고친 뒤 이어 치면 새 글자만 고친다")
    func typeAfterFix() {
        #expect(presses("fhrmdls!dmf!", korean: false) == ["로그인", "로그인을"])
    }

    @Test("띄어쓰기를 지운 뒤")
    func spaceDeleted() {
        #expect(presses("fhrmdls <!", korean: false) == ["로그인"])
    }

    @Test("숫자와 점은 그대로 지나간다")
    func digitsPass() {
        #expect(presses("v0.1 xptmxm!", korean: false) == ["v0.1 테스트"])
    }

    @Test("단어 중간에 한/영을 바꾸면 전과 후를 따로 판단한다")
    func toggleMidWord() {
        #expect(presses("deploy^goTdj!", korean: true) == ["deploy했어"])
    }

    @Test("한/영을 두 번 바꿔도 따라간다")
    func toggleTwice() {
        #expect(presses("deploy^goTdj^ rmfjgrp!", korean: true) == ["deploy했어 그렇게"])
    }

    @Test("고친 뒤 한/영을 바꾸고 이어 친다")
    func toggleAfterFix() {
        #expect(presses("enter!^ fmf ekfms doqdptj Tjqhs wjrdl djqtdj!", korean: true)
            == ["enter", "enter 를 다른 앱에서 써본 적이 없어"])
    }

    @Test("코드 이름이 든 문장")
    func sentenceWithCode() {
        #expect(presses("UserServiceTestdptj ghkrdlsgo wnj!", korean: false) == ["UserServiceTest에서 확인해 줘"])
    }

    @Test("한글 상태에서 끝에 띄어쓰기가 있어도 고친다")
    func trailingSpaceKorean() {
        #expect(presses("deploy !", korean: true) == ["deploy "])
    }

    @Test("어느 쪽도 아닌 이름은 통째로 뒤집는다(받아들인 한계)")
    func unknownNameFlipsWhole() {
        #expect(presses("kubectlfh!", korean: false) == ["ㅏㅕㅠㄷㅊ시로"])
    }

    @Test("reset 뒤 Ctrl+Enter는 아무것도 하지 않는다")
    func resetThenPressDoesNothing() {
        var r = TypingRecord()
        play("abc", korean: false, into: &r)
        r.apply(.reset, korean: false)
        #expect(r.press(isWord: dict.isWord) == nil)
    }

    @Test("단어마다 판단을 남긴다")
    func decisionsAreLogged() {
        var r = TypingRecord()
        play("deploygoTdj", korean: true, into: &r)
        let fix = r.press(isWord: dict.isWord)
        #expect(fix?.action == .fix)
        #expect(fix?.words == [WordDecision(keys: "deploygoTdj", korean: true, decision: "split@6")])
    }

    @Test("고친 단어의 전과 후(변환 이력용)")
    func wordBeforeAfter() {
        let split = WordDecision(keys: "deploygoTdj", korean: true, decision: "split@6")
        #expect(split.before == "ㅇ데ㅣㅐㅛ했어")
        #expect(split.after == "deploy했어")
        let flip = WordDecision(keys: "fhrmdls", korean: false, decision: "both→flip")
        #expect(flip.before == "fhrmdls")
        #expect(flip.after == "로그인")
        #expect(WordDecision(keys: "deploy", korean: false, decision: "keep").after == nil)
    }

    @Test("되돌림은 action이 undo")
    func undoAction() {
        var r = TypingRecord()
        play("fhrmdls!", korean: false, into: &r)
        #expect(r.press(isWord: dict.isWord)?.action == .undo)
    }

    @Test("공통 앞부분을 뺀 나머지만 지우고 넣는다")
    func diffKeepsCommonPrefix() {
        let d = TypingRecord.diff("deploy했어 ㅇ데", "deploy했어 deploy")
        #expect(d.delete == 2)
        #expect(d.insert == "deploy")
    }
}

/// 선택한 글자로 기록을 만든다(선택 영역 바꾸기).
struct SelectionRecordTests {
    private func pressed(_ text: String) -> String? {
        var r = TypingRecord(text: text)
        return r.press(isWord: dict.isWord)?.new
    }

    @Test("보이는 글자에서 기록을 만든다")
    func fromVisibleText() {
        #expect(pressed("ㅇ데ㅣㅐㅛ했는데") == "deploy했는데")
    }

    @Test("영문 선택")
    func englishSelection() {
        #expect(pressed("dkssud gktpdy") == "안녕 하세요")
    }

    @Test("문장부호는 그대로")
    func punctuationKept() {
        #expect(pressed("skQmwl dksgdmsep?") == "나쁘지 않은데?")
    }

    @Test("보이는 글자가 그대로 text가 된다")
    func textRoundTrips() {
        #expect(TypingRecord(text: "v0.1 테스트 deploy").text == "v0.1 테스트 deploy")
    }
}

/// 고친 뒤 입력 소스 맞추기: 커서 앞 글자의 언어. true 한글, false 영문, nil 그대로(되돌림).
struct MatchSourceTests {
    private func match(_ script: String, korean: Bool) -> Bool? {
        var r = TypingRecord()
        play(script, korean: korean, into: &r)
        let fix = r.press(isWord: dict.isWord)
        #expect(fix != nil)
        return fix?.matchKorean
    }

    @Test("고친 뒤 커서 앞이 한글이면 한글로 맞춘다")
    func endsInHangul() {
        #expect(match("dkssud", korean: false) == true)
        #expect(match("gksdudwjsghksdl freegkrp ehlqslek", korean: false) == true)
        #expect(match("skQmwl dksgdmsep?", korean: false) == true)
        #expect(match("buildgksms wnd", korean: true) == true)
    }

    @Test("고친 뒤 커서 앞이 영어면 영문으로 맞춘다(한국어 문장 속 영어 단어도)")
    func endsInEnglish() {
        #expect(match("claude", korean: true) == false)
        #expect(match("rmrj docker compose", korean: true) == false)
        #expect(match("docker compose", korean: true) == false)
        #expect(match("docker 15", korean: true) == false)
        #expect(match("dkssud test", korean: false) == false)
    }

    @Test("되돌림은 맞추지 않는다(되돌리기는 앱이 원래 입력 소스로 돌린다)")
    func undoDoesNotMatch() {
        var r = TypingRecord()
        play("dkssud!", korean: false, into: &r)
        let undo = r.press(isWord: dict.isWord)
        #expect(undo?.action == .undo)
        #expect(undo?.matchKorean == nil)
    }
}
