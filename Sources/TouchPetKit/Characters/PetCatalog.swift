import Foundation

/// Stable identifier for a companion. Raw values are what lands in state.json.
public enum PetID: String, CaseIterable, Codable, Sendable, Identifiable {
    case mochi
    case pip
    case miso
    case biscuit

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .mochi: "Mochi"
        case .pip: "Pip"
        case .miso: "Miso"
        case .biscuit: "Biscuit"
        }
    }
}

/// One companion's silhouette and coat. The shared `CatSprite` rig draws the
/// body; this type supplies the morphology hooks, exact coat colors, eyes, and
/// collar. A new cat is mostly data, a dog changes the tail and ear hooks.
public struct PetCharacter: Sendable, Equatable {
    public let id: PetID
    public let morphology: CatSprite.Morphology
    public let fur: RGB
    public let furDark: RGB
    public let stripe: RGB
    public let cream: RGB
    public let creamDim: RGB
    public let iris: RGB
    public let collar: RGB
    public let collarDark: RGB
    public let bell: RGB
    public let bellShine: RGB
    public let outline: RGB

    public var name: String { id.displayName }

    public init(
        id: PetID,
        morphology: CatSprite.Morphology,
        fur: RGB,
        furDark: RGB,
        stripe: RGB,
        cream: RGB,
        creamDim: RGB,
        iris: RGB,
        collar: RGB,
        collarDark: RGB,
        bell: RGB,
        bellShine: RGB,
        outline: RGB
    ) {
        self.id = id
        self.morphology = morphology
        self.fur = fur
        self.furDark = furDark
        self.stripe = stripe
        self.cream = cream
        self.creamDim = creamDim
        self.iris = iris
        self.collar = collar
        self.collarDark = collarDark
        self.bell = bell
        self.bellShine = bellShine
        self.outline = outline
    }
}

public enum PetCatalog {
    public static let all: [PetCharacter] = PetID.allCases.map(character(for:))

    public static func character(for id: PetID) -> PetCharacter {
        switch id {
        case .mochi:
            PetCharacter(
                id: .mochi,
                morphology: .cat,
                fur: RGB(hex: 0xE9944F),
                furDark: RGB(hex: 0xC9762F),
                stripe: RGB(hex: 0xB8611F),
                cream: RGB(hex: 0xF6E0BD),
                creamDim: RGB(hex: 0xD9BF98),
                iris: RGB(hex: 0x8EB56A),
                collar: RGB(hex: 0xB5373F),
                collarDark: RGB(hex: 0x8E2A31),
                bell: RGB(hex: 0xF2C14E),
                bellShine: RGB(hex: 0xFFE9A8),
                outline: RGB(hex: 0x2A1A12)
            )
        case .pip:
            PetCharacter(
                id: .pip,
                morphology: .sleek,
                fur: RGB(hex: 0x262A33),
                furDark: RGB(hex: 0x171A21),
                stripe: RGB(hex: 0x343A46),
                cream: RGB(hex: 0xF4F4F0),
                creamDim: RGB(hex: 0xD8DAD8),
                iris: RGB(hex: 0xE8B84A),
                collar: RGB(hex: 0x2E8C8C),
                collarDark: RGB(hex: 0x1F6668),
                bell: RGB(hex: 0xE8C15A),
                bellShine: RGB(hex: 0xFFF0B0),
                outline: RGB(hex: 0x0D0F14)
            )
        case .miso:
            PetCharacter(
                id: .miso,
                morphology: .fluffy,
                fur: RGB(hex: 0xF5EEE4),
                furDark: RGB(hex: 0xD9CDBE),
                stripe: RGB(hex: 0xE2874B),
                cream: RGB(hex: 0xFFFAF2),
                creamDim: RGB(hex: 0xEDE3D5),
                iris: RGB(hex: 0xA9BE6A),
                collar: RGB(hex: 0xE48AA4),
                collarDark: RGB(hex: 0xC26A85),
                bell: RGB(hex: 0xF2C14E),
                bellShine: RGB(hex: 0xFFE9A8),
                outline: RGB(hex: 0x3B2A22)
            )
        case .biscuit:
            PetCharacter(
                id: .biscuit,
                morphology: .dog,
                fur: RGB(hex: 0xD99B57),
                furDark: RGB(hex: 0xB4773D),
                stripe: RGB(hex: 0xF0C68E),
                cream: RGB(hex: 0xF7E7CB),
                creamDim: RGB(hex: 0xE2CEAE),
                iris: RGB(hex: 0x5A4630),
                collar: RGB(hex: 0xC84C3E),
                collarDark: RGB(hex: 0x963A30),
                bell: RGB(hex: 0xF2C14E),
                bellShine: RGB(hex: 0xFFE9A8),
                outline: RGB(hex: 0x3A2418)
            )
        }
    }

    public static func character(for rawValue: String?) -> PetCharacter {
        guard let rawValue, let id = PetID(rawValue: rawValue) else {
            return character(for: .mochi)
        }
        return character(for: id)
    }
}
