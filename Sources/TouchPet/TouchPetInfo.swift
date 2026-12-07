import Foundation

/// Constants shared by the app shell. Kept in one place so the bundle
/// identifier, log subsystem, and menu text cannot drift apart.
enum TouchPetInfo {
    static let name = "TouchPet"
    static let version = "0.3.0"
    static let bundleIdentifier = "io.github.wertcoder.touchpet"
    static let subsystem = "io.github.wertcoder.touchpet"
    static let escapeKeyDefaultsKey = "showEscapeKey"
}
