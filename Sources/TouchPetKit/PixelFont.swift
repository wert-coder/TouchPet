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
        "a": ["XXX", "..X", "XXX", "X.X", "XXX"],
        "b": ["X..", "XXX", "X.X", "X.X", "XXX"],
        "c": [".XX", "X..", "X..", "X..", ".XX"],
        "d": ["..X", "XXX", "X.X", "X.X", "XXX"],
        "e": [".X.", "X.X", "XXX", "X..", ".XX"],
        "f": [".XX", "X..", "XX.", "X..", "X.."],
        "g": ["XXX", "X.X", "XXX", "..X", "XXX"],
        "h": ["X..", "XXX", "X.X", "X.X", "X.X"],
        "i": [".X.", "...", ".X.", ".X.", ".X."],
        "j": ["..X", "...", "..X", "X.X", ".X."],
        "k": ["X..", "X.X", "XX.", "X.X", "X.X"],
        "l": [".X.", ".X.", ".X.", ".X.", ".XX"],
        "m": ["X.X", "XXX", "X.X", "X.X", "X.X"],
        "n": ["XX.", "X.X", "X.X", "X.X", "X.X"],
        "o": [".X.", "X.X", "X.X", "X.X", ".X."],
        "p": ["XXX", "X.X", "XXX", "X..", "X.."],
        "q": ["XXX", "X.X", "XXX", "..X", "..X"],
        "r": ["X.X", "XX.", "X..", "X..", "X.."],
        "s": [".XX", "X..", ".X.", "..X", "XX."],
        "t": [".X.", ".X.", "XXX", ".X.", ".XX"],
        "u": ["X.X", "X.X", "X.X", "X.X", "XXX"],
        "v": ["X.X", "X.X", "X.X", "X.X", ".X."],
        "w": ["X.X", "X.X", "X.X", "XXX", "X.X"],
        "x": ["X.X", "X.X", ".X.", "X.X", "X.X"],
        "y": ["X.X", "X.X", "XXX", "..X", "XXX"],
        "z": ["XXX", "..X", ".X.", "X..", "XXX"],
        "0": ["XXX", "X.X", "X.X", "X.X", "XXX"],
        "1": [".X.", "XX.", ".X.", ".X.", "XXX"],
        "2": ["XXX", "..X", "XXX", "X..", "XXX"],
        "3": ["XXX", "..X", ".XX", "..X", "XXX"],
        "4": ["X.X", "X.X", "XXX", "..X", "..X"],
        "5": ["XXX", "X..", "XXX", "..X", "XXX"],
        "6": ["XXX", "X..", "XXX", "X.X", "XXX"],
        "7": ["XXX", "..X", ".X.", ".X.", ".X."],
        "8": ["XXX", "X.X", "XXX", "X.X", "XXX"],
        "9": ["XXX", "X.X", "XXX", "..X", "XXX"],
        " ": ["...", "...", "...", "...", "..."],
        ".": ["...", "...", "...", "...", ".X."],
        ",": ["...", "...", "...", ".X.", "X.."],
        "·": ["...", "...", ".X.", "...", "..."],
        "-": ["...", "...", "XXX", "...", "..."],
        "'": [".X.", ".X.", "...", "...", "..."],
        "!": [".X.", ".X.", ".X.", "...", ".X."],
        "?": ["XXX", "..X", ".X.", "...", ".X."],
        ":": ["...", ".X.", "...", ".X.", "..."],
    ]
}
