import Foundation
import MochiRunKit
import TouchPetKit

/// Renders deterministic game frames for the README and visual review. The
/// tiny autopilot is only here: it produces a plausible scored run for the
/// game-over panels and is not part of the game or the app.
enum MochiRunSnapshotRenderer {
    static let width = 620

    enum SnapshotError: Error, CustomStringConvertible {
        case cannotEncode(String)

        var description: String {
            switch self {
            case .cannotEncode(let name): return "Could not encode snapshot \(name)"
            }
        }
    }

    static func renderAll(to directory: URL) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)

        var ready = RunnerGame(width: width, seed: 0x5EED_0001)
        for _ in 0..<18 {
            ready.update(deltaTime: 1.0 / 30.0)
        }
        try write(
            RunnerRenderer.render(
                game: ready,
                width: width,
                hour: 10.5,
                time: promptOn(ready.animationTime),
                best: 0
            ),
            named: "01-ready.png",
            to: directory
        )

        let running = runningScene(seed: 0x5EED_0002)
        try write(
            RunnerRenderer.render(
                game: running,
                width: width,
                hour: 10.5,
                time: running.animationTime,
                best: 420
            ),
            named: "02-running.png",
            to: directory
        )
        let jump = jumpScene(seed: 0x5EED_0003)
        try write(
            RunnerRenderer.render(
                game: jump,
                width: width,
                hour: 10.5,
                time: jump.animationTime,
                best: 420
            ),
            named: "03-jump.png",
            to: directory
        )
        let slide = slideScene(seed: 0x5EED_0004)
        try write(
            RunnerRenderer.render(
                game: slide,
                width: width,
                hour: 10.5,
                time: slide.animationTime,
                best: 420
            ),
            named: "04-slide.png",
            to: directory
        )
        try write(
            RunnerRenderer.render(
                game: running,
                width: width,
                hour: 18.8,
                time: running.animationTime,
                best: 420
            ),
            named: "05-dusk.png",
            to: directory
        )
        try write(
            RunnerRenderer.render(
                game: running,
                width: width,
                hour: 22.5,
                time: running.animationTime,
                best: 420
            ),
            named: "06-night.png",
            to: directory
        )

        let dead = deadRun(seed: 0x5EED_0005)
        let deadTime = promptOn(dead.game.animationTime)
        try write(
            RunnerRenderer.render(
                game: dead.game,
                width: width,
                hour: 17.5,
                time: deadTime,
                best: dead.best,
                newBest: false
            ),
            named: "07-gameover.png",
            to: directory
        )
        try write(
            RunnerRenderer.render(
                game: dead.game,
                width: width,
                hour: 17.5,
                time: deadTime,
                best: max(0, dead.game.score - 12),
                newBest: true
            ),
            named: "08-newbest.png",
            to: directory
        )

        try write(
            obstacleSheet(),
            named: "09-obstacles.png",
            to: directory
        )
        try write(
            spriteSheet(),
            named: "10-sprites.png",
            to: directory,
            scale: 6
        )
        try write(
            MochiRunIcon.icon(),
            named: "11-icon.png",
            to: directory,
            scale: 12
        )
    }

    // MARK: - Scenes

    /// A short warm-up lets the first spawned hazard appear in the distance.
    /// Everything near the cat is then placed by hand so the frame is composed
    /// rather than left to the spawner.
    private static func started(seed: UInt64) -> RunnerGame {
        var game = RunnerGame(width: width, seed: seed)
        game.start()
        advance(&game, seconds: 0.3)
        return game
    }

    private static func runningScene(seed: UInt64) -> RunnerGame {
        var game = played(seed: seed, seconds: 11)
        if game.phase != .running {
            game = started(seed: seed)
        }

        // Put the trail over an existing hazard rather than adding another
        // prop on top of it. The swipe is only a few pixels of parallax away
        // by the time the frame is rendered.
        let target = game.obstacles.first { obstacle in
            guard !obstacle.broken, !obstacle.kind.isAerial else { return false }
            let x = game.screenX(of: obstacle) - game.catX
            return x > 80 && x < 260
        }
        if let target {
            let base = game.screenX(of: target) - game.catX - 20
            game.placeFishTrail(count: 5, screenOffset: base)
        } else {
            game.placeObstacle(.stump, screenOffset: 145)
            game.placeFishTrail(count: 5, screenOffset: 125)
        }
        advance(&game, seconds: 0.12)
        return game
    }

    private static func jumpScene(seed: UInt64) -> RunnerGame {
        var game = started(seed: seed)
        game.placeObstacle(.rock, screenOffset: 34)
        for (index, y) in [15, 13, 13, 15].enumerated() {
            game.placeFish(y: y, screenOffset: 54 + Double(index) * 10)
        }
        game.pressJump()
        advance(&game, seconds: 0.16)
        return game
    }

    private static func slideScene(seed: UInt64) -> RunnerGame {
        var game = started(seed: seed)
        game.placeObstacle(.branch, screenOffset: 22)
        game.placeFish(y: 19, screenOffset: 62)
        game.placeFish(y: 19, screenOffset: 72)
        game.placeFish(y: RunnerTuning.goldenFishY, screenOffset: 110, golden: true)
        game.pressSlide()
        advance(&game, seconds: 0.18)
        return game
    }

    private static func deadRun(seed: UInt64) -> (game: RunnerGame, best: Int) {
        var game = played(seed: seed, seconds: 8)
        game.releaseJump()
        game.releaseSlide()
        // Let any queued slide finish, then drop obstacles onto the cat. A
        // golden fish may have left a shield and a second of invulnerability,
        // so keep trying after the grace period rather than trusting one hit.
        advance(&game, seconds: 0.6)
        for _ in 0..<3 where game.phase == .running {
            game.placeObstacle(.branch, screenOffset: 4)
            advance(&game, seconds: 0.1)
            if game.phase == .running {
                advance(&game, seconds: 1.05)
            }
        }
        advance(&game, seconds: 0.55)
        return (game, max(game.score + 180, 500))
    }

    private static func obstacleSheet() -> Canvas {
        var game = RunnerGame(width: width, seed: 0x5EED_0006)
        game.start()
        game.placeObstacle(.rock, screenOffset: 80)
        game.placeObstacle(.stump, screenOffset: 130)
        game.placeObstacle(.thorn, screenOffset: 190)
        game.placeObstacle(.branch, screenOffset: 260)
        game.placeFish(y: 19, screenOffset: 100)
        game.placeFish(y: RunnerTuning.goldenFishY, screenOffset: 155, golden: true)
        game.placeFish(y: 19, screenOffset: 225)
        return RunnerRenderer.render(
            game: game,
            width: width,
            hour: 11.5,
            time: 0,
            best: 420
        )
    }

    // MARK: - Autopilot

    private static func played(seed: UInt64, seconds: Double) -> RunnerGame {
        var game = RunnerGame(width: width, seed: seed)
        game.start()
        var jumpHold = 0.0
        var slideHold = 0.0
        let step = 1.0 / 30.0

        for _ in 0..<Int(seconds / step) {
            jumpHold = max(0, jumpHold - step)
            slideHold = max(0, slideHold - step)
            if jumpHold <= 0 { game.releaseJump() }
            if slideHold <= 0 { game.releaseSlide() }

            let branch = nearestAerial(game)?.distance
            if let branch, branch < 30, branch > -12, slideHold <= 0 {
                game.pressSlide()
                slideHold = 0.65
            }

            if game.player.grounded,
               let ground = nearestGround(game),
               ground.distance < 44,
               ground.distance > -2,
               branch == nil || (branch ?? 999) > 55,
               jumpHold <= 0 {
                game.pressJump()
                // Long enough to clear a triple-rock cluster at the speeds
                // this demo reaches, without relying on a pixel-perfect start.
                jumpHold = 0.36
            }

            game.update(deltaTime: step)
            if game.phase != .running { break }
        }
        game.releaseJump()
        game.releaseSlide()
        return game
    }

    private static func nearestGround(_ game: RunnerGame) -> (distance: Double, right: Double)? {
        var best: (distance: Double, right: Double)?
        for obstacle in game.obstacles where !obstacle.broken && !obstacle.kind.isAerial {
            let x = game.screenX(of: obstacle)
            let right = x + Double(obstacle.size.width)
            guard right > game.catX - 6 else { continue }
            let distance = x - game.catX
            if best == nil || distance < best!.distance {
                best = (distance, right)
            }
        }
        return best
    }

    private static func nearestAerial(_ game: RunnerGame) -> (distance: Double, right: Double)? {
        var best: (distance: Double, right: Double)?
        for obstacle in game.obstacles where !obstacle.broken && obstacle.kind.isAerial {
            let x = game.screenX(of: obstacle)
            let right = x + Double(obstacle.size.width)
            guard right > game.catX - 10 else { continue }
            let distance = x - game.catX
            if best == nil || distance < best!.distance {
                best = (distance, right)
            }
        }
        return best
    }

    /// The prompts blink at 2 Hz. Documentation frames should catch them on,
    /// otherwise the only call to action looks disabled.
    private static func promptOn(_ time: Double) -> Double {
        Int(time * 2) % 2 == 0 ? time : time + 0.5
    }

    private static func advance(_ game: inout RunnerGame, seconds: Double) {
        let step = 1.0 / 30.0
        var remaining = seconds
        while remaining > 0 {
            let delta = min(step, remaining)
            game.update(deltaTime: delta)
            remaining -= delta
        }
    }

    // MARK: - Sheets

    private static func spriteSheet() -> Canvas {
        let poses: [(String, MochiRunnerPose, Double)] = [
            ("run 0", .run, 0),
            ("run 1", .run, 0.25),
            ("run 2", .run, 0.5),
            ("run 3", .run, 0.75),
            ("jump", .jump, 0),
            ("fall", .fall, 0),
            ("slide", .slide, 0),
            ("dead", .dead, 0),
        ]
        let cellWidth = 24
        let cellHeight = 26
        let gutter = 4
        var sheet = Canvas(
            width: gutter + poses.count * (cellWidth + gutter),
            height: cellHeight + gutter * 2,
            color: RGB(hex: 0x101820)
        )

        for (index, entry) in poses.enumerated() {
            var cell = Canvas(width: cellWidth, height: cellHeight)
            for y in 0..<17 {
                let t = Double(y) / 16
                cell.fill(
                    PixelRect(x: 0, y: y, width: cellWidth, height: 1),
                    color: RGB.lerp(RGB(hex: 0x5CA5D6), RGB(hex: 0xE9F2EE), t)
                )
            }
            cell.fill(PixelRect(x: 0, y: 17, width: cellWidth, height: 7), color: RGB(hex: 0x3F8A57))
            cell.fill(PixelRect(x: 0, y: 17, width: cellWidth, height: 1), color: RGB(hex: 0x5AA86A))

            let sprite = MochiRunnerSprite.render(entry.1, phase: entry.2)
            cell.blit(sprite, x: (cellWidth - MochiRunnerSprite.width) / 2, y: 4)
            PixelFont.draw(
                entry.0,
                into: &cell,
                x: (cellWidth - PixelFont.width(of: entry.0)) / 2,
                y: 20,
                scale: 1,
                color: RGB(hex: 0xF7EFE2)
            )
            sheet.blit(cell, x: gutter + index * (cellWidth + gutter), y: gutter)
        }
        return sheet
    }

    // MARK: - Files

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
        try data.write(to: url)
        print("wrote \(url.path)")
    }
}
