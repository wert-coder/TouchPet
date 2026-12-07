import Testing
@testable import TouchPetKit

@Suite("Logo")
struct LogoTests {
    @Test("the icon is a 32 × 32 sticker with transparent corners")
    func icon() {
        let icon = Logo.icon()
        #expect(icon.width == 32)
        #expect(icon.height == 32)
        #expect(icon.alpha(atX: 0, y: 0) == 0)
        #expect(icon.alpha(atX: 31, y: 0) == 0)
        #expect(icon.alpha(atX: 16, y: 16) == 255)
        #expect(icon.pixels.contains(where: { $0 != 0 }))
    }

    @Test("the wordmark is a 1000 × 300 plaque")
    func wordmark() {
        let wordmark = Logo.wordmark()
        #expect(wordmark.width == 1000)
        #expect(wordmark.height == 300)
        #expect(wordmark.alpha(atX: 0, y: 0) == 0)
        #expect(wordmark.alpha(atX: 500, y: 150) == 255)
    }

    @Test("the iconset covers every iconutil slot")
    func iconset() {
        let slots = Logo.iconset()
        #expect(slots.count == 10)
        #expect(Set(slots.map(\.name)).count == 10)
        #expect(slots.first(where: { $0.name == "icon_16x16.png" })?.canvas.width == 16)
        #expect(slots.first(where: { $0.name == "icon_512x512@2x.png" })?.canvas.width == 1024)
    }
}
