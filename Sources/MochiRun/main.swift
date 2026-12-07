import AppKit
import Foundation

let arguments = Array(CommandLine.arguments.dropFirst())

if arguments.contains("--version") {
    print("MochiRun \(MochiRunInfo.version)")
    exit(0)
}

if arguments.contains("--help") {
    print(
        """
        MochiRun — Mochi's tiny endless runner for the MacBook Pro Touch Bar.

        Usage:
          MochiRun                  Run the game (menu bar app, no Dock icon).
          MochiRun --snapshot DIR   Render game PNGs for documentation and QA.
          MochiRun --icons DIR      Write MochiRun.iconset PNGs for iconutil.
          MochiRun --version        Print the version.
          MochiRun --help           Show this help.
        """
    )
    exit(0)
}

if let flagIndex = arguments.firstIndex(of: "--icons") {
    let path = arguments.indices.contains(flagIndex + 1)
        ? arguments[flagIndex + 1]
        : "build/MochiRun.iconset"
    do {
        try MochiRunIconWriter.write(to: URL(fileURLWithPath: path))
    } catch {
        FileHandle.standardError.write(Data("Icon export failed: \(error)\n".utf8))
        exit(1)
    }
    exit(0)
}

if let flagIndex = arguments.firstIndex(of: "--snapshot") {
    let path = arguments.indices.contains(flagIndex + 1)
        ? arguments[flagIndex + 1]
        : "docs/media/mochirun"
    do {
        try MochiRunSnapshotRenderer.renderAll(to: URL(fileURLWithPath: path))
    } catch {
        FileHandle.standardError.write(Data("Snapshot failed: \(error)\n".utf8))
        exit(1)
    }
    exit(0)
}

let application = NSApplication.shared
let delegate = MochiRunAppDelegate()
application.delegate = delegate
application.setActivationPolicy(.accessory)
application.run()
