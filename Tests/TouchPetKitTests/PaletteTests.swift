import Testing
@testable import TouchPetKit

@Suite("Palette")
struct PaletteTests {
    @Test("midday is brighter than midnight")
    func dayIsBrighterThanNight() {
        let noon = Palette.at(hour: 12.5)
        let night = Palette.at(hour: 0)
        #expect(noon.skyTop.luminance > night.skyTop.luminance)
        #expect(noon.ground.luminance > night.ground.luminance)
        #expect(noon.nightness < night.nightness)
    }

    @Test("nightness stays within its documented range")
    func nightnessRange() {
        for hour in stride(from: 0.0, through: 24.0, by: 0.5) {
            let value = Palette.at(hour: hour).nightness
            #expect(value >= 0 && value <= 1)
        }
        #expect(Palette.at(hour: 0).nightness > 0.9)
        #expect(Palette.at(hour: 12).nightness < 0.05)
    }

    @Test("hours wrap around the clock")
    func wrapsAround() {
        #expect(Palette.at(hour: 25) == Palette.at(hour: 1))
        #expect(Palette.at(hour: -1) == Palette.at(hour: 23))
        #expect(Palette.at(hour: 48) == Palette.at(hour: 0))
    }

    @Test("the palette is continuous across midnight")
    func continuousAcrossMidnight() {
        let before = Palette.at(hour: 23.999)
        let after = Palette.at(hour: 0.001)
        #expect(abs(Int(before.skyTop.red) - Int(after.skyTop.red)) <= 1)
        #expect(abs(Int(before.skyTop.green) - Int(after.skyTop.green)) <= 1)
        #expect(abs(Int(before.skyTop.blue) - Int(after.skyTop.blue)) <= 1)
        #expect(abs(before.nightness - after.nightness) < 0.01)
    }

    @Test("dawn has a warm horizon relative to the zenith")
    func dawnIsWarmAtTheHorizon() {
        let dawn = Palette.at(hour: 6.5)
        let horizonWarmth = Int(dawn.skyHorizon.red) - Int(dawn.skyHorizon.blue)
        let zenithWarmth = Int(dawn.skyTop.red) - Int(dawn.skyTop.blue)
        #expect(horizonWarmth > zenithWarmth)
        #expect(horizonWarmth > 0)
    }
}
