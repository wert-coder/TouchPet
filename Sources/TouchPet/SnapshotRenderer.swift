import Foundation
import TouchPetKit

/// Renders the scene at fixed moments so the art can be reviewed without a
/// Touch Bar. `make snapshots` writes these into `docs/media/`.
enum SnapshotRenderer {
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
        let escapePressed: Bool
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
                time: 4,
                escapePressed: false
            ),
            Shot(
                name: "02-dusk.png",
                state: SceneState(catX: 360, catPose: walkingLeft),
                hour: 18.8,
                time: 5.5,
                escapePressed: false
            ),
            Shot(
                name: "03-night.png",
                state: SceneState(catX: 300, catPose: blinking),
                hour: 23,
                time: 6.2,
                escapePressed: false
            ),
            Shot(
                name: "04-sleeping.png",
                state: SceneState(catX: 300, catPose: sleeping, particles: dreams),
                hour: 23,
                time: 7,
                escapePressed: false
            ),
            Shot(
                name: "05-petting.png",
                state: SceneState(catX: 300, catPose: happy, particles: hearts),
                hour: 10.5,
                time: 8,
                escapePressed: true
            ),
            Shot(
                name: "06-walking.png",
                state: SceneState(catX: 470, catPose: walking),
                hour: 16.5,
                time: 9,
                escapePressed: false
            ),
        ]

        for shot in shots {
            let canvas = WorldRenderer.render(
                state: shot.state,
                options: SceneOptions(
                    width: 1000,
                    hour: shot.hour,
                    time: shot.time,
                    showEscapeKey: true,
                    escapePressed: shot.escapePressed
                )
            )
            guard let data = canvas.pngData(scale: 2) else {
                throw SnapshotError.cannotEncode(shot.name)
            }
            try data.write(to: directory.appendingPathComponent(shot.name))
            print("wrote \(directory.appendingPathComponent(shot.name).path)")
        }
    }
}
