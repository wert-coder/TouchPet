import Foundation
import TouchPetKit
import os

/// What survives between launches. Kept deliberately small and local.
struct PetState: Codable, Equatable {
    var happiness: Double
    var totalPets: Int
    var lastSeen: Date
    var selection: WorldSelection

    static let fresh = PetState(
        happiness: 0.6,
        totalPets: 0,
        lastSeen: .distantPast,
        selection: .default
    )

    init(
        happiness: Double,
        totalPets: Int,
        lastSeen: Date,
        selection: WorldSelection = .default
    ) {
        self.happiness = happiness
        self.totalPets = totalPets
        self.lastSeen = lastSeen
        self.selection = selection
    }

    /// State files written before v0.2 have no selection; keep them working
    /// instead of resetting the cat's happiness.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        happiness = try container.decode(Double.self, forKey: .happiness)
        totalPets = try container.decode(Int.self, forKey: .totalPets)
        lastSeen = try container.decode(Date.self, forKey: .lastSeen)
        selection = try container.decodeIfPresent(WorldSelection.self, forKey: .selection)
            ?? .default
    }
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
