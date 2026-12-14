import Foundation
import MarkdownPDFNamespace

public extension MarkdownPDF.Render.Options {
    /// Controls opt-in standards identification for generated PDFs.
    ///
    /// The default value is ``none`` and claims no conformance profile. PDF/UA-1
    /// and PDF/A-2a profiles automatically enable tagged PDF structure and
    /// require a non-empty document title before rendering. PDF/A-2a also emits
    /// an sRGB output intent, `pdfaid` XMP, and a deterministic trailer `/ID`.
    struct Conformance: Equatable, Sendable {
        /// Whether the file declares PDF/UA-1.
        public var isPDFUA1Enabled: Bool
        /// Whether the file declares PDF/A-2a.
        public var isPDFA2AEnabled: Bool

        /// The profiles to declare.
        public init(pdfUA1: Bool, pdfA2A: Bool = false) {
            isPDFUA1Enabled = pdfUA1
            isPDFA2AEnabled = pdfA2A
        }

        /// No profile is declared.
        public static let none = Conformance(pdfUA1: false, pdfA2A: false)
        /// PDF/UA-1, for accessibility.
        public static let pdfUA1 = Conformance(pdfUA1: true, pdfA2A: false)
        /// PDF/A-2a, for archiving.
        public static let pdfA2A = Conformance(pdfUA1: false, pdfA2A: true)
        /// Both profiles.
        public static let pdfUA1AndPDFA2A = Conformance(pdfUA1: true, pdfA2A: true)

        var isEnabled: Bool {
            isPDFUA1Enabled || isPDFA2AEnabled
        }

        var requiresTaggedPDF: Bool {
            isPDFUA1Enabled || isPDFA2AEnabled
        }

        var requiresDocumentTitle: Bool {
            isPDFUA1Enabled || isPDFA2AEnabled
        }

        var requiresOutputIntent: Bool {
            isPDFA2AEnabled
        }

        var requiresFileIdentifier: Bool {
            isPDFA2AEnabled
        }

        var displayName: String {
            switch (isPDFUA1Enabled, isPDFA2AEnabled) {
            case (true, true):
                "PDF/UA-1 + PDF/A-2a"
            case (true, false):
                "PDF/UA-1"
            case (false, true):
                "PDF/A-2a"
            case (false, false):
                "default PDF"
            }
        }
    }
}
