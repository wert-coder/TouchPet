import Foundation
import Testing
@testable import TouchPetKit

@Suite("Scene packs")
struct ScenePackTests {
    private func sittingState(x: Double = 300) -> SceneState {
        var pose = CatPose()
        pose.sitting = true
        return SceneState(catX: x, catPose: pose)
    }

    private func fingerprint(_ canvas: Canvas) -> UInt64 {
        var hash: UInt64 = 0xcbf2_9ce4_8422_2325
        for byte in canvas.pixels {
            hash ^= UInt64(byte)
            hash &*= 0x0000_0100_0000_01b3
        }
        return hash
    }

    private func differenceCount(_ a: Canvas, _ b: Canvas) -> Int {
        var count = 0
        for y in 0..<min(a.height, b.height) {
            for x in 0..<min(a.width, b.width) where a.color(atX: x, y: y) != b.color(atX: x, y: y) {
                count += 1
            }
        }
        return count
    }

    @Test("every scene paints a different world at the same hour")
    func distinctScenes() {
        var fingerprints: Set<UInt64> = []
        for scene in SceneCatalog.all {
            let canvas = WorldRenderer.render(
                state: sittingState(),
                options: SceneOptions(width: 620, hour: 17.5, time: 9),
                selection: WorldSelection(scene: scene, character: .mochi)
            )
            fingerprints.insert(fingerprint(canvas))
        }
        #expect(fingerprints.count == SceneCatalog.all.count)
    }

    @Test("every scene stays opaque and sized at narrow and wide widths")
    func sceneWidths() {
        for scene in SceneCatalog.all {
            for width in [96, 140, 220, 620] {
                let canvas = WorldRenderer.render(
                    state: sittingState(x: Double(width) / 2),
                    options: SceneOptions(width: width, hour: 18, time: 4),
                    selection: WorldSelection(scene: scene, character: .pip)
                )
                #expect(canvas.width == width)
                #expect(canvas.height == WorldRenderer.barHeight)
                for y in 0..<canvas.height {
                    for x in 0..<canvas.width where canvas.alpha(atX: x, y: y) != 255 {
                        Issue.record("\(scene.displayName) is transparent at \(x),\(y) width \(width)")
                        return
                    }
                }
            }
        }
    }

    @Test("every scene and companion renders at day and night")
    func fullMatrix() {
        for scene in SceneCatalog.all {
            for character in PetID.allCases {
                for hour in [6.5, 21.5] {
                    let canvas = WorldRenderer.render(
                        state: sittingState(),
                        options: SceneOptions(width: 620, hour: hour, time: 7),
                        selection: WorldSelection(scene: scene, character: character)
                    )
                    #expect(canvas.width == 620)
                    #expect(canvas.alpha(atX: 0, y: 0) == 255)
                    #expect(canvas.alpha(atX: 619, y: 29) == 255)
                }
            }
        }
    }

    @Test("the companion changes the cat without touching the scenery")
    func companionChangesCatOnly() {
        let options = SceneOptions(width: 620, hour: 12, time: 3)
        let mochi = WorldRenderer.render(
            state: sittingState(),
            options: options,
            selection: WorldSelection(scene: .cherryMeadow, character: .mochi)
        )
        let biscuit = WorldRenderer.render(
            state: sittingState(),
            options: options,
            selection: WorldSelection(scene: .cherryMeadow, character: .biscuit)
        )

        var catDifferences = 0
        for y in 4..<26 {
            for x in 270..<330 where mochi.color(atX: x, y: y) != biscuit.color(atX: x, y: y) {
                catDifferences += 1
            }
        }
        #expect(catDifferences > 100)
        #expect(mochi.color(atX: 4, y: 4) == biscuit.color(atX: 4, y: 4))
    }

    @Test("scene and character selections survive a round trip")
    func selectionCodable() throws {
        let selection = WorldSelection(scene: .snowfallPines, character: .biscuit)
        let data = try JSONEncoder().encode(selection)
        let decoded = try JSONDecoder().decode(WorldSelection.self, from: data)
        #expect(decoded == selection)
    }

    @Test("missing and unknown pack ids fall back safely")
    func selectionFallbackDecoding() throws {
        let missing = Data("{}".utf8)
        #expect(try JSONDecoder().decode(WorldSelection.self, from: missing) == .default)

        let unknown = Data(#"{"scene":"mars","character":"alien"}"#.utf8)
        #expect(try JSONDecoder().decode(WorldSelection.self, from: unknown) == .default)

        let partial = Data(#"{"scene":"seasideDusk"}"#.utf8)
        #expect(try JSONDecoder().decode(WorldSelection.self, from: partial)
            == WorldSelection(scene: .seasideDusk, character: .mochi))
    }

    @Test("every scene style has its own metadata")
    func sceneStyles() {
        let styles = SceneCatalog.all.map(SceneCatalog.style(for:))
        #expect(Set(styles.map(\.tagline)).count == styles.count)
        #expect(Set(styles.map(\.accent)).count == styles.count)
        for style in styles {
            #expect(style.displayName == style.scene.displayName)
            #expect((0..<24).contains(style.previewHour))
        }
    }

    @Test("the dither crossfade has clean endpoints and a mixed middle")
    func ditherCrossfade() {
        let from = Canvas(width: 16, height: 8, color: RGB(hex: 0xD94A4A))
        let to = Canvas(width: 16, height: 8, color: RGB(hex: 0x2F6FB0))

        #expect(Canvas.ditherTransition(from: from, to: to, progress: 0) == from)
        #expect(Canvas.ditherTransition(from: from, to: to, progress: 1) == to)

        let middle = Canvas.ditherTransition(from: from, to: to, progress: 0.5)
        #expect(middle != from)
        #expect(middle != to)

        var fromPixels = 0
        var toPixels = 0
        for y in 0..<middle.height {
            for x in 0..<middle.width {
                let color = middle.color(atX: x, y: y)
                if color == RGB(hex: 0xD94A4A) {
                    fromPixels += 1
                } else if color == RGB(hex: 0x2F6FB0) {
                    toPixels += 1
                } else {
                    Issue.record("dither invented a colour at \(x),\(y)")
                }
            }
        }
        #expect(fromPixels + toPixels == middle.width * middle.height)
        #expect(fromPixels > 0)
        #expect(toPixels > 0)
    }

    @Test("the switch caption fades in, holds, then fades out")
    func captionTiming() {
        #expect(SceneCaption.duration == 1.5)
        #expect(SceneCaption.opacity(at: -0.1) == 0)
        #expect(SceneCaption.opacity(at: 0) == 0)
        #expect(abs(SceneCaption.opacity(at: 0.06) - 0.5) < 0.001)
        #expect(SceneCaption.opacity(at: 0.6) == 1)
        #expect(abs(SceneCaption.opacity(at: 1.35) - 0.5) < 0.001)
        #expect(SceneCaption.opacity(at: 1.5) == 0)
        #expect(SceneCaption.opacity(at: 4) == 0)

        #expect(SceneCaption.text(scene: .autumnHollow, character: .pip)
            == "Autumn Hollow · Pip")
    }

    @Test("the caption draws only while it is visible")
    func captionDrawing() {
        let base = Canvas(width: 220, height: 30, color: RGB(hex: 0x183040))
        var hidden = base
        SceneCaption.draw(
            "Seaside Dusk · Miso",
            accent: RGB(hex: 0x9FE0DA),
            into: &hidden,
            elapsed: 2
        )
        #expect(hidden == base)

        var shown = base
        SceneCaption.draw(
            "Seaside Dusk · Miso",
            accent: RGB(hex: 0x9FE0DA),
            into: &shown,
            elapsed: 0.6
        )
        #expect(differenceCount(shown, base) > 50)
    }
}
