import Testing
@testable import TouchPetKit

@Suite("Canvas")
struct CanvasTests {
    private let ink = RGB(hex: 0xE9944F)
    private let paper = RGB(hex: 0x101820)

    @Test("the buffer starts transparent unless filled")
    func emptyCanvas() {
        let canvas = Canvas(width: 4, height: 3)
        #expect(canvas.pixels.count == 4 * 3 * 4)
        #expect(canvas.alpha(atX: 0, y: 0) == 0)
    }

    @Test("fill covers exactly the requested rectangle")
    func fillRect() {
        var canvas = Canvas(width: 6, height: 6, color: paper)
        canvas.fill(PixelRect(x: 2, y: 1, width: 3, height: 2), color: ink)
        #expect(canvas.color(atX: 2, y: 1) == ink)
        #expect(canvas.color(atX: 4, y: 2) == ink)
        #expect(canvas.color(atX: 1, y: 1) == paper)
        #expect(canvas.color(atX: 5, y: 2) == paper)
        #expect(canvas.color(atX: 2, y: 3) == paper)
    }

    @Test("rounded rectangles leave their corners transparent")
    func roundedCorners() {
        var canvas = Canvas(width: 10, height: 10)
        canvas.fillRounded(PixelRect(x: 0, y: 0, width: 10, height: 10), radius: 3, color: ink)
        #expect(canvas.alpha(atX: 0, y: 0) == 0)
        #expect(canvas.alpha(atX: 9, y: 0) == 0)
        #expect(canvas.alpha(atX: 5, y: 0) == 255)
        #expect(canvas.alpha(atX: 5, y: 5) == 255)
    }

    @Test("ellipses stay inside their bounding box")
    func ellipse() {
        var canvas = Canvas(width: 9, height: 9)
        canvas.fillEllipse(in: PixelRect(x: 0, y: 0, width: 9, height: 9), color: ink)
        #expect(canvas.alpha(atX: 4, y: 4) == 255)
        #expect(canvas.alpha(atX: 0, y: 0) == 0)
        #expect(canvas.alpha(atX: 8, y: 8) == 0)
        #expect(canvas.alpha(atX: 4, y: 0) == 255)
    }

    @Test("outline wraps opaque pixels and leaves the interior alone")
    func outline() {
        var canvas = Canvas(width: 5, height: 5)
        canvas.fill(PixelRect(x: 2, y: 2, width: 1, height: 1), color: ink)
        canvas.outline(color: .white)
        #expect(canvas.color(atX: 1, y: 2) == .white)
        #expect(canvas.color(atX: 2, y: 1) == .white)
        #expect(canvas.color(atX: 2, y: 2) == ink)
        #expect(canvas.alpha(atX: 0, y: 0) == 0)
    }

    @Test("blit respects transparency and flip")
    func blitAndFlip() {
        var sprite = Canvas(width: 3, height: 1)
        sprite.setPixel(0, 0, color: ink)
        sprite.setPixel(1, 0, color: ink)

        var canvas = Canvas(width: 5, height: 1)
        canvas.blit(sprite, x: 1, y: 0)
        #expect(canvas.color(atX: 1, y: 0) == ink)
        #expect(canvas.color(atX: 2, y: 0) == ink)
        #expect(canvas.alpha(atX: 3, y: 0) == 0)

        var mirrored = Canvas(width: 5, height: 1)
        mirrored.blit(sprite, x: 1, y: 0, flipped: true)
        #expect(mirrored.color(atX: 2, y: 0) == ink)
        #expect(mirrored.color(atX: 3, y: 0) == ink)
        #expect(mirrored.alpha(atX: 1, y: 0) == 0)
    }

    @Test("nearest-neighbour scaling replicates every pixel")
    func scaling() {
        var canvas = Canvas(width: 2, height: 1)
        canvas.setPixel(0, 0, color: ink)
        let scaled = canvas.scaled(by: 3)
        #expect(scaled.width == 6)
        #expect(scaled.height == 3)
        #expect(scaled.color(atX: 2, y: 2) == ink)
        #expect(scaled.color(atX: 4, y: 0) == RGB.black)
        #expect(scaled.alpha(atX: 4, y: 0) == 0)
    }

    @Test("erasing punches a transparent hole")
    func erasePixel() {
        var canvas = Canvas(width: 4, height: 4, color: paper)
        canvas.erasePixel(2, 2)
        #expect(canvas.alpha(atX: 2, y: 2) == 0)
        #expect(canvas.color(atX: 1, y: 2) == paper)
        #expect(canvas.color(atX: 2, y: 1) == paper)
    }

    @Test("PNG export produces data")
    func pngExport() {
        var canvas = Canvas(width: 8, height: 4, color: paper)
        canvas.setPixel(2, 1, color: ink)
        let data = canvas.pngData(scale: 2)
        #expect(data != nil)
        #expect((data?.count ?? 0) > 0)
    }

    @Test("pixel font draws the expected number of columns")
    func pixelFont() {
        #expect(PixelFont.width(of: "esc", scale: 1) == 11)
        #expect(PixelFont.width(of: "esc", scale: 2) == 22)

        var canvas = Canvas(width: 12, height: 6)
        PixelFont.draw("esc", into: &canvas, x: 0, y: 0, color: ink)
        var opaque = 0
        for y in 0..<6 {
            for x in 0..<12 where canvas.alpha(atX: x, y: y) > 0 {
                opaque += 1
            }
        }
        #expect(opaque > 10)
    }

    @Test("exact color replacement leaves other pixels alone")
    func replaceColors() {
        var canvas = Canvas(width: 3, height: 2, color: RGB(hex: 0x111111))
        canvas.setPixel(1, 0, color: RGB(hex: 0xE9944F))
        canvas.setPixel(2, 1, color: RGB(hex: 0xE9944F))
        canvas.replaceColors([RGB(hex: 0xE9944F): RGB(hex: 0x223344)])

        #expect(canvas.color(atX: 1, y: 0) == RGB(hex: 0x223344))
        #expect(canvas.color(atX: 2, y: 1) == RGB(hex: 0x223344))
        #expect(canvas.color(atX: 0, y: 0) == RGB(hex: 0x111111))
    }
}
