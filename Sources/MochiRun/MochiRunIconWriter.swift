import Foundation
import MochiRunKit

/// Writes the PNG slots for `iconutil`, generated from the game's own sprite.
enum MochiRunIconWriter {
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
        for (name, canvas) in MochiRunIcon.iconset() {
            guard let data = canvas.pngData() else {
                throw IconError.cannotEncode(name)
            }
            try data.write(to: directory.appendingPathComponent(name))
        }
        print("wrote \(directory.path)")
    }
}
