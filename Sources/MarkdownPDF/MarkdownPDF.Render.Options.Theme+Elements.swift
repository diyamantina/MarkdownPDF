import Foundation

extension MarkdownPDF.Render.Options.Theme {
    static func defaultElements(palette: MarkdownPDF.Render.Options.Palette) -> [MarkdownPDF.Render.Options.ElementRole: MarkdownPDF.Render.Options.ElementStyle] {
        baseElements(
            palette: palette,
            bodyColor: .black,
            mutedColor: .gray,
            linkColor: .link,
            codeBackground: MarkdownPDF.Style.Color(red: 0.95, green: 0.95, blue: 0.95),
            tableHeaderBackground: MarkdownPDF.Style.Color(red: 0.93, green: 0.93, blue: 0.93),
            tableBorder: .gray,
        )
    }

    static func darkElements(palette: MarkdownPDF.Render.Options.Palette) -> [MarkdownPDF.Render.Options.ElementRole: MarkdownPDF.Render.Options.ElementStyle] {
        baseElements(
            palette: palette,
            bodyColor: palette.foreground,
            mutedColor: palette.mutedForeground,
            linkColor: palette.link,
            codeBackground: palette.surface,
            tableHeaderBackground: palette.raisedSurface,
            tableBorder: palette.border,
        )
    }

    static func printElements(palette: MarkdownPDF.Render.Options.Palette) -> [MarkdownPDF.Render.Options.ElementRole: MarkdownPDF.Render.Options.ElementStyle] {
        baseElements(
            palette: palette,
            bodyColor: palette.foreground,
            mutedColor: palette.mutedForeground,
            linkColor: palette.link,
            codeBackground: palette.raisedSurface,
            tableHeaderBackground: palette.raisedSurface,
            tableBorder: palette.border,
        )
    }

    static func baseElements(
        palette _: MarkdownPDF.Render.Options.Palette,
        bodyColor: MarkdownPDF.Style.Color,
        mutedColor: MarkdownPDF.Style.Color,
        linkColor: MarkdownPDF.Style.Color,
        codeBackground: MarkdownPDF.Style.Color,
        tableHeaderBackground: MarkdownPDF.Style.Color,
        tableBorder: MarkdownPDF.Style.Color,
    ) -> [MarkdownPDF.Render.Options.ElementRole: MarkdownPDF.Render.Options.ElementStyle] {
        [
            .body: MarkdownPDF.Render.Options.ElementStyle(
                fontRole: .regular,
                color: bodyColor,
            ),
            .paragraph: MarkdownPDF.Render.Options.ElementStyle(
                fontRole: .regular,
                lineHeightMultiplier: 1.24,
                color: bodyColor,
                spacingAfterMultiplier: 6.0 / 11.0,
            ),
            .heading1: MarkdownPDF.Render.Options.ElementStyle(
                fontRole: .bold,
                sizeMultiplier: 2.0,
                lineHeightMultiplier: 1.25,
                color: bodyColor,
                spacingBeforeMultiplier: 1.4,
                spacingAfterMultiplier: 0.5,
            ),
            .heading2: MarkdownPDF.Render.Options.ElementStyle(
                fontRole: .bold,
                sizeMultiplier: 1.55,
                lineHeightMultiplier: 1.25,
                color: bodyColor,
                spacingBeforeMultiplier: 1.8,
                spacingAfterMultiplier: 0.5,
            ),
            .heading3: MarkdownPDF.Render.Options.ElementStyle(
                fontRole: .bold,
                sizeMultiplier: 1.3,
                lineHeightMultiplier: 1.25,
                color: bodyColor,
                spacingBeforeMultiplier: 1.45,
                spacingAfterMultiplier: 0.5,
            ),
            .heading4: MarkdownPDF.Render.Options.ElementStyle(
                fontRole: .bold,
                sizeMultiplier: 1.1,
                lineHeightMultiplier: 1.25,
                color: bodyColor,
                spacingBeforeMultiplier: 0.95,
                spacingAfterMultiplier: 0.5,
            ),
            .heading5: MarkdownPDF.Render.Options.ElementStyle(
                fontRole: .bold,
                sizeMultiplier: 1.1,
                lineHeightMultiplier: 1.25,
                color: bodyColor,
                spacingBeforeMultiplier: 0.5,
                spacingAfterMultiplier: 0.5,
            ),
            .heading6: MarkdownPDF.Render.Options.ElementStyle(
                fontRole: .bold,
                sizeMultiplier: 1.1,
                lineHeightMultiplier: 1.25,
                color: bodyColor,
                spacingBeforeMultiplier: 0.5,
                spacingAfterMultiplier: 0.5,
            ),
            .blockQuote: MarkdownPDF.Render.Options.ElementStyle(
                fontRole: .regular,
                color: bodyColor,
                spacingBeforeMultiplier: 0.45,
                spacingAfterMultiplier: 0.55,
            ),
            .list: MarkdownPDF.Render.Options.ElementStyle(
                fontRole: .regular,
                lineHeightMultiplier: 1.15,
                color: bodyColor,
                spacingAfterMultiplier: 3.0 / 11.0,
            ),
            .listMarker: MarkdownPDF.Render.Options.ElementStyle(
                fontRole: .regular,
                color: bodyColor,
            ),
            .link: MarkdownPDF.Render.Options.ElementStyle(
                fontRole: .regular,
                color: linkColor,
                underline: true,
            ),
            .inlineCode: MarkdownPDF.Render.Options.ElementStyle(
                fontRole: .monospaced,
                sizeMultiplier: 0.95,
                color: bodyColor,
            ),
            .inlineMath: MarkdownPDF.Render.Options.ElementStyle(
                fontRole: .regular,
                color: bodyColor,
            ),
            .displayMath: MarkdownPDF.Render.Options.ElementStyle(
                fontRole: .regular,
                sizeMultiplier: 1.08,
                lineHeightMultiplier: 1.35,
                color: bodyColor,
                spacingBeforeMultiplier: 0.45,
                spacingAfterMultiplier: 0.55,
            ),
            .codeBlock: MarkdownPDF.Render.Options.ElementStyle(
                fontRole: .monospaced,
                sizeMultiplier: 0.9,
                lineHeightMultiplier: 1.4,
                color: bodyColor,
                backgroundColor: codeBackground,
                spacingAfterMultiplier: 0.75,
            ),
            .tableHeader: MarkdownPDF.Render.Options.ElementStyle(
                fontRole: .bold,
                sizeMultiplier: 0.9,
                lineHeightMultiplier: 1.35,
                color: bodyColor,
                backgroundColor: tableHeaderBackground,
                borderColor: tableBorder,
            ),
            .tableCell: MarkdownPDF.Render.Options.ElementStyle(
                fontRole: .regular,
                sizeMultiplier: 0.9,
                lineHeightMultiplier: 1.35,
                color: bodyColor,
                borderColor: tableBorder,
            ),
            .thematicBreak: MarkdownPDF.Render.Options.ElementStyle(
                fontRole: .regular,
                color: mutedColor,
                borderColor: tableBorder,
            ),
            .footnote: MarkdownPDF.Render.Options.ElementStyle(
                fontRole: .regular,
                sizeMultiplier: 0.86,
                lineHeightMultiplier: 1.32,
                color: bodyColor,
                borderColor: mutedColor,
                spacingAfterMultiplier: 0.35,
            ),
            .html: MarkdownPDF.Render.Options.ElementStyle(
                fontRole: .monospaced,
                sizeMultiplier: 0.9,
                lineHeightMultiplier: 1.35,
                color: mutedColor,
                spacingAfterMultiplier: 9.0 / 11.0,
            ),
            .imagePlaceholder: MarkdownPDF.Render.Options.ElementStyle(
                fontRole: .italic,
                color: mutedColor,
            ),
        ]
    }
}
