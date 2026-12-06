import Foundation

let arguments = CommandLine.arguments.dropFirst()

if arguments.contains("--version") {
    print("TouchPet 0.1.0")
    exit(0)
}

if arguments.contains("--help") {
    print(
        """
        TouchPet — a pixel cat for the MacBook Pro Touch Bar.

        Usage:
          TouchPet              Run the pet (menu bar app, no Dock icon).
          TouchPet --snapshot   Render scene PNGs for documentation and QA.
          TouchPet --version    Print the version.
          TouchPet --help       Show this help.
        """
    )
    exit(0)
}

// The AppKit shell lands in milestone M3.
print("TouchPet 0.1.0 — run from TouchPet.app once the Touch Bar stage is wired up.")
