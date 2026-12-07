import AppKit
import Foundation

let arguments = Array(CommandLine.arguments.dropFirst())

if arguments.contains("--version") {
    print("TouchPet \(TouchPetInfo.version)")
    exit(0)
}

if arguments.contains("--help") {
    print(
        """
        TouchPet — a pixel cat for the MacBook Pro Touch Bar.

        Usage:
          TouchPet                  Run the pet (menu bar app, no Dock icon).
          TouchPet --snapshot DIR   Render scene PNGs for documentation and QA.
          TouchPet --icons DIR      Write AppIcon.iconset PNGs for iconutil.
          TouchPet --version        Print the version.
          TouchPet --help           Show this help.
        """
    )
    exit(0)
}

if let flagIndex = arguments.firstIndex(of: "--icons") {
    let path = arguments.indices.contains(flagIndex + 1)
        ? arguments[flagIndex + 1]
        : "build/AppIcon.iconset"
    do {
        try IconWriter.write(to: URL(fileURLWithPath: path))
    } catch {
        FileHandle.standardError.write(Data("Icon export failed: \(error)\n".utf8))
        exit(1)
    }
    exit(0)
}

if let flagIndex = arguments.firstIndex(of: "--snapshot") {
    let path = arguments.indices.contains(flagIndex + 1)
        ? arguments[flagIndex + 1]
        : "docs/media"
    do {
        try SnapshotRenderer.renderAll(to: URL(fileURLWithPath: path))
    } catch {
        FileHandle.standardError.write(Data("Snapshot failed: \(error)\n".utf8))
        exit(1)
    }
    exit(0)
}

let application = NSApplication.shared
let delegate = AppDelegate()
application.delegate = delegate
application.setActivationPolicy(.accessory)
application.run()
