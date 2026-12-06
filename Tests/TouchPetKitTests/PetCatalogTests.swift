import Testing
@testable import TouchPetKit

@Suite("PetCatalog")
struct PetCatalogTests {
    @Test("four companions with stable, unique ids")
    func catalogue() {
        #expect(PetCatalog.all.count == 4)
        #expect(Set(PetCatalog.all.map(\.id)).count == 4)
        #expect(Set(PetCatalog.all.map(\.name)).count == 4)
    }

    @Test("every companion renders every pose")
    func poses() {
        var sitting = CatPose()
        sitting.sitting = true
        var sleeping = CatPose()
        sleeping.sleeping = true
        var walking = CatPose()
        walking.moving = true
        walking.walkPhase = 0.25
        var happy = CatPose()
        happy.eyes = .happy

        for character in PetCatalog.all {
            for pose in [CatPose(), walking, sitting, sleeping, happy] {
                let canvas = PetSprite.render(pose, character: character)
                #expect(canvas.width == CatSprite.width)
                #expect(canvas.height == CatSprite.height)
                #expect(canvas.pixels.contains(where: { $0 != 0 }))
            }
        }
    }

    @Test("companions are not palette swaps of one silhouette")
    func distinct() {
        let idle = CatPose()
        let canvases = PetCatalog.all.map { PetSprite.render(idle, character: $0) }
        #expect(Set(canvases.map(\.pixels)).count == 4)
        #expect(PetCatalog.character(for: .pip).morphology == .sleek)
        #expect(PetCatalog.character(for: .miso).morphology == .fluffy)
        #expect(PetCatalog.character(for: .biscuit).morphology == .dog)
    }

    @Test("calico patches and tuxedo collar are present")
    func markings() {
        let miso = PetSprite.render(CatPose(), character: PetCatalog.character(for: .miso))
        #expect(miso.color(atX: 8, y: 10) == RGB(hex: 0xD98242))
        #expect(miso.color(atX: 15, y: 14) == RGB(hex: 0x2F2A28))

        let pip = PetSprite.render(CatPose(), character: PetCatalog.character(for: .pip))
        #expect(pip.color(atX: 23, y: 14) == RGB(hex: 0x2E8C8C))
    }

    @Test("unknown character ids fall back to Mochi")
    func fallback() {
        #expect(PetCatalog.character(for: nil).id == .mochi)
        #expect(PetCatalog.character(for: "nope").id == .mochi)
        #expect(PetCatalog.character(for: "pip").id == .pip)
    }
}
