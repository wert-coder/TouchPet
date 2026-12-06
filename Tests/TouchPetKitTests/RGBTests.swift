import Testing
@testable import TouchPetKit

@Suite("RGB")
struct RGBTests {
    @Test("hex literals map to the expected components")
    func hexComponents() {
        let color = RGB(hex: 0xE9944F)
        #expect(color.red == 0xE9)
        #expect(color.green == 0x94)
        #expect(color.blue == 0x4F)
    }

    @Test("interpolation hits both endpoints and the midpoint")
    func interpolation() {
        let black = RGB.black
        let white = RGB.white
        #expect(RGB.lerp(black, white, 0) == black)
        #expect(RGB.lerp(black, white, 1) == white)
        #expect(RGB.lerp(black, white, 0.5) == RGB(hex: 0x808080))
    }

    @Test("interpolation clamps outside the unit range")
    func interpolationClamps() {
        let start = RGB(hex: 0x102030)
        let end = RGB(hex: 0xF0E0D0)
        #expect(RGB.lerp(start, end, -1) == start)
        #expect(RGB.lerp(start, end, 2) == end)
    }

    @Test("luminance orders colors by perceived brightness")
    func luminanceOrdering() {
        #expect(RGB.black.luminance < RGB.white.luminance)
        #expect(RGB(hex: 0xFF0000).luminance > RGB(hex: 0x000080).luminance)
    }
}
