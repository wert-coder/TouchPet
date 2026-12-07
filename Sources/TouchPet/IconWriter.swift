import Foundation
import TouchPetKit

/// Writes the PNG slots for `iconutil`, keeping the app icon generated from
/// the same `Logo` master as the README image.
enum IconWriter {
    enum IconError: Error, CustomStringConvertible {
        case cannotEncode(String)

        var description: String {
            switch self {
            case .cannotEncode(let name): return "Could not encode icon \(name)"
            }
        }
    }

    static func write(to directory: URL) throws {
        try FileManager.default.createDirectory(
            at: directory,
            withIntermediateDirectories: true
        )
        for (name, canvas) in Logo.iconset() {
            guard let data = canvas.pngData() else {
                throw IconError.cannotEncode(name)
            }
            try data.write(to: directory.appendingPathComponent(name))
        }
        print("wrote \(directory.path)")
    }
}
