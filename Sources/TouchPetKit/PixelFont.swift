import Foundation

/// A deliberately tiny 3×5 bitmap font for labels on the Touch Bar.
public enum PixelFont {
    public static let glyphWidth = 3
    public static let glyphHeight = 5
    public static let letterSpacing = 1

    /// Total width in pixels for `text` at the given integer scale.
    public static func width(of text: String, scale: Int = 1) -> Int {
        let characters = text.count
        guard characters > 0 else { return 0 }
        let unscaled = characters * glyphWidth + (characters - 1) * letterSpacing
        return unscaled * max(1, scale)
    }

    public static func draw(
        _ text: String,
        into canvas: inout Canvas,
        x: Int,
        y: Int,
        scale: Int = 1,
        color: RGB
    ) {
        let scale = max(1, scale)
        var cursor = x
        for character in text.lowercased() {
            defer { cursor += (glyphWidth + letterSpacing) * scale }
            guard let glyph = glyphs[character] else { continue }
            for (row, line) in glyph.enumerated() {
                for (column, pixel) in line.enumerated() where pixel == "X" {
                    canvas.fill(
                        PixelRect(
                            x: cursor + column * scale,
                            y: y + row * scale,
                            width: scale,
                            height: scale
                        ),
                        color: color
                    )
                }
            }
        }
    }

    private static let glyphs: [Character: [String]] = [
        "c": [".XX", "X..", "X..", "X..", ".XX"],
        "e": [".X.", "X.X", "XXX", "X..", ".XX"],
        "s": [".XX", "X..", ".X.", "..X", "XX."],
        "z": ["XXX", "..X", ".X.", "X..", "XXX"],
    ]
}
