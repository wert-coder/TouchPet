// swift-tools-version:6.0
import PackageDescription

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
            path: "Tests/TouchPetKitTests"
        ),
        .testTarget(
            name: "MochiRunKitTests",
            dependencies: ["MochiRunKit", "TouchPetKit"],
            path: "Tests/MochiRunKitTests"
        ),
    ],
    swiftLanguageModes: [.v5]
)
