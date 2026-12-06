import Foundation

let arguments = Array(CommandLine.arguments.dropFirst())

if arguments.contains("--version") {
    print("TouchPet 0.1.0")
    exit(0)
}

if arguments.contains("--help") {
    print(
        """
        TouchPet — a pixel cat for the MacBook Pro Touch Bar.

        Usage:
          TouchPet                  Run the pet (menu bar app, no Dock icon).
          TouchPet --snapshot DIR   Render scene PNGs for documentation and QA.
          TouchPet --version        Print the version.
          TouchPet --help           Show this help.
        """
    )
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

// The AppKit shell lands in milestone M3.
print("TouchPet 0.1.0 — the Touch Bar stage arrives with milestone M3.")
