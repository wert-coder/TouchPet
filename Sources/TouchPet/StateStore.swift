import Foundation
import os

/// What survives between launches. Kept deliberately small and local.
struct PetState: Codable, Equatable {
    var happiness: Double
    var totalPets: Int
    var lastSeen: Date

    static let fresh = PetState(happiness: 0.6, totalPets: 0, lastSeen: .distantPast)
}

/// Reads and writes `~/Library/Application Support/TouchPet/state.json`.
final class StateStore {
    private let logger = Logger(subsystem: TouchPetInfo.subsystem, category: "state")
    private let url: URL

    init() {
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true)
        let directory = support.appendingPathComponent("TouchPet", isDirectory: true)
        url = directory.appendingPathComponent("state.json")

        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        } catch {
            logger.error("Could not create state directory: \(error.localizedDescription)")
        }
    }

    func load() -> PetState? {
        guard let data = try? Data(contentsOf: url) else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        do {
            return try decoder.decode(PetState.self, from: data)
        } catch {
            logger.error("Could not decode state: \(error.localizedDescription)")
            return nil
        }
    }

    func save(_ state: PetState) {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        do {
            let data = try encoder.encode(state)
            try data.write(to: url, options: .atomic)
        } catch {
            logger.error("Could not save state: \(error.localizedDescription)")
        }
    }
}
