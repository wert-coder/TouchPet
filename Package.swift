// swift-tools-version:6.0
import Foundation
import PackageDescription

// Swift 6.4's build system randomly leaves the Swift Testing plugin path off
// when only the Command Line Tools are installed, failing `swift test` with
// "plugin for module 'TestingMacros' not found" (swiftlang/swift-build#1870,
// fixed in swift-build#1872 / Swift 6.5). Add the plugin path only when the
// manifest is evaluated by the Command Line Tools toolchain.
#if compiler(<6.5)
let usesCommandLineTools = Bundle(for: Package.self).bundlePath
    .hasPrefix("/Library/Developer/CommandLineTools/")
let testSwiftSettings: [SwiftSetting] = usesCommandLineTools ? [
    .unsafeFlags([
        "-plugin-path",
        "/Library/Developer/CommandLineTools/usr/lib/swift/host/plugins/testing",
    ]),
] : []
#else
let testSwiftSettings: [SwiftSetting] = []
#endif

let package = Package(
    name: "TouchPet",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "TouchPet", targets: ["TouchPet"]),
        .executable(name: "MochiRun", targets: ["MochiRun"]),
        .library(name: "TouchPetKit", targets: ["TouchPetKit"]),
        .library(name: "MochiRunKit", targets: ["MochiRunKit"]),
    ],
    targets: [
        .target(
            name: "TouchPetKit",
            path: "Sources/TouchPetKit"
        ),
        .target(
            name: "TouchBarSupport",
            path: "Sources/TouchBarSupport"
        ),
        .target(
            name: "MochiRunKit",
            dependencies: ["TouchPetKit"],
            path: "Sources/MochiRunKit"
        ),
        .executableTarget(
            name: "TouchPet",
            dependencies: ["TouchPetKit", "TouchBarSupport"],
            path: "Sources/TouchPet"
        ),
        .executableTarget(
            name: "MochiRun",
            dependencies: ["MochiRunKit", "TouchPetKit", "TouchBarSupport"],
            path: "Sources/MochiRun"
        ),
        .testTarget(
            name: "TouchPetKitTests",
            dependencies: ["TouchPetKit"],
            path: "Tests/TouchPetKitTests",
            swiftSettings: testSwiftSettings
        ),
        .testTarget(
            name: "MochiRunKitTests",
            dependencies: ["MochiRunKit", "TouchPetKit"],
            path: "Tests/MochiRunKitTests",
            swiftSettings: testSwiftSettings
        ),
    ],
    swiftLanguageModes: [.v5]
)
