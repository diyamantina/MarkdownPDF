import Foundation
import MarkdownPDFNamespace

public extension MarkdownPDF.Render.Options {
    struct Palette: Equatable, Sendable {
        public var base00: MarkdownPDF.Style.Color
        public var base01: MarkdownPDF.Style.Color
        public var base02: MarkdownPDF.Style.Color
        public var base03: MarkdownPDF.Style.Color
        public var base04: MarkdownPDF.Style.Color
        public var base05: MarkdownPDF.Style.Color
        public var base06: MarkdownPDF.Style.Color
        public var base07: MarkdownPDF.Style.Color
        public var base08: MarkdownPDF.Style.Color
        public var base09: MarkdownPDF.Style.Color
        public var base0A: MarkdownPDF.Style.Color
        public var base0B: MarkdownPDF.Style.Color
        public var base0C: MarkdownPDF.Style.Color
        public var base0D: MarkdownPDF.Style.Color
        public var base0E: MarkdownPDF.Style.Color
        public var base0F: MarkdownPDF.Style.Color

        public init(
            base00: MarkdownPDF.Style.Color,
            base01: MarkdownPDF.Style.Color,
            base02: MarkdownPDF.Style.Color,
            base03: MarkdownPDF.Style.Color,
            base04: MarkdownPDF.Style.Color,
            base05: MarkdownPDF.Style.Color,
            base06: MarkdownPDF.Style.Color,
            base07: MarkdownPDF.Style.Color,
            base08: MarkdownPDF.Style.Color,
            base09: MarkdownPDF.Style.Color,
            base0A: MarkdownPDF.Style.Color,
            base0B: MarkdownPDF.Style.Color,
            base0C: MarkdownPDF.Style.Color,
            base0D: MarkdownPDF.Style.Color,
            base0E: MarkdownPDF.Style.Color,
            base0F: MarkdownPDF.Style.Color,
        ) {
            self.base00 = base00
            self.base01 = base01
            self.base02 = base02
            self.base03 = base03
            self.base04 = base04
            self.base05 = base05
            self.base06 = base06
            self.base07 = base07
            self.base08 = base08
            self.base09 = base09
            self.base0A = base0A
            self.base0B = base0B
            self.base0C = base0C
            self.base0D = base0D
            self.base0E = base0E
            self.base0F = base0F
        }

        public var background: MarkdownPDF.Style.Color {
            base00
        }

        public var foreground: MarkdownPDF.Style.Color {
            base07
        }

        public var mutedForeground: MarkdownPDF.Style.Color {
            base04
        }

        public var border: MarkdownPDF.Style.Color {
            base03
        }

        public var surface: MarkdownPDF.Style.Color {
            base01
        }

        public var raisedSurface: MarkdownPDF.Style.Color {
            base02
        }

        public var link: MarkdownPDF.Style.Color {
            base0D
        }

        public var accents: [MarkdownPDF.Style.Color] {
            [base08, base09, base0A, base0B, base0C, base0D, base0E, base0F]
        }

        public static let `default` = Palette(
            base00: .white,
            base01: MarkdownPDF.Style.Color(red: 0.98, green: 0.985, blue: 0.99),
            base02: MarkdownPDF.Style.Color(red: 0.95, green: 0.95, blue: 0.95),
            base03: .gray,
            base04: .gray,
            base05: MarkdownPDF.Style.Color(red: 0.2, green: 0.2, blue: 0.2),
            base06: MarkdownPDF.Style.Color(red: 0.1, green: 0.1, blue: 0.1),
            base07: .black,
            base08: MarkdownPDF.Style.Color(red: 0.89, green: 0.10, blue: 0.11),
            base09: MarkdownPDF.Style.Color(red: 0.89, green: 0.47, blue: 0.20),
            base0A: MarkdownPDF.Style.Color(red: 0.74, green: 0.74, blue: 0.13),
            base0B: MarkdownPDF.Style.Color(red: 0.20, green: 0.63, blue: 0.17),
            base0C: MarkdownPDF.Style.Color(red: 0.11, green: 0.47, blue: 0.71),
            base0D: .link,
            base0E: MarkdownPDF.Style.Color(red: 0.58, green: 0.40, blue: 0.74),
            base0F: MarkdownPDF.Style.Color(red: 0.55, green: 0.34, blue: 0.29),
        )

        public static let dark = Palette(
            base00: MarkdownPDF.Style.Color(red: 0.08, green: 0.08, blue: 0.09),
            base01: MarkdownPDF.Style.Color(red: 0.13, green: 0.14, blue: 0.16),
            base02: MarkdownPDF.Style.Color(red: 0.18, green: 0.20, blue: 0.23),
            base03: MarkdownPDF.Style.Color(red: 0.35, green: 0.39, blue: 0.44),
            base04: MarkdownPDF.Style.Color(red: 0.72, green: 0.76, blue: 0.80),
            base05: MarkdownPDF.Style.Color(red: 0.84, green: 0.87, blue: 0.90),
            base06: MarkdownPDF.Style.Color(red: 0.90, green: 0.92, blue: 0.94),
            base07: MarkdownPDF.Style.Color(red: 0.96, green: 0.97, blue: 0.98),
            base08: MarkdownPDF.Style.Color(red: 1.00, green: 0.55, blue: 0.58),
            base09: MarkdownPDF.Style.Color(red: 1.00, green: 0.68, blue: 0.38),
            base0A: MarkdownPDF.Style.Color(red: 0.94, green: 0.82, blue: 0.42),
            base0B: MarkdownPDF.Style.Color(red: 0.53, green: 0.82, blue: 0.56),
            base0C: MarkdownPDF.Style.Color(red: 0.46, green: 0.82, blue: 0.86),
            base0D: MarkdownPDF.Style.Color(red: 0.54, green: 0.72, blue: 1.00),
            base0E: MarkdownPDF.Style.Color(red: 0.78, green: 0.64, blue: 1.00),
            base0F: MarkdownPDF.Style.Color(red: 0.82, green: 0.64, blue: 0.50),
        )

        public static let print = Palette(
            base00: .white,
            base01: MarkdownPDF.Style.Color(red: 0.98, green: 0.98, blue: 0.98),
            base02: MarkdownPDF.Style.Color(red: 0.94, green: 0.94, blue: 0.94),
            base03: MarkdownPDF.Style.Color(red: 0.42, green: 0.42, blue: 0.42),
            base04: MarkdownPDF.Style.Color(red: 0.30, green: 0.30, blue: 0.30),
            base05: MarkdownPDF.Style.Color(red: 0.18, green: 0.18, blue: 0.18),
            base06: MarkdownPDF.Style.Color(red: 0.08, green: 0.08, blue: 0.08),
            base07: .black,
            base08: MarkdownPDF.Style.Color(red: 0.12, green: 0.12, blue: 0.12),
            base09: MarkdownPDF.Style.Color(red: 0.18, green: 0.18, blue: 0.18),
            base0A: MarkdownPDF.Style.Color(red: 0.24, green: 0.24, blue: 0.24),
            base0B: MarkdownPDF.Style.Color(red: 0.30, green: 0.30, blue: 0.30),
            base0C: MarkdownPDF.Style.Color(red: 0.36, green: 0.36, blue: 0.36),
            base0D: MarkdownPDF.Style.Color(red: 0.12, green: 0.12, blue: 0.12),
            base0E: MarkdownPDF.Style.Color(red: 0.24, green: 0.24, blue: 0.24),
            base0F: MarkdownPDF.Style.Color(red: 0.18, green: 0.18, blue: 0.18),
        )
    }
}
