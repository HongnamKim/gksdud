import AppKit
import GksdudMac
import Testing

private let transient = NSPasteboard.PasteboardType("org.nspasteboard.TransientType")

@MainActor
struct ClipboardSwapTests {
    let pb = NSPasteboard(name: .init("gksdud-test-\(UUID().uuidString)"))

    @Test("넣은 글자가 보이고 임시 표시가 붙는다")
    func putShowsText() {
        let swap = ClipboardSwap(pasteboard: pb)
        swap.put("deploy")
        #expect(pb.string(forType: .string) == "deploy")
        #expect(pb.types?.contains(transient) == true)
    }

    @Test("되돌리면 원래 문자열이 돌아온다")
    func restoresString() {
        pb.clearContents()
        pb.setString("원래", forType: .string)
        let swap = ClipboardSwap(pasteboard: pb)
        swap.put("deploy")
        #expect(swap.restoreNow())
        #expect(pb.string(forType: .string) == "원래")
        #expect(pb.types?.contains(transient) == false)
    }

    @Test("이미지와 여러 항목도 그대로 돌아온다")
    func restoresAllItemsAndTypes() {
        pb.clearContents()
        let a = NSPasteboardItem()
        a.setString("첫째", forType: .string)
        let b = NSPasteboardItem()
        b.setData(Data([1, 2, 3]), forType: .png)
        b.setString("둘째", forType: .string)
        pb.writeObjects([a, b])
        let swap = ClipboardSwap(pasteboard: pb)
        swap.put("deploy")
        #expect(swap.restoreNow())
        let items = pb.pasteboardItems ?? []
        #expect(items.count == 2)
        #expect(items.first?.string(forType: .string) == "첫째")
        #expect(items.last?.data(forType: .png) == Data([1, 2, 3]))
        #expect(items.last?.string(forType: .string) == "둘째")
    }

    @Test("연달아 넣어도 처음 원본을 지킨다")
    func keepsFirstOriginal() {
        pb.clearContents()
        pb.setString("원래", forType: .string)
        let swap = ClipboardSwap(pasteboard: pb)
        swap.put("a")
        swap.put("b")
        #expect(swap.restoreNow())
        #expect(pb.string(forType: .string) == "원래")
    }

    @Test("빈 클립보드도 빈 채로 돌아온다")
    func restoresEmpty() {
        pb.clearContents()
        let swap = ClipboardSwap(pasteboard: pb)
        swap.put("deploy")
        #expect(swap.restoreNow())
        #expect((pb.pasteboardItems ?? []).isEmpty)
    }
}
