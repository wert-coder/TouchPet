// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "TouchPet",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "TouchPet", targets: ["TouchPet"]),
        .library(name: "TouchPetKit", targets: ["TouchPetKit"]),
    ],
    targets: [
        .target(
            name: "TouchPetKit",
            path: "Sources/TouchPetKit"
        ),
        .executableTarget(
            name: "TouchPet",
            dependencies: ["TouchPetKit"],
            path: "Sources/TouchPet"
        ),
        .testTarget(
            name: "TouchPetKitTests",
            dependencies: ["TouchPetKit"],
            path: "Tests/TouchPetKitTests"
        ),
    ],
    swiftLanguageModes: [.v5]
)
