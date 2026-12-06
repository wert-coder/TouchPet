import Foundation
import TouchPetKit

/// Renders the scene at fixed moments so the art can be reviewed without a
/// Touch Bar. `make snapshots` writes these into `docs/media/`.
enum SnapshotRenderer {
    /// Width of the usable app region on the reference 13-inch MacBook Pro.
    static let width = 620

    enum SnapshotError: Error, CustomStringConvertible {
        case cannotEncode(String)

        var description: String {
            switch self {
            case .cannotEncode(let name): return "Could not encode snapshot \(name)"
            }
        }
    }

    private struct Shot {
        let name: String
        let state: SceneState
        let hour: Double
        let time: Double
        var selection: WorldSelection = .default
    }

    static func renderAll(to directory: URL) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)

        var sleeping = CatPose()
        sleeping.sleeping = true
        sleeping.eyes = .closed

        var walking = CatPose()
        walking.moving = true
        walking.walkPhase = 0.3

        var walkingLeft = walking
        walkingLeft.facing = -1

        var blinking = CatPose()
        blinking.eyes = .blink

        var happy = CatPose()
        happy.eyes = .happy

        var sitting = CatPose()
        sitting.sitting = true

        let dreams = (0..<3).map { index in
            Particle(
                kind: .zzz,
                x: 322 + Double(index) * 8,
                y: 13 - Double(index) * 5,
                velocityY: -2.5,
                lifetime: 2.6,
                phase: Double(index) * 1.4
            )
        }

        let hearts = (0..<4).map { index in
            Particle(
                kind: .heart,
                x: 292 + Double(index) * 9,
                y: 13 - Double(index) * 4,
                velocityY: -6,
                lifetime: 1.6,
                phase: Double(index) * 1.3
            )
        }

        let shots = [
            Shot(
                name: "01-day.png",
                state: SceneState(catX: 330),
                hour: 10.5,
                time: 4
            ),
            Shot(
                name: "02-dusk.png",
                state: SceneState(catX: 360, catPose: walkingLeft),
                hour: 18.8,
                time: 5.5
            ),
            Shot(
                name: "03-night.png",
                state: SceneState(catX: 300, catPose: blinking),
                hour: 23,
                time: 6.2
            ),
            Shot(
                name: "04-sleeping.png",
                state: SceneState(catX: 300, catPose: sleeping, particles: dreams),
                hour: 23,
                time: 7
            ),
            Shot(
                name: "05-petting.png",
                state: SceneState(catX: 300, catPose: happy, particles: hearts),
                hour: 10.5,
                time: 8
            ),
            Shot(
                name: "06-walking.png",
                state: SceneState(catX: 390, catPose: walking),
                hour: 16.5,
                time: 9
            ),
            Shot(
                name: "07-sitting.png",
                state: SceneState(catX: 330, catPose: sitting),
                hour: 10.5,
                time: 11
            ),
            Shot(
                name: "08-autumn.png",
                state: SceneState(catX: 300, catPose: walking),
                hour: 18.6,
                time: 12,
                selection: WorldSelection(scene: .autumnHollow, character: .biscuit)
            ),
            Shot(
                name: "09-snowfall.png",
                state: SceneState(catX: 330, catPose: sitting),
                hour: 21.2,
                time: 13,
                selection: WorldSelection(scene: .snowfallPines, character: .pip)
            ),
            Shot(
                name: "10-seaside.png",
                state: SceneState(catX: 320, catPose: sitting),
                hour: 18.7,
                time: 14,
                selection: WorldSelection(scene: .seasideDusk, character: .miso)
            ),
        ]

        for shot in shots {
            let canvas = WorldRenderer.render(
                state: shot.state,
                options: SceneOptions(
                    width: width,
                    hour: shot.hour,
                    time: shot.time
                ),
                selection: shot.selection
            )
            try write(canvas, named: shot.name, to: directory)
        }

        try renderPackPreviews(to: directory)

        // A halfway frame of the switch, kept as documentation for the dither.
        let cherry = WorldRenderer.render(
            state: SceneState(catX: 310, catPose: sitting),
            options: SceneOptions(width: width, hour: 17.5, time: 15),
            selection: WorldSelection(scene: .cherryMeadow, character: .mochi)
        )
        let autumn = WorldRenderer.render(
            state: SceneState(catX: 310, catPose: sitting),
            options: SceneOptions(width: width, hour: 17.5, time: 15),
            selection: WorldSelection(scene: .autumnHollow, character: .miso)
        )
        try write(
            Canvas.ditherTransition(from: cherry, to: autumn, progress: 0.5),
            named: "11-crossfade.png",
            to: directory
        )

        try write(
            renderPackSheet(hour: 10.5, time: 16),
            named: "12-packs-day.png",
            to: directory
        )
        try write(
            renderPackSheet(hour: 22, time: 16),
            named: "13-packs-night.png",
            to: directory
        )

        var captioned = WorldRenderer.render(
            state: SceneState(catX: 330, catPose: sitting),
            options: SceneOptions(width: width, hour: 18.6, time: 17),
            selection: WorldSelection(scene: .autumnHollow, character: .pip)
        )
        SceneCaption.draw(
            SceneCaption.text(scene: .autumnHollow, character: .pip),
            accent: SceneCatalog.style(for: .autumnHollow).accent,
            into: &captioned,
            elapsed: 0.75
        )
        try write(captioned, named: "14-caption.png", to: directory)
    }

    /// Four scenes down, four companions across. The sheet is the review and
    /// documentation image for the whole matrix.
    private static func renderPackSheet(hour: Double, time: Double) -> Canvas {
        let cellWidth = 140
        let cellHeight = WorldRenderer.barHeight
        let gutter = 6
        var result = Canvas(
            width: cellWidth * 4 + gutter * 5,
            height: cellHeight * 4 + gutter * 5,
            color: RGB(hex: 0x0B1118)
        )

        for (row, scene) in SceneCatalog.all.enumerated() {
            for (column, character) in PetID.allCases.enumerated() {
                var pose = CatPose()
                pose.sitting = true
                let cell = WorldRenderer.render(
                    state: SceneState(catX: Double(cellWidth) / 2, catPose: pose),
                    options: SceneOptions(width: cellWidth, hour: hour, time: time),
                    selection: WorldSelection(scene: scene, character: character)
                )
                result.blit(
                    cell,
                    x: gutter + column * (cellWidth + gutter),
                    y: gutter + row * (cellHeight + gutter)
                )
            }
        }
        return result
    }

    /// The same 140 pt preview the menu builds, for every scene/companion pair.
    private static func renderPackPreviews(to directory: URL) throws {
        let previewWidth = 140

        for scene in SceneCatalog.all {
            for character in PetID.allCases {
                var pose = CatPose()
                pose.sitting = true
                let canvas = WorldRenderer.render(
                    state: SceneState(catX: Double(previewWidth) / 2, catPose: pose),
                    options: SceneOptions(
                        width: previewWidth,
                        hour: SceneCatalog.style(for: scene).previewHour,
                        time: 3
                    ),
                    selection: WorldSelection(scene: scene, character: character)
                )
                try write(
                    canvas,
                    named: "packs/\(scene.rawValue)-\(character.rawValue).png",
                    to: directory,
                    scale: 2
                )
            }
        }

        var sitting = CatPose()
        sitting.sitting = true
        for character in PetID.allCases {
            let sprite = PetSprite.render(
                sitting,
                character: PetCatalog.character(for: character)
            )
            try write(
                sprite,
                named: "characters/\(character.rawValue).png",
                to: directory,
                scale: 3
            )
        }
    }

    private static func write(
        _ canvas: Canvas,
        named name: String,
        to directory: URL,
        scale: Int = 2
    ) throws {
        let url = directory.appendingPathComponent(name)
        guard let data = canvas.pngData(scale: scale) else {
            throw SnapshotError.cannotEncode(name)
        }
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try data.write(to: url)
        print("wrote \(url.path)")
    }
}
