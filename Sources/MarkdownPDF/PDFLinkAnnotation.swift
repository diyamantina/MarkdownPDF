import Foundation

struct PDFLinkAnnotation {
    enum Target: Equatable {
        case uri(String)
        case destination(name: String, fallbackURI: String)
    }

    var x: Double
    var y: Double
    var width: Double
    var height: Double
    var target: Target
    /// The regions the link is active in, eight numbers for each quadrilateral (ISO 32000-1, Table 173), when the link spans more than
    /// one: the lines of a wrapped link in a tagged document. Empty when the rectangle is the one region. The rectangle bounds them all.
    var quadPoints: [Double] = []

    /// This annotation's rectangle as the quadrilateral the specification asks for: counterclockwise, the bottom edge first.
    var rectangleQuadPoints: [Double] {
        [x, y, x + width, y, x + width, y + height, x, y + height]
    }

    init(
        x: Double,
        y: Double,
        width: Double,
        height: Double,
        destination: String,
    ) {
        self.x = x
        self.y = y
        self.width = width
        self.height = height
        if let name = destination.internalDestinationName {
            target = .destination(name: name, fallbackURI: destination.percentEncodingNonASCII)
        } else {
            // A URI action is 7-bit ASCII: the address is written percent-encoded, the text on the page is not touched.
            target = .uri(destination.pdfURI.percentEncodingNonASCII)
        }
    }
}

private extension String {
    var internalDestinationName: String? {
        guard hasPrefix("#"), count > 1 else {
            return nil
        }

        return PDFHeadingDestinationName.linkTargetName(for: String(dropFirst()))
    }

    var pdfURI: String {
        if contains("://") || hasPrefix("mailto:") || hasPrefix("/") || hasPrefix(".") {
            return self
        }

        if contains("@"), !contains("/") {
            return "mailto:\(self)"
        }

        return self
    }

    /// The address as 7-bit ASCII, which a URI action requires (ISO 32000-1, 12.6.4.7): every character outside ASCII becomes the
    /// percent-encoded bytes of its UTF-8 form (`%C3%A9` for the letter e with an acute accent). ASCII characters, including a `%` that
    /// already starts an escape, are left as they are, so an address that is already encoded is not encoded twice.
    var percentEncodingNonASCII: String {
        guard contains(where: { !$0.isASCII }) else {
            return self
        }

        var encoded = ""
        for scalar in unicodeScalars {
            if scalar.isASCII {
                encoded.unicodeScalars.append(scalar)
            } else {
                for byte in String(scalar).utf8 {
                    encoded += "%" + (byte < 16 ? "0" : "") + String(byte, radix: 16, uppercase: true)
                }
            }
        }
        return encoded
    }
}
