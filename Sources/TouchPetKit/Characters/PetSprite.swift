import Foundation

/// Renders one companion from the shared quadruped rig. The rig is outlined
/// once in a neutral coat, then recolored exactly; markings and accessories
/// are overlaid afterward so every pose keeps its silhouette.
public enum PetSprite {
    public static func render(_ pose: CatPose, character: PetCharacter) -> Canvas {
        var canvas = CatSprite.render(pose, morphology: character.morphology)
        canvas.replaceColors(colorMap(for: character))

        switch character.id {
        case .miso:
            addCalicoPatches(&canvas, pose: pose, character: character)
        case .biscuit:
            addBandana(&canvas, pose: pose, character: character)
        case .mochi, .pip:
            break
        }
        return canvas
    }

    private static func colorMap(for character: PetCharacter) -> [RGB: RGB] {
        [
            CatSprite.fur: character.fur,
            CatSprite.furDark: character.furDark,
            CatSprite.stripe: character.stripe,
            CatSprite.cream: character.cream,
            CatSprite.creamDim: character.creamDim,
            CatSprite.iris: character.iris,
            CatSprite.collar: character.collar,
            CatSprite.collarDark: character.collarDark,
            CatSprite.bell: character.bell,
            CatSprite.bellShine: character.bellShine,
            CatSprite.outline: character.outline,
        ]
    }

    /// Calico is a white base with separate orange and black patches, not a
    /// recolored tabby. The patches are placed away from eyes and muzzle.
    private static func addCalicoPatches(
        _ canvas: inout Canvas,
        pose: CatPose,
        character: PetCharacter
    ) {
        let orange = RGB(hex: 0xD98242)
        let black = RGB(hex: 0x2F2A28)

        if pose.sleeping {
            canvas.fill(PixelRect(x: 9, y: 14, width: 4, height: 2), color: orange)
            canvas.fill(PixelRect(x: 16, y: 16, width: 3, height: 2), color: black)
            canvas.fill(PixelRect(x: 23, y: 13, width: 3, height: 2), color: orange)
        } else if pose.sitting {
            canvas.fill(PixelRect(x: 8, y: 16, width: 4, height: 2), color: orange)
            canvas.fill(PixelRect(x: 18, y: 17, width: 3, height: 2), color: black)
            canvas.fill(PixelRect(x: 12, y: 4, width: 3, height: 2), color: orange)
            canvas.fill(PixelRect(x: 18, y: 5, width: 2, height: 2), color: black)
            canvas.setPixel(8, 17, color: character.furDark)
        } else {
            canvas.fill(PixelRect(x: 7, y: 10, width: 4, height: 2), color: orange)
            canvas.fill(PixelRect(x: 14, y: 14, width: 3, height: 2), color: black)
            canvas.fill(PixelRect(x: 25, y: 4, width: 3, height: 2), color: orange)
            canvas.fill(PixelRect(x: 20, y: 5, width: 2, height: 1), color: black)
        }
    }

    /// Biscuit wears a triangular bandana over the collar. Its base follows the
    /// neck, so it moves with sit/settle without touching the face.
    private static func addBandana(
        _ canvas: inout Canvas,
        pose: CatPose,
        character: PetCharacter
    ) {
        guard !pose.sleeping else { return }
        let red = character.collar
        let dark = character.collarDark
        let knot = character.bell

        if pose.sitting {
            let top = 4 + (pose.settle > 0.4 ? 1 : 0) + 10
            canvas.fill(PixelRect(x: 13, y: top, width: 6, height: 1), color: red)
            canvas.fill(PixelRect(x: 14, y: top + 1, width: 4, height: 1), color: red)
            canvas.fill(PixelRect(x: 15, y: top + 2, width: 2, height: 1), color: dark)
            canvas.setPixel(15, top + 1, color: knot)
        } else {
            let top = 15
            canvas.fill(PixelRect(x: 21, y: top, width: 6, height: 1), color: red)
            canvas.fill(PixelRect(x: 22, y: top + 1, width: 4, height: 1), color: red)
            canvas.fill(PixelRect(x: 23, y: top + 2, width: 2, height: 1), color: dark)
            canvas.setPixel(22, top + 1, color: knot)
        }
    }
}
