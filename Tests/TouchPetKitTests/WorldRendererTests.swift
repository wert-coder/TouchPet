import Testing
@testable import TouchPetKit

@Suite("WorldRenderer")
struct WorldRendererTests {
    private func averageLuminance(_ canvas: Canvas) -> Double {
        var total = 0.0
        for y in 0..<canvas.height {
            for x in 0..<canvas.width {
                total += canvas.color(atX: x, y: y)?.luminance ?? 0
            }
        }
        return total / Double(canvas.width * canvas.height)
    }

    @Test("the scene matches the bar dimensions and stays opaque")
    func dimensions() {
        let canvas = WorldRenderer.render(
            state: SceneState(catX: 200),
            options: SceneOptions(width: 420, hour: 12)
        )
        #expect(canvas.width == 420)
        #expect(canvas.height == 30)

        var transparent = 0
        for y in 0..<canvas.height {
            for x in 0..<canvas.width where canvas.alpha(atX: x, y: y) != 255 {
                transparent += 1
            }
        }
        #expect(transparent == 0)
    }

    @Test("scenery stays inside the canvas at narrow widths")
    func narrowWidths() {
        for width in [96, 140, 220, 360] {
            let canvas = WorldRenderer.render(
                state: SceneState(catX: Double(width) / 2),
                options: SceneOptions(width: width, hour: 10.5, time: 4)
            )
            #expect(canvas.width == width)
            #expect(canvas.alpha(atX: 0, y: 0) == 255)
            #expect(canvas.alpha(atX: width - 1, y: 29) == 255)
        }
    }

    @Test("the cottage window is warm at night")
    func cottageGlow() {
        func warmPixels(hour: Double) -> Int {
            let canvas = WorldRenderer.render(
                state: SceneState(catX: 20),
                options: SceneOptions(width: 620, hour: hour, time: 4)
            )
            var count = 0
            for y in 16..<24 {
                for x in 350..<400 {
                    guard let color = canvas.color(atX: x, y: y) else { continue }
                    if color.red > 200, color.green > 150, color.blue < 150 {
                        count += 1
                    }
                }
            }
            return count
        }

        #expect(warmPixels(hour: 22) > warmPixels(hour: 12))
    }

    @Test("daytime is measurably brighter than night")
    func dayVersusNight() {
        let day = WorldRenderer.render(state: SceneState(catX: 200), options: SceneOptions(width: 300, hour: 12))
        let night = WorldRenderer.render(state: SceneState(catX: 200), options: SceneOptions(width: 300, hour: 0))
        #expect(averageLuminance(day) > averageLuminance(night) * 2)
    }

    @Test("the escape key is optional")
    func escapeKeyToggle() {
        let withKey = WorldRenderer.render(
            state: SceneState(catX: 300),
            options: SceneOptions(width: 300, hour: 21, showEscapeKey: true)
        )
        let withoutKey = WorldRenderer.render(
            state: SceneState(catX: 300),
            options: SceneOptions(width: 300, hour: 21, showEscapeKey: false)
        )
        var differences = 0
        for y in 0..<30 {
            for x in 0..<WorldRenderer.escapeRegionWidth where withKey.color(atX: x, y: y) != withoutKey.color(atX: x, y: y) {
                differences += 1
            }
        }
        #expect(differences > 100)
    }

    @Test("moving the cat changes the scene around it")
    func catPositionMatters() {
        let left = WorldRenderer.render(state: SceneState(catX: 150), options: SceneOptions(width: 300, hour: 12))
        let right = WorldRenderer.render(state: SceneState(catX: 240), options: SceneOptions(width: 300, hour: 12))
        var differences = 0
        for y in 0..<30 {
            for x in 0..<300 where left.color(atX: x, y: y) != right.color(atX: x, y: y) {
                differences += 1
            }
        }
        #expect(differences > 200)
    }

    @Test("the cherry tree carries blossom colour in the daytime")
    func cherryTreeBlossoms() {
        let canvas = WorldRenderer.render(
            state: SceneState(catX: 20),
            options: SceneOptions(width: 620, hour: 10.5, time: 4)
        )
        var blossomPixels = 0
        for y in 0..<15 {
            for x in 465..<620 {
                guard let color = canvas.color(atX: x, y: y) else { continue }
                let red = Int(color.red)
                if red > 180, red > Int(color.green) + 25, red > Int(color.blue) + 15 {
                    blossomPixels += 1
                }
            }
        }
        #expect(blossomPixels > 100)
    }

    @Test("the cherry tree leans left with a longer left limb")
    func cherryTreeIsAsymmetric() {
        let canvas = WorldRenderer.render(
            state: SceneState(catX: 20),
            options: SceneOptions(width: 620, hour: 10.5, time: 4)
        )
        let trunkX = Int((620.0 * 0.82).rounded())
        var left = 0
        var right = 0
        for y in 0..<17 {
            for x in 0..<620 {
                guard let color = canvas.color(atX: x, y: y) else { continue }
                let red = Int(color.red)
                guard red > 180, red > Int(color.green) + 25, red > Int(color.blue) + 15 else { continue }
                if x < trunkX {
                    left += 1
                } else {
                    right += 1
                }
            }
        }
        #expect(left > right * 2)
    }

    @Test("petals move between frames")
    func fallingPetalsAnimate() {
        let first = WorldRenderer.render(
            state: SceneState(catX: 20),
            options: SceneOptions(width: 620, hour: 10.5, time: 4)
        )
        let second = WorldRenderer.render(
            state: SceneState(catX: 20),
            options: SceneOptions(width: 620, hour: 10.5, time: 4.3)
        )
        var differences = 0
        for y in 8..<24 {
            for x in 470..<570 where first.color(atX: x, y: y) != second.color(atX: x, y: y) {
                differences += 1
            }
        }
        #expect(differences > 0)
    }

    @Test("the night sky has bright points away from the escape key")
    func nightLights() {
        let night = WorldRenderer.render(
            state: SceneState(catX: 700),
            options: SceneOptions(width: 500, hour: 23, time: 3)
        )
        var brightSkyPixels = 0
        for y in 0..<WorldRenderer.groundTop {
            for x in (WorldRenderer.escapeRegionWidth + 10)..<500 where (night.color(atX: x, y: y)?.luminance ?? 0) > 0.6 {
                brightSkyPixels += 1
            }
        }
        #expect(brightSkyPixels > 0)
    }
}
