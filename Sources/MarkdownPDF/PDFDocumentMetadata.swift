import Foundation

struct PDFDocumentMetadata {
    var title: String?
    var author: String?
    var sourceURL: String?
    var subject: String?
    var keywords: String?
    var conformance: PDFOptions.Conformance = .none
    var documentStrings: PDFOptions.DocumentStrings = .winAnsi

    var isEmpty: Bool {
        cleanTitle == nil && cleanAuthor == nil && cleanSourceURL == nil && cleanSubject == nil && cleanKeywords == nil
            && !conformance.isEnabled
    }

    var infoDictionary: PDFSyntax.Dictionary {
        PDFSyntax.Dictionary(infoEntries)
    }

    var xmpDictionary: PDFSyntax.Dictionary {
        PDFSyntax.Dictionary([
            .init("Type", .pdfName("Metadata")),
            .init("Subtype", .pdfName("XML")),
        ])
    }

    var xmpData: Data {
        Data(xmpText.utf8)
    }

    private var infoEntries: [PDFSyntax.Dictionary.Entry] {
        var entries = [
            PDFSyntax.Dictionary.Entry("Producer", .pdfString(Self.producer)),
        ]
        if let cleanTitle {
            entries.insert(.init("Title", .pdfTextString(cleanTitle, as: documentStrings)), at: 0)
        }
        if let cleanAuthor {
            entries.insert(.init("Author", .pdfTextString(cleanAuthor, as: documentStrings)), at: cleanTitle == nil ? 0 : 1)
        }
        // The new entries come after Title, Author and Producer, so a document without them keeps the old bytes.
        if let cleanSubject {
            entries.append(.init("Subject", .pdfTextString(cleanSubject, as: documentStrings)))
        }
        if let cleanKeywords {
            entries.append(.init("Keywords", .pdfTextString(cleanKeywords, as: documentStrings)))
        }
        if let cleanSourceURL {
            entries.append(.init("Source", .pdfTextString(cleanSourceURL, as: documentStrings)))
        }
        return entries
    }

    private var xmpText: String {
        let titleXML = cleanTitle.map { title in
            """
            <dc:title><rdf:Alt><rdf:li xml:lang="x-default">\(title.xmlEscaped)</rdf:li></rdf:Alt></dc:title>
            """
        } ?? ""
        let authorXML = cleanAuthor.map { author in
            "<dc:creator><rdf:Seq><rdf:li>\(author.xmlEscaped)</rdf:li></rdf:Seq></dc:creator>"
        } ?? ""
        let subjectXML = cleanSubject.map { subject in
            "<dc:description><rdf:Alt><rdf:li xml:lang=\"x-default\">\(subject.xmlEscaped)</rdf:li></rdf:Alt></dc:description>"
        } ?? ""
        let sourceXML = cleanSourceURL.map { "<dc:source>\($0.xmlEscaped)</dc:source>" } ?? ""
        let keywordsXML = cleanKeywords.map { "<pdf:Keywords>\($0.xmlEscaped)</pdf:Keywords>" } ?? ""
        let pdfUAAttributes = conformance.isPDFUA1Enabled
            ? " xmlns:pdfuaid=\"http://www.aiim.org/pdfua/ns/id/\""
            : ""
        let pdfUAIdentifier = conformance.isPDFUA1Enabled
            ? "<pdfuaid:part>1</pdfuaid:part>"
            : ""
        let pdfAAttributes = conformance.isPDFA2AEnabled
            ? " xmlns:pdfaid=\"http://www.aiim.org/pdfa/ns/id/\""
            : ""
        let pdfAIdentifier = conformance.isPDFA2AEnabled
            ? """
            <pdfaid:part>2</pdfaid:part>
            <pdfaid:conformance>A</pdfaid:conformance>
            """
            : ""
        let pdfUAExtensionSchema = conformance.isPDFUA1Enabled && conformance.isPDFA2AEnabled
            ? Self.pdfUAExtensionSchema
            : ""

        return """
        <?xpacket begin="" id="W5M0MpCehiHzreSzNTczkc9d"?>
        <x:xmpmeta xmlns:x="adobe:ns:meta/">
        <rdf:RDF xmlns:rdf="http://www.w3.org/1999/02/22-rdf-syntax-ns#">
        <rdf:Description rdf:about="" xmlns:dc="http://purl.org/dc/elements/1.1/" xmlns:pdf="http://ns.adobe.com/pdf/1.3/"\(pdfUAAttributes)\(pdfAAttributes)>
        \(titleXML)\(authorXML)\(subjectXML)\(sourceXML)
        <pdf:Producer>\(Self.producer.xmlEscaped)</pdf:Producer>\(keywordsXML)
        \(pdfUAIdentifier)
        \(pdfAIdentifier)
        </rdf:Description>
        \(pdfUAExtensionSchema)
        </rdf:RDF>
        </x:xmpmeta>
        <?xpacket end="w"?>
        """
    }

    private var cleanTitle: String? {
        title?.trimmingCharacters(in: .whitespacesAndNewlines).emptyAsNil
    }

    private var cleanAuthor: String? {
        author?.trimmingCharacters(in: .whitespacesAndNewlines).emptyAsNil
    }

    private var cleanSourceURL: String? {
        sourceURL?.trimmingCharacters(in: .whitespacesAndNewlines).emptyAsNil
    }

    private var cleanSubject: String? {
        subject?.trimmingCharacters(in: .whitespacesAndNewlines).emptyAsNil
    }

    private var cleanKeywords: String? {
        keywords?.trimmingCharacters(in: .whitespacesAndNewlines).emptyAsNil
    }

    private static let producer = "MarkdownPDF"

    private static let pdfUAExtensionSchema = """
    <rdf:Description rdf:about="" xmlns:pdfaExtension="http://www.aiim.org/pdfa/ns/extension/" xmlns:pdfaSchema="http://www.aiim.org/pdfa/ns/schema#" xmlns:pdfaProperty="http://www.aiim.org/pdfa/ns/property#">
    <pdfaExtension:schemas>
    <rdf:Bag>
    <rdf:li rdf:parseType="Resource">
    <pdfaSchema:schema>PDF/UA Identification Schema</pdfaSchema:schema>
    <pdfaSchema:namespaceURI>http://www.aiim.org/pdfua/ns/id/</pdfaSchema:namespaceURI>
    <pdfaSchema:prefix>pdfuaid</pdfaSchema:prefix>
    <pdfaSchema:property>
    <rdf:Seq>
    <rdf:li rdf:parseType="Resource">
    <pdfaProperty:name>part</pdfaProperty:name>
    <pdfaProperty:valueType>Integer</pdfaProperty:valueType>
    <pdfaProperty:category>internal</pdfaProperty:category>
    <pdfaProperty:description>Part of ISO 14289</pdfaProperty:description>
    </rdf:li>
    </rdf:Seq>
    </pdfaSchema:property>
    </rdf:li>
    </rdf:Bag>
    </pdfaExtension:schemas>
    </rdf:Description>
    """
}

private extension Unicode.Scalar {
    var isXMLCharacter: Bool {
        switch value {
        case 0x9, 0xA, 0xD, 0x20 ... 0xD7FF, 0xE000 ... 0xFFFD, 0x10000 ... 0x10FFFF:
            true
        default:
            false
        }
    }
}

private extension String {
    var emptyAsNil: String? {
        isEmpty ? nil : self
    }

    /// The text as XML 1.0 character data: the characters XML does not allow are left out (not even a character reference can carry
    /// them), and the five markup characters are escaped. The allowed set is the `Char` production of XML 1.0, fifth edition, 2.2:
    /// U+0009, U+000A, U+000D, U+0020 to U+D7FF, U+E000 to U+FFFD, U+10000 to U+10FFFF.
    var xmlEscaped: String {
        String(String.UnicodeScalarView(unicodeScalars.filter(\.isXMLCharacter)))
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
            .replacingOccurrences(of: "\"", with: "&quot;")
            .replacingOccurrences(of: "'", with: "&apos;")
    }
}
