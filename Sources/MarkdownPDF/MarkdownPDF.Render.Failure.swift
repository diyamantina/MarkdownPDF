import Foundation
@_exported import MarkdownPDFNamespace

public extension MarkdownPDF.Render {
    /// Why a render stopped. Each case has a description and a suggestion of what to do.
    enum Failure: Error, Equatable, LocalizedError, Sendable {
        /// An image named by the source could not be read. The value is its path.
        case unreadableImage(String)
        /// An image is neither JPEG nor PNG. The value is its path.
        case unsupportedImage(String)
        /// An image has the form of a JPEG or PNG and its data is broken. The value is its path.
        case invalidImage(String)
        /// The page numbers of the contents or the index still changed after the last layout pass.
        case tableOfContentsDidNotConverge(maxPasses: Int)
        /// A conformance profile was asked for without a document title.
        case missingConformanceTitle(profile: String)
        /// A conformance profile was asked for and these font roles have no embedded face.
        case unembeddedBaseFontsForConformance(profile: String, fonts: [String])
        /// Math typesetting requires an OpenType MATH face and `font` is not one.
        case missingEmbeddedMathFont(font: String)
        /// Page numbers do not fit in the bottom margin. Both values are in points.
        case pageNumbersNeedBottomMargin(minimum: Double, actual: Double)
        /// The cover image could not be read. The value is its path.
        case coverImageUnreadable(String)
        /// The cover image is not a PNG or JPEG that can be decoded. The value says where it came from.
        case coverImageUnsupported(String)
        /// The colophon was given custom text with nothing in it.
        case colophonTextEmpty
        /// An index term has nothing between two of its pipes.
        case indexTermEmptyForm(term: String)
        /// The page holds characters that no embedded face draws, and ``MarkdownPDF/Render/Options/undrawnCharacters`` is `.fail`.
        case undrawnCharacters(MarkdownPDF.Render.Report)

        /// What went wrong, in a sentence.
        public var errorDescription: String? {
            switch self {
            case let .unreadableImage(path):
                "Could not read image at \(path)."
            case let .unsupportedImage(path):
                "Unsupported image format at \(path). Supported formats are JPEG and PNG."
            case let .invalidImage(path):
                "Invalid image data at \(path)."
            case let .tableOfContentsDidNotConverge(maxPasses):
                "Generated table of contents and index page numbers did not converge after \(maxPasses) layout passes."
            case let .missingConformanceTitle(profile):
                "\(profile) output requires a non-empty document title."
            case let .unembeddedBaseFontsForConformance(profile, fonts):
                "\(profile) output requires embedded font programs for every rendered font role. Missing roles: \(fonts.joined(separator: ", "))."
            case let .missingEmbeddedMathFont(font):
                "Math typesetting requires an embedded OpenType MATH font for \(font)."
            case let .pageNumbersNeedBottomMargin(minimum, actual):
                "Page numbers need a bottom margin of at least \(minimum) points, but the margin is \(actual)."
            case let .coverImageUnreadable(path):
                "Could not read the cover image at \(path)."
            case let .coverImageUnsupported(source):
                "The cover image (\(source)) is not a decodable PNG or JPEG."
            case .colophonTextEmpty:
                "The colophon is enabled with custom text that is empty."
            case let .indexTermEmptyForm(term):
                "The index term \"\(term)\" has an empty form between its pipes."
            case let .undrawnCharacters(report):
                Self.undrawnDescription(report)
            }
        }

        /// Advice for what the report holds, and for nothing else.
        private static func undrawnSuggestion(_ report: MarkdownPDF.Render.Report) -> String {
            var advice: [String] = []
            if !report.undrawn.isEmpty {
                advice.append("Ship the resource bundle MarkdownPDF_MarkdownPDF.bundle beside the executable, or give the faces in PDFOptions(embeddedFonts:).")
            }
            if !report.diagramNotes.isEmpty {
                advice.append("Correct the named lines of the diagram.")
            }
            let reasons = Set(report.lostNotes.map(\.reason))
            if reasons.contains(.labelIsTaken) {
                advice.append("Give the second note a label of its own, and the reference that belongs to it the same.")
            }
            if reasons.contains(.notReferenced) {
                advice.append("Refer to the note in the text, or take it out.")
            }
            return (advice + ["Or leave PDFOptions.undrawnCharacters at .report and read the list."]).joined(separator: " ")
        }

        private static func undrawnDescription(_ report: MarkdownPDF.Render.Report) -> String {
            let shown = report.undrawn.prefix(8).map { entry in
                "\(entry.text) (" + entry.codePoints.map { "U+" + String($0, radix: 16, uppercase: true) }.joined(separator: " ") + ")"
            }
            let more = report.undrawn.count > shown.count ? " and \(report.undrawn.count - shown.count) more" : ""
            let reasons = Set(report.undrawn.map(\.reason))
            var text = "\(report.undrawn.count) character(s) are not drawn from a face: \(shown.joined(separator: ", "))\(more)."
            if reasons.contains(.bundledFacesUnavailable) {
                text += " The bundled faces are unavailable: the resource bundle MarkdownPDF_MarkdownPDF.bundle is missing from the deployment."
            }
            if !report.diagramNotes.isEmpty {
                let notes = report.diagramNotes.prefix(8).map { "diagram \($0.diagram), line \($0.line): \($0.kind) `\($0.name)`" }
                let more = report.diagramNotes.count > notes.count ? " and \(report.diagramNotes.count - notes.count) more" : ""
                text = (report.undrawn.isEmpty ? "" : text + " ") + "\(report.diagramNotes.count) diagram note(s): \(notes.joined(separator: "; "))\(more)."
            }
            if !report.lostNotes.isEmpty {
                let notes = report.lostNotes.prefix(8).map(\.sentence)
                let more = report.lostNotes.count > notes.count ? " And \(report.lostNotes.count - notes.count) more." : ""
                text = (report.undrawn.isEmpty && report.diagramNotes.isEmpty ? "" : text + " ") + notes.joined(separator: " ") + more
            }
            return text
        }

        /// What to do about it.
        public var recoverySuggestion: String? {
            switch self {
            case .unreadableImage:
                "Confirm the image path is relative to the input document or pass the correct assetsBaseURL."
            case .unsupportedImage:
                "Use a local JPEG or PNG image supported by MarkdownPDF."
            case .invalidImage:
                "Replace the image with valid JPEG or PNG data."
            case .tableOfContentsDidNotConverge:
                "Reduce pagination churn around headings or render without a generated table of contents or index."
            case .missingConformanceTitle:
                "Pass PDFOptions(title:) when enabling the conformance profile."
            case .unembeddedBaseFontsForConformance:
                "Pass PDFOptions(embeddedFonts:) with font data for every Markdown role used by the document."
            case .pageNumbersNeedBottomMargin:
                "Increase PDFOptions.margins.bottom or disable page numbers."
            case .coverImageUnreadable:
                "Confirm the cover image path exists and is relative to the base URL given to PDFOptions.Cover, or pass the image bytes with ImageSource.data."
            case .coverImageUnsupported:
                "Use a valid PNG or JPEG file for the cover image."
            case .colophonTextEmpty:
                "Give PDFOptions.Colophon some Markdown text, or leave the text nil for the default colophon."
            case .indexTermEmptyForm:
                "Remove the stray pipe, or write a literal pipe as \\| inside a form."
            case let .undrawnCharacters(report):
                Self.undrawnSuggestion(report)
            case .missingEmbeddedMathFont:
                "Pass PDFOptions(embeddedFonts:) with TrueType math-font data that contains an OpenType MATH table, or use PDFOptions.MathTypesetting.enabled for fallback rendering."
            }
        }
    }
}
