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

/// Presentation metadata for a scene. The renderer branches on the ID; this
/// value is what menus and captions need, so a new pack does not have to touch
/// AppKit code to become selectable.
public struct SceneStyle: Equatable, Sendable {
    public let scene: SceneID
    public let tagline: String
    public let accent: RGB
    /// The hour that shows the scene at its best in a menu preview.
    public let previewHour: Double

    public init(
        scene: SceneID,
        tagline: String,
        accent: RGB,
        previewHour: Double = 12
    ) {
        self.scene = scene
        self.tagline = tagline
        self.accent = accent
        self.previewHour = previewHour
    }

    public var displayName: String { scene.displayName }
    public var compactName: String { scene.compactName }
}

/// A scene plus the companion that lives in it. The pair is the unit that is
/// persisted, previewed, and switched together.
public struct WorldSelection: Codable, Equatable, Sendable {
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

    private enum CodingKeys: String, CodingKey {
        case scene
        case character
    }

    /// Unknown or removed packs decode to the default instead of failing the
    /// whole state file, since selection is cosmetic.
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let sceneID = try container.decodeIfPresent(String.self, forKey: .scene)
        let characterID = try container.decodeIfPresent(String.self, forKey: .character)
        self.init(sceneID: sceneID, characterID: characterID)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(scene.rawValue, forKey: .scene)
        try container.encode(character.rawValue, forKey: .character)
    }
}

public enum SceneCatalog {
    public static let all: [SceneID] = SceneID.allCases

    /// Human-facing metadata used by the menu and the switch caption. Keeping
    /// it here means a new pack is one catalogue entry plus a painter.
    public static func style(for scene: SceneID) -> SceneStyle {
        switch scene {
        case .cherryMeadow:
            SceneStyle(
                scene: .cherryMeadow,
                tagline: "Blossom, pond, and a bluebird on the fence",
                accent: RGB(hex: 0xF2A0B8),
                previewHour: 10.5
            )
        case .autumnHollow:
            SceneStyle(
                scene: .autumnHollow,
                tagline: "Maple gold, pumpkins, and a lit jack-o'-lantern",
                accent: RGB(hex: 0xE88B3A),
                previewHour: 17.8
            )
        case .snowfallPines:
            SceneStyle(
                scene: .snowfallPines,
                tagline: "Pine shadows, a frozen pond, and falling snow",
                accent: RGB(hex: 0xAFC7D8),
                previewHour: 20.8
            )
        case .seasideDusk:
            SceneStyle(
                scene: .seasideDusk,
                tagline: "Warm sand, rolling waves, and a lighthouse beam",
                accent: RGB(hex: 0x9FE0DA),
                previewHour: 18.7
            )
        }
    }

    /// Time-of-day palettes with a per-scene grade. The shared palette still
    /// does the heavy lifting, so dawn and dusk keep their warmth in every
    /// scene without each painter duplicating a clock.
    public static func palette(for scene: SceneID, hour: Double) -> Palette {
        let base = Palette.at(hour: hour)
        switch scene {
        case .cherryMeadow:
            return base

        case .autumnHollow:
            let day = 1 - base.nightness * 0.55
            return Palette(
                skyTop: base.skyTop.mixed(with: RGB(hex: 0x6B5A7A), amount: 0.18 * day),
                skyMid: base.skyMid.mixed(with: RGB(hex: 0xD99A58), amount: 0.24 * day),
                skyHorizon: base.skyHorizon.mixed(with: RGB(hex: 0xF6C77A), amount: 0.30 * day),
                hillFar: base.hillFar.mixed(with: RGB(hex: 0x9A6B35), amount: 0.55),
                hillNear: base.hillNear.mixed(with: RGB(hex: 0x6B4526), amount: 0.58),
                ground: base.ground.mixed(with: RGB(hex: 0x6B4A22), amount: 0.56),
                groundEdge: base.groundEdge.mixed(with: RGB(hex: 0x8A6130), amount: 0.56),
                grass: base.grass.mixed(with: RGB(hex: 0xD19A45), amount: 0.58),
                cloud: base.cloud.mixed(with: RGB(hex: 0xF0C99B), amount: 0.24 * day),
                nightness: base.nightness
            )

        case .snowfallPines:
            let snow = RGB(hex: 0xE8F1F5)
            let snowAmount = min(0.86, 0.74 + (1 - base.nightness) * 0.10)
            let moonlit = snow.mixed(with: RGB(hex: 0xB9CEDC), amount: base.nightness * 0.28)
            return Palette(
                skyTop: base.skyTop.mixed(with: RGB(hex: 0x7893AB), amount: 0.22 * (1 - base.nightness * 0.5)),
                skyMid: base.skyMid.mixed(with: RGB(hex: 0xAFC7D8), amount: 0.24 * (1 - base.nightness * 0.5)),
                skyHorizon: base.skyHorizon.mixed(with: RGB(hex: 0xE8F1F5), amount: 0.18),
                hillFar: base.hillFar.mixed(with: moonlit, amount: snowAmount),
                hillNear: base.hillNear.mixed(with: moonlit, amount: snowAmount - 0.06),
                ground: base.ground.mixed(with: moonlit, amount: snowAmount),
                groundEdge: base.groundEdge.mixed(with: moonlit, amount: snowAmount),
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
