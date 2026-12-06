import Foundation

/// Stable identifier for a scene. Raw values are what lands in state.json.
public enum SceneID: String, CaseIterable, Codable, Sendable, Identifiable {
    case cherryMeadow
    case autumnHollow
    case snowfallPines
    case seasideDusk

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .cherryMeadow: "Cherry Meadow"
        case .autumnHollow: "Autumn Hollow"
        case .snowfallPines: "Snowfall Pines"
        case .seasideDusk: "Seaside Dusk"
        }
    }

    public var compactName: String {
        switch self {
        case .cherryMeadow: "Cherry"
        case .autumnHollow: "Autumn"
        case .snowfallPines: "Snow"
        case .seasideDusk: "Seaside"
        }
    }
}

/// A scene plus the companion that lives in it. The pair is the unit that is
/// persisted, previewed, and switched together.
public struct WorldSelection: Equatable, Sendable {
    public var scene: SceneID
    public var character: PetID

    public static let `default` = WorldSelection(scene: .cherryMeadow, character: .mochi)

    public init(scene: SceneID = .cherryMeadow, character: PetID = .mochi) {
        self.scene = scene
        self.character = character
    }

    /// Backward-compatible decoding: old state files have no IDs, and unknown
    /// IDs fall back to the original Cherry Meadow + Mochi pair.
    public init(sceneID: String?, characterID: String?) {
        scene = sceneID.flatMap(SceneID.init(rawValue:)) ?? .cherryMeadow
        character = characterID.flatMap(PetID.init(rawValue:)) ?? .mochi
    }
}

public enum SceneCatalog {
    public static let all: [SceneID] = SceneID.allCases

    /// Time-of-day palettes with a per-scene grade. The base keyframes still do
    /// the heavy lifting, so dawn and dusk keep their warmth in every scene.
    public static func palette(for scene: SceneID, hour: Double) -> Palette {
        let base = Palette.at(hour: hour)
        switch scene {
        case .cherryMeadow:
            return base

        case .autumnHollow:
            let day = 1 - base.nightness * 0.55
            return Palette(
                skyTop: base.skyTop.mixed(with: RGB(hex: 0x6E4A36), amount: 0.10 * day),
                skyMid: base.skyMid.mixed(with: RGB(hex: 0xC9824A), amount: 0.12 * day),
                skyHorizon: base.skyHorizon.mixed(with: RGB(hex: 0xF2C27A), amount: 0.16 * day),
                hillFar: base.hillFar.mixed(with: RGB(hex: 0x8B663D), amount: 0.32),
                hillNear: base.hillNear.mixed(with: RGB(hex: 0x5C4329), amount: 0.36),
                ground: base.ground.mixed(with: RGB(hex: 0x4A3722), amount: 0.38),
                groundEdge: base.groundEdge.mixed(with: RGB(hex: 0x7A5730), amount: 0.38),
                grass: base.grass.mixed(with: RGB(hex: 0xB38747), amount: 0.34),
                cloud: base.cloud.mixed(with: RGB(hex: 0xF0C99B), amount: 0.16 * day),
                nightness: base.nightness
            )

        case .snowfallPines:
            let snow = RGB(hex: 0xE8F1F5)
            let snowAmount = 0.52 + (1 - base.nightness) * 0.26
            return Palette(
                skyTop: base.skyTop.mixed(with: RGB(hex: 0x7893AB), amount: 0.22 * (1 - base.nightness * 0.5)),
                skyMid: base.skyMid.mixed(with: RGB(hex: 0xAFC7D8), amount: 0.24 * (1 - base.nightness * 0.5)),
                skyHorizon: base.skyHorizon.mixed(with: RGB(hex: 0xE8F1F5), amount: 0.18),
                hillFar: base.hillFar.mixed(with: snow, amount: snowAmount),
                hillNear: base.hillNear.mixed(with: snow, amount: snowAmount - 0.08),
                ground: base.ground.mixed(with: snow, amount: snowAmount),
                groundEdge: base.groundEdge.mixed(with: snow, amount: snowAmount),
                grass: base.grass.mixed(with: RGB(hex: 0x7F9C88), amount: 0.34),
                cloud: base.cloud.mixed(with: RGB(hex: 0xF4FAFC), amount: 0.28),
                nightness: base.nightness
            )

        case .seasideDusk:
            let day = 1 - base.nightness * 0.5
            return Palette(
                skyTop: base.skyTop.mixed(with: RGB(hex: 0x1E6A7A), amount: 0.18 * day),
                skyMid: base.skyMid.mixed(with: RGB(hex: 0x5AA7A4), amount: 0.18 * day),
                skyHorizon: base.skyHorizon.mixed(with: RGB(hex: 0xF08A6A), amount: 0.16 * day),
                hillFar: base.hillFar.mixed(with: RGB(hex: 0x1E5F73), amount: 0.70),
                hillNear: base.hillNear.mixed(with: RGB(hex: 0x144A5E), amount: 0.72),
                ground: base.ground.mixed(with: RGB(hex: 0xD8B98A), amount: 0.76),
                groundEdge: base.groundEdge.mixed(with: RGB(hex: 0xC7A472), amount: 0.76),
                grass: base.grass.mixed(with: RGB(hex: 0x9FA86B), amount: 0.48),
                cloud: base.cloud.mixed(with: RGB(hex: 0xF4C9B0), amount: 0.18 * day),
                nightness: base.nightness
            )
        }
    }
}
