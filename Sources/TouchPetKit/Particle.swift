import Foundation

/// A short-lived decorative sprite: hearts while petting, Zzz while asleep.
public struct Particle: Equatable, Sendable {
    public enum Kind: Equatable, Sendable {
        case heart
        case zzz
        case dust
    }

    public let kind: Kind
    public var x: Double
    public var y: Double
    public var velocityX: Double
    public var velocityY: Double
    public var age: Double
    public let lifetime: Double
    public let phase: Double

    public init(
        kind: Kind,
        x: Double,
        y: Double,
        velocityX: Double = 0,
        velocityY: Double = -8,
        lifetime: Double = 1.6,
        phase: Double = 0
    ) {
        self.kind = kind
        self.x = x
        self.y = y
        self.velocityX = velocityX
        self.velocityY = velocityY
        self.age = 0
        self.lifetime = max(0.1, lifetime)
        self.phase = phase
    }

    public var isAlive: Bool { age < lifetime }
    public var progress: Double { min(1, age / lifetime) }

    public mutating func advance(by deltaTime: Double) {
        age += deltaTime
        x += velocityX * deltaTime + sin(age * 5 + phase) * 5 * deltaTime
        y += velocityY * deltaTime
    }
}
