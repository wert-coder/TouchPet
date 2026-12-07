import Foundation

/// The game's only persistence: a local high score in UserDefaults. There is
/// no account, no network, and no run history to clean up.
enum MochiRunStore {
    static var bestScore: Int {
        max(0, UserDefaults.standard.integer(forKey: MochiRunInfo.bestScoreKey))
    }

    static func save(bestScore: Int) {
        UserDefaults.standard.set(max(0, bestScore), forKey: MochiRunInfo.bestScoreKey)
    }

    static func resetBest() {
        UserDefaults.standard.removeObject(forKey: MochiRunInfo.bestScoreKey)
    }
}
