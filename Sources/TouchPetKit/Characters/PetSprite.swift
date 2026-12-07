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
    /// recolored tabby. The patches follow the rig's head/body anchors and
    /// stay clear of the eyes, nose, and muzzle; fixed rectangles used to
    /// drift across Miso's face as she walked.
    private static func addCalicoPatches(
        _ canvas: inout Canvas,
        pose: CatPose,
        character: PetCharacter
    ) {
        let orange = RGB(hex: 0xD98242)
        let black = RGB(hex: 0x2F2A28)
        let layout = CatSprite.layout(for: pose)

        if pose.sleeping {
            canvas.fill(PixelRect(x: 9, y: 14, width: 4, height: 2), color: orange)
            canvas.fill(PixelRect(x: 16, y: 16, width: 3, height: 2), color: black)
            canvas.fill(PixelRect(x: 23, y: 13, width: 3, height: 2), color: orange)
        } else if pose.sitting {
            canvas.fill(PixelRect(x: 8, y: 16, width: 4, height: 2), color: orange)
            canvas.fill(PixelRect(x: 18, y: 17, width: 3, height: 2), color: black)

            // Orange over the far ear/forehead, black on the near cheek.
            canvas.setPixel(layout.headX + 2, layout.headTop - 1, color: orange)
            canvas.fill(
                PixelRect(x: layout.headX + 1, y: layout.headTop + 1, width: 3, height: 1),
                color: orange
            )
            canvas.fill(
                PixelRect(x: layout.headX + 10, y: layout.headTop + 6, width: 2, height: 2),
                color: black
            )
            canvas.setPixel(8, 17, color: character.furDark)
        } else {
            let squash = layout.squash
            canvas.fill(PixelRect(x: 8 + squash, y: layout.bodyTop + 2, width: 4, height: 2), color: orange)
            canvas.fill(PixelRect(x: 13 + squash, y: layout.bodyTop + 4, width: 3, height: 2), color: black)

            // A calico mask: a whole orange far ear with a splash onto the
            // brow, and a black near ear with a cheek patch. The eyes, nose,
            // and muzzle stay white, so the face keeps its expression.
            let flick = pose.earFlick > 0.5 ? 1 : 0
            let droop = pose.running ? 1 : 0
            canvas.setPixel(layout.headX + 1, layout.headTop - 2 + droop, color: orange)
            canvas.fill(
                PixelRect(x: layout.headX, y: layout.headTop - 1 + droop, width: 3, height: 2),
                color: orange
            )
            canvas.setPixel(layout.headX + 1, layout.headTop - 1 + droop, color: CatSprite.pink)
            canvas.fill(
                PixelRect(x: layout.headX + 1, y: layout.headTop + 1, width: 3, height: 1),
                color: orange
            )

            canvas.setPixel(layout.headX + 11 + flick, layout.headTop - 2 + droop, color: black)
            canvas.fill(
                PixelRect(x: layout.headX + 10 + flick, y: layout.headTop - 1 + droop, width: 3, height: 2),
                color: black
            )
            canvas.setPixel(layout.headX + 11 + flick, layout.headTop - 1 + droop, color: CatSprite.pink)
            canvas.fill(
                PixelRect(x: layout.headX + 10, y: layout.headTop + 6, width: 2, height: 1),
                color: black
            )
            canvas.setPixel(layout.headX + 10, layout.headTop + 7, color: black)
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
        let layout = CatSprite.layout(for: pose)

        if pose.sitting {
            let top = layout.bodyTop + 4
            canvas.fill(PixelRect(x: 13, y: top, width: 6, height: 1), color: red)
            canvas.fill(PixelRect(x: 14, y: top + 1, width: 4, height: 1), color: red)
            canvas.fill(PixelRect(x: 15, y: top + 2, width: 2, height: 1), color: dark)
            canvas.setPixel(15, top + 1, color: knot)
        } else {
            let top = layout.bodyTop + 6
            canvas.fill(PixelRect(x: 20, y: top, width: 6, height: 1), color: red)
            canvas.fill(PixelRect(x: 21, y: top + 1, width: 4, height: 1), color: red)
            canvas.fill(PixelRect(x: 22, y: top + 2, width: 2, height: 1), color: dark)
            canvas.setPixel(21, top + 1, color: knot)
        }
    }
}
