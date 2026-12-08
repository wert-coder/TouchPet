import Foundation

/// Constants shared by the game shell. The bundle identifier is intentionally
/// separate from TouchPet so the two apps can be installed side by side.
enum MochiRunInfo {
    static let name = "MochiRun"
    static let version = "0.1.2"
    static let bundleIdentifier = "io.github.wertcoder.mochirun"
    static let subsystem = "io.github.wertcoder.mochirun"
    static let bestScoreKey = "mochirun.bestScore"
}
