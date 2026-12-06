import Testing
@testable import TouchPetKit

@Suite("SceneCatalog")
struct SceneCatalogTests {
    @Test("every scene has a distinct display name")
    func catalogue() {
        #expect(SceneCatalog.all.count == 4)
        #expect(Set(SceneCatalog.all.map(\.displayName)).count == 4)
    }

    @Test("scene grades keep the time-of-day structure")
    func palettes() {
        for scene in SceneCatalog.all {
            let day = SceneCatalog.palette(for: scene, hour: 12)
            let night = SceneCatalog.palette(for: scene, hour: 0)
            #expect(day.nightness == 0)
            #expect(night.nightness == 1)
            #expect(day.skyTop != night.skyTop)
            #expect(day.ground != night.ground)
        }

        let cherry = SceneCatalog.palette(for: .cherryMeadow, hour: 12)
        let autumn = SceneCatalog.palette(for: .autumnHollow, hour: 12)
        let snow = SceneCatalog.palette(for: .snowfallPines, hour: 12)
        let sea = SceneCatalog.palette(for: .seasideDusk, hour: 12)
        #expect(Set([cherry.ground, autumn.ground, snow.ground, sea.ground]).count == 4)
    }

    @Test("unknown selection ids fall back to Cherry Meadow and Mochi")
    func fallback() {
        let selection = WorldSelection(sceneID: "missing", characterID: "missing")
        #expect(selection == .default)
        #expect(WorldSelection(sceneID: "autumnHollow", characterID: "pip")
            == WorldSelection(scene: .autumnHollow, character: .pip))
    }
}
