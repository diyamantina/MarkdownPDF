import Foundation

struct PDFDocumentWriter {
    var pageSize: MarkdownPDF.Render.Options.PageSize
    var fontSet: MarkdownPDF.Render.Options.FontSet
    var pages: [PDFPageCanvas]
    var images: [PDFImage]
    var title: String?
    var author: String?
    var sourceURL: String?
    var subject: String?
    var keywords: String?
    var streamCompression: MarkdownPDF.Render.Options.StreamCompression = .disabled
    var taggedContent: PDFTaggedContent?
    var conformance: MarkdownPDF.Render.Options.Conformance = .none
    var documentStrings: MarkdownPDF.Render.Options.DocumentStrings = .winAnsi

    func data() throws -> Data {
        var builder = Builder(streamCompression: streamCompression)
        let catalogRef = builder.reserve()
        let pagesRef = builder.reserve()

        let usedFonts = StandardFont.allCases.filter { font in
            pages.contains { $0.resourceUsage.usesFont(font) }
        }
        let fontResources = Dictionary(uniqueKeysWithValues: usedFonts.map { font in
            let fontObject = PDFFontObject(font: font, fontSet: fontSet)
            return (
                font,
                PDFPageResources.Entry(name: fontObject.resourceName, objectRef: builder.addFont(fontObject)),
            )
        })
        let embeddedFontUsages = try Self.mergedEmbeddedFontUsages(from: pages)
        try validateConformance(usedFonts: usedFonts)
        let embeddedFontResources = try Dictionary(uniqueKeysWithValues: embeddedFontUsages.map { usage in
            try (
                usage.resource.resourceName,
                builder.addEmbeddedFont(usage),
            )
        })

        let usedImageNames = Set(pages.flatMap(\.resourceUsage.usedImageXObjectNames))
        let imageResources = Dictionary(uniqueKeysWithValues: images.filter { usedImageNames.contains($0.name) }.map { image in
            let imageXObject = PDFImageXObject(image: image)
            return (
                imageXObject.resourceName,
                imageXObject.resource(objectRef: builder.addImage(imageXObject)),
            )
        })

        // One graphics state object for each fill alpha any page selects (a translucent layer of a colour emoji): `/ca` for fills, `/CA` for strokes.
        let usedAlphas = Set(pages.flatMap(\.resourceUsage.usedFillAlphas))
        var alphaStates: [Int: PDFPageResources.Entry] = [:]
        for alpha in usedAlphas.sorted() {
            let opacity = PDFSyntax.Value.number(Double(alpha) / 255)
            let ref = builder.addDictionary(PDFSyntax.Dictionary([
                .init("Type", .name(PDFSyntax.Name("ExtGState"))),
                .init("ca", opacity),
                .init("CA", opacity),
            ]))
            alphaStates[alpha] = PDFPageResources.Entry(name: PDFPageResourceUsage.fillAlphaResourceName(alpha), objectRef: ref)
        }

        func resources(for page: PDFPageCanvas) -> PDFPageResources {
            let pageFonts = page.resourceUsage.usedFonts.compactMap { font in
                fontResources[font]
            }
            let pageEmbeddedFonts = page.resourceUsage.usedEmbeddedFonts.compactMap { usage in
                embeddedFontResources[usage.resource.resourceName]
            }
            let pageXObjects = images.compactMap { image in
                page.resourceUsage.usesImageXObject(named: image.name) ? imageResources[image.name] : nil
            }
            let pageAlphaStates = page.resourceUsage.usedFillAlphas.compactMap { alphaStates[$0] }
            return PDFPageResources(fonts: pageFonts + pageEmbeddedFonts, imageXObjects: pageXObjects, extGStates: pageAlphaStates)
        }

        let knownDestinationNames = Set(pages.flatMap { page in
            page.headingDestinations.map(\.name) + page.namedDestinations.map(\.name)
        })
        var pageRefs: [PDFSyntax.Reference] = []
        var pageAnnotationRefs: [[PDFSyntax.Reference]] = []
        for page in pages {
            let contentData = Data(page.commands.utf8)
            let contentRef = builder.addPageContentStream(contentData)
            let pageIndex = pageRefs.count
            let annotationRefs = page.linkAnnotations.enumerated().map { index, annotation in
                builder.addLinkAnnotation(
                    annotation,
                    knownDestinations: knownDestinationNames,
                    structParent: taggedContent?.annotationKeys[PDFTaggedContent.AnnotationRef(pageIndex: pageIndex, index: index)],
                )
            }
            pageAnnotationRefs.append(annotationRefs)

            let pageRef = builder.addDictionary(
                PDFPageDictionary(
                    parent: pagesRef,
                    mediaBox: pageSize,
                    resources: resources(for: page).pdfDictionary,
                    contents: contentRef,
                    annotations: annotationRefs,
                    structParents: taggedContent?.structParents(for: pageRefs.count),
                ).pdfDictionary,
                style: .multiline,
            )
            pageRefs.append(pageRef)
        }

        let resolvedHeadingDestinations = pages.enumerated().flatMap { index, page in
            page.headingDestinations.map { destination in
                PDFNamedDestinations.ResolvedDestination(
                    destination: destination,
                    page: pageRefs[index],
                )
            }
        }
        let resolvedNamedDestinations = pages.enumerated().flatMap { index, page in
            page.namedDestinations.map { destination in
                PDFNamedDestinations.ResolvedDestination(
                    destination: destination,
                    page: pageRefs[index],
                )
            }
        }
        let resolvedDestinations = resolvedHeadingDestinations + resolvedNamedDestinations
        let outlineRef = builder.addOutline(
            destinations: resolvedHeadingDestinations.filter(\.destination.inOutline),
            documentStrings: documentStrings,
        )
        let names = resolvedDestinations.isEmpty
            ? nil
            : PDFNamedDestinations(destinations: resolvedDestinations).pdfDictionary
        let metadata = PDFDocumentMetadata(
            title: title,
            author: author,
            sourceURL: sourceURL,
            subject: subject,
            keywords: keywords,
            conformance: conformance,
            documentStrings: documentStrings,
        )
        let metadataRefs = metadata.isEmpty ? nil : builder.addMetadata(metadata)
        let outputIntent = conformance.requiresOutputIntent
            ? PDFOutputIntent(
                destinationOutputProfile: builder.addSRGBOutputProfile(),
                outputConditionIdentifier: PDFSRGBICCProfile.outputConditionIdentifier,
            )
            : nil
        let taggedRefs = taggedContent.map {
            builder.addTaggedContent(
                $0,
                pageReferences: pageRefs,
                annotationReferences: pageAnnotationRefs,
                documentStrings: documentStrings,
            )
        }

        builder.set(
            pagesRef,
            .dictionary(PDFDocumentPageTree(kids: pageRefs).pdfDictionary),
        )
        builder.set(
            catalogRef,
            .dictionary(
                PDFDocumentCatalog(
                    pages: pagesRef,
                    outlines: outlineRef,
                    names: names,
                    metadata: metadataRefs?.xmp,
                    outputIntents: outputIntent.map { [$0] } ?? [],
                    structTreeRoot: taggedRefs?.structTreeRoot,
                    language: taggedContent?.language,
                    marked: taggedContent != nil,
                    displayDocumentTitle: title?.isEmpty == false || taggedContent != nil || conformance.requiresDocumentTitle,
                ).pdfDictionary,
            ),
        )

        return builder.build(root: catalogRef, info: metadataRefs?.info, fileID: fileIdentifier)
    }

    private func validateConformance(usedFonts: [StandardFont]) throws {
        guard conformance.isEnabled, !usedFonts.isEmpty else {
            return
        }

        throw MarkdownPDF.Render.Failure.unembeddedBaseFontsForConformance(
            profile: conformance.displayName,
            fonts: usedFonts.map { $0.baseName(in: fontSet) },
        )
    }

    private var fileIdentifier: (original: PDFSyntax.HexString, modified: PDFSyntax.HexString)? {
        guard conformance.requiresFileIdentifier else {
            return nil
        }

        let identifier = PDFSyntax.HexString(bytes: Array("MarkdownPDF-PDFA".utf8))
        return (original: identifier, modified: identifier)
    }

    private static func mergedEmbeddedFontUsages(from pages: [PDFPageCanvas]) throws -> [PDFEmbeddedFontUsage] {
        var usagesByResourceName: [String: PDFEmbeddedFontUsage] = [:]
        for page in pages {
            for usage in page.resourceUsage.usedEmbeddedFonts {
                if var existing = usagesByResourceName[usage.resource.resourceName] {
                    guard existing.resource == usage.resource else {
                        throw PDFEmbeddedFontError.conflictingFontResource(resourceName: usage.resource.resourceName)
                    }
                    try existing.append(usage)
                    usagesByResourceName[usage.resource.resourceName] = existing
                } else {
                    usagesByResourceName[usage.resource.resourceName] = usage
                }
            }
        }
        return usagesByResourceName.keys.sorted().compactMap { usagesByResourceName[$0] }
    }

    private struct Builder {
        var streamCompression: MarkdownPDF.Render.Options.StreamCompression
        private var registry = PDFObjectRegistry()
        private var nextSubsetTagValue: UInt32 = 0

        init(streamCompression: MarkdownPDF.Render.Options.StreamCompression) {
            self.streamCompression = streamCompression
        }

        mutating func reserve() -> PDFSyntax.Reference {
            registry.reserve()
        }

        mutating func set(_ ref: PDFSyntax.Reference, _ value: PDFSyntax.Value) {
            set(ref, Data(value.serialized.utf8))
        }

        mutating func set(_ ref: PDFSyntax.Reference, _ value: Data) {
            registry.set(ref, body: value)
        }

        mutating func addDictionary(
            _ dictionary: PDFSyntax.Dictionary,
            style: PDFSyntax.Dictionary.Style = .inline,
        ) -> PDFSyntax.Reference {
            addData(Data(dictionary.serialized(style: style).utf8))
        }

        mutating func addFont(_ fontObject: PDFFontObject) -> PDFSyntax.Reference {
            let descriptorRef = fontObject.fontDescriptor.map { descriptor in
                addDictionary(descriptor.pdfDictionary)
            }
            return addDictionary(fontObject.pdfDictionary(fontDescriptor: descriptorRef))
        }

        mutating func addEmbeddedFont(_ usage: PDFEmbeddedFontUsage) throws -> PDFPageResources.Entry {
            let resource = usage.resource
            let widths = try cidFontWidths(for: usage)
            // Dispatch on outline type. An OpenType/CFF font (`metadata.cff != nil`)
            // takes the FontFile3 / CIDFontType0 path and subsets a CID-keyed
            // program when supported. A TrueType (`glyf`) font takes the FontFile2 /
            // CIDFontType2 subsetting path.
            let descendant = if resource.metadata.cff != nil {
                try addCFFDescendantFont(usage: usage, resource: resource, widths: widths)
            } else {
                try addGlyfDescendantFont(usage: usage, resource: resource, widths: widths)
            }
            // A resource whose every drawn glyph is .notdef (all scalars missing
            // from its cmap, tolerated by the notdef fallback) has no recoverable
            // character to map, so it carries no `/ToUnicode`. Building the CMap
            // unconditionally would trap on the empty-mappings precondition.
            let toUnicodeRef = usage.toUnicodeMappings.isEmpty
                ? nil
                : addData(
                    PDFToUnicodeCMap(
                        name: "\(resource.baseName)-ToUnicode",
                        mappings: usage.toUnicodeMappings,
                    ).pdfStream.serialized,
                )
            let fontRef = addDictionary(
                PDFType0FontObject(
                    resourceName: resource.resourceName,
                    baseName: descendant.baseName,
                    descendantFont: descendant.reference,
                    toUnicodeMap: toUnicodeRef,
                ).pdfDictionary,
            )
            return PDFPageResources.Entry(name: resource.resourceName, objectRef: fontRef)
        }

        mutating func addCIDToGIDMap(
            _ cidToGIDMap: TrueTypeFontSubsetter.CIDToGIDMap,
        ) -> PDFCIDFontType2Object.CIDToGIDMap {
            switch cidToGIDMap {
            case .identity:
                .identity
            case let .stream(data):
                .stream(addStream(dictionary: PDFSyntax.Dictionary(), data: data))
            }
        }

        /// Emits the FontFile2 / CIDFontType2 descendant for a TrueType (`glyf`) font:
        /// subset the glyphs, wrap the subset sfnt as FontFile2, and map CIDs to the
        /// compacted glyph ids with a CIDToGIDMap. Unchanged from the original path.
        private mutating func addGlyfDescendantFont(
            usage: PDFEmbeddedFontUsage,
            resource: PDFEmbeddedFontResource,
            widths: PDFCIDFontWidths,
        ) throws -> EmbeddedDescendantFont {
            let subsetBaseName = nextSubsetBaseName(resource.baseName)
            let subset = try TrueTypeFontSubsetter(
                data: resource.fontProgram,
                metadata: resource.metadata,
            ).subset(
                glyphs: usage.glyphs,
                postScriptName: subsetBaseName,
            )
            let fontFileRef = addData(PDFFontFile2Stream(
                fontProgram: subset.fontProgram,
                streamCompression: streamCompression,
            ).pdfStream.serialized)
            let descriptorRef = addDictionary(
                embeddedFontDescriptor(
                    resource,
                    fontName: subsetBaseName,
                    fontFile: .trueType(fontFileRef),
                ).pdfDictionary,
            )
            let cidToGIDMap = addCIDToGIDMap(subset.cidToGIDMap)
            return EmbeddedDescendantFont(
                reference: addDictionary(PDFCIDFontType2Object(
                    baseName: subsetBaseName,
                    fontDescriptor: descriptorRef,
                    widths: widths,
                    cidToGIDMap: cidToGIDMap,
                ).pdfDictionary),
                baseName: subsetBaseName,
            )
        }

        /// Emits the FontFile3 / CIDFontType0 descendant for an OpenType/CFF font. The
        /// whole `CFF ` program is embedded verbatim (no charstring subsetting yet, a
        /// tracked optimization); glyph selection is the CFF's own responsibility, so
        /// there is no CIDToGIDMap. A CID-keyed CFF is tagged `CIDFontType0C`; a
        /// name-keyed CFF goes out as an `OpenType` sfnt (reconstructed to a single
        /// face first if it came from a collection).
        private mutating func addCFFDescendantFont(
            usage: PDFEmbeddedFontUsage,
            resource: PDFEmbeddedFontResource,
            widths: PDFCIDFontWidths,
        ) throws -> EmbeddedDescendantFont {
            guard let cff = resource.metadata.cff,
                  let record = resource.metadata.table(named: "CFF ")
            else {
                throw PDFEmbeddedFontError.missingCFFTable(resourceName: resource.resourceName)
            }
            let program = resource.fontProgram
            let start = Int(record.offset)
            let end = start + Int(record.length)
            guard start >= 0, end <= program.count, start <= end else {
                throw PDFEmbeddedFontError.missingCFFTable(resourceName: resource.resourceName)
            }
            // A CID-keyed CFF is embedded as its bare `CFF ` table (CIDFontType0C):
            // the viewer maps CID to glyph through the CFF's own charset. A name-keyed
            // (non-CID) CFF is not a valid CIDFontType0C program, so it goes out as an
            // OpenType program (the CID is used directly as the glyph index): a
            // single-face source is embedded whole, and a face inside a collection is
            // rebuilt into a standalone single-face sfnt first. Emitting the bare CFF
            // as `Type1C` under a `CIDFontType0` descendant would be a composite/simple
            // mismatch that fails PDF/A and PDF/UA, so it is never done.
            let isCollection = program.starts(with: [0x74, 0x74, 0x63, 0x66]) // 'ttcf'
            let fontFile: PDFFontFile3Stream
            let emittedBaseName: String
            if cff.isCIDKeyed {
                // Subset the CID-keyed `CFF ` to the glyphs the document uses; the subset
                // keeps each glyph's CID (its charset is rebuilt for the compacted ids), so
                // the PDF's CID addressing is unchanged. A font the subsetter cannot rewrite
                // falls back to the whole program: larger, but always correct.
                let wholeCFF = program.subdata(in: (program.startIndex + start) ..< (program.startIndex + end))
                let subsetBaseName = nextSubsetBaseName(resource.baseName)
                let subsetCFF = Self.subsetCFF(
                    wholeCFF,
                    usage: usage,
                    postScriptName: subsetBaseName,
                )
                fontFile = PDFFontFile3Stream(
                    fontProgram: subsetCFF ?? wholeCFF,
                    subtype: .cidFontType0C,
                    streamCompression: streamCompression,
                )
                emittedBaseName = subsetCFF == nil
                    ? resource.baseName
                    : subsetBaseName
            } else if !isCollection {
                fontFile = PDFFontFile3Stream(fontProgram: program, subtype: .openType, streamCompression: streamCompression)
                emittedBaseName = resource.baseName
            } else {
                fontFile = try PDFFontFile3Stream(
                    fontProgram: SingleFaceSFNTAssembler.assemble(
                        program: program,
                        scalerType: resource.metadata.scalerType,
                        tables: resource.metadata.tables,
                    ),
                    subtype: .openType,
                    streamCompression: streamCompression,
                )
                emittedBaseName = resource.baseName
            }
            let fontFileRef = addData(fontFile.pdfStream.serialized)
            let descriptorRef = addDictionary(
                embeddedFontDescriptor(
                    resource,
                    fontName: emittedBaseName,
                    fontFile: .fontFile3(fontFileRef),
                ).pdfDictionary,
            )
            return EmbeddedDescendantFont(
                reference: addDictionary(PDFCIDFontType0Object(
                    baseName: emittedBaseName,
                    fontDescriptor: descriptorRef,
                    widths: widths,
                ).pdfDictionary),
                baseName: emittedBaseName,
            )
        }

        /// PDF 1.7 section 9.6.4 requires every subset font name to begin with
        /// six uppercase letters and a plus sign, with a distinct tag for each
        /// subset in one file. Embedded usages arrive in stable resource order,
        /// so this document-local sequence is deterministic.
        private mutating func nextSubsetBaseName(_ baseName: String) -> String {
            var value = nextSubsetTagValue
            nextSubsetTagValue &+= 1
            var tagBytes = [UInt8](repeating: 0x41, count: 6)
            for index in tagBytes.indices.reversed() {
                tagBytes[index] = 0x41 + UInt8(value % 26)
                value /= 26
            }
            return "\(String(decoding: tagBytes, as: UTF8.self))+\(baseName)"
        }

        /// The CID-keyed `CFF ` program subset to the glyphs `usage` draws, or nil when the
        /// font cannot be parsed or subset (the caller then embeds the whole program). The
        /// subset preserves each glyph's CID, so no PDF-side glyph remapping is needed.
        private static func subsetCFF(
            _ wholeCFF: Data,
            usage: PDFEmbeddedFontUsage,
            postScriptName: String,
        ) -> Data? {
            guard let program = try? CFFFontProgram(bytes: [UInt8](wholeCFF)), program.isCIDKeyed else {
                return nil
            }
            let usedGlyphIDs = Set(usage.glyphs.map { Int($0.glyphID) })
            guard let subset = try? CFFSubsetter.subset(
                program: program,
                usedGlyphIDs: usedGlyphIDs,
                postScriptName: postScriptName,
            ) else {
                return nil
            }
            return Data(subset)
        }

        mutating func addStream(dictionary: PDFSyntax.Dictionary, data: Data) -> PDFSyntax.Reference {
            addData(PDFSyntax.Stream(dictionary: dictionary, data: data).serialized)
        }

        mutating func addPageContentStream(_ data: Data) -> PDFSyntax.Reference {
            addData(PDFStreamEncoder.stream(
                dictionary: PDFSyntax.Dictionary(),
                data: data,
                compression: streamCompression,
            ).serialized)
        }

        mutating func addImage(_ image: PDFImageXObject) -> PDFSyntax.Reference {
            let softMaskRef = image.softMaskStream.map { addData($0.serialized) }
            return addData(image.pdfStream(softMaskRef: softMaskRef).serialized)
        }

        mutating func addMetadata(_ metadata: PDFDocumentMetadata) -> (info: PDFSyntax.Reference, xmp: PDFSyntax.Reference) {
            (
                info: addDictionary(metadata.infoDictionary),
                xmp: addStream(dictionary: metadata.xmpDictionary, data: metadata.xmpData),
            )
        }

        mutating func addSRGBOutputProfile() -> PDFSyntax.Reference {
            addStream(dictionary: PDFSRGBICCProfile.streamDictionary, data: PDFSRGBICCProfile.data)
        }

        mutating func addTaggedContent(
            _ taggedContent: PDFTaggedContent,
            pageReferences: [PDFSyntax.Reference],
            annotationReferences: [[PDFSyntax.Reference]],
            documentStrings: MarkdownPDF.Render.Options.DocumentStrings,
        ) -> (structTreeRoot: PDFSyntax.Reference, parentTree: PDFSyntax.Reference) {
            let structTreeRoot = reserve()
            let parentTree = reserve()
            let elementReferences = taggedContent.elements.map { _ in reserve() }
            let graph = PDFTaggedContentObjectGraph(
                taggedContent: taggedContent,
                structTreeRoot: structTreeRoot,
                parentTree: parentTree,
                elementReferences: elementReferences,
                pageReferences: pageReferences,
                annotationReferences: annotationReferences,
                documentStrings: documentStrings,
            )

            set(structTreeRoot, .dictionary(graph.structTreeRootDictionary))
            set(parentTree, .dictionary(graph.parentTreeDictionary))
            for element in taggedContent.elements {
                set(elementReferences[element.id], .dictionary(graph.elementDictionary(for: element)))
            }

            return (structTreeRoot: structTreeRoot, parentTree: parentTree)
        }

        mutating func addOutline(
            destinations: [PDFNamedDestinations.ResolvedDestination],
            documentStrings: MarkdownPDF.Render.Options.DocumentStrings,
        ) -> PDFSyntax.Reference? {
            guard !destinations.isEmpty else {
                return nil
            }

            let root = reserve()
            let itemReferences = destinations.map { _ in reserve() }
            let objects = PDFDocumentOutline(destinations: destinations, documentStrings: documentStrings).outlineObjects(
                root: root,
                itemReferences: itemReferences,
            )
            for object in objects {
                setDictionary(object.dictionary, for: object.reference)
            }

            return root
        }

        mutating func addLinkAnnotation(
            _ annotation: PDFLinkAnnotation,
            knownDestinations: Set<String>,
            structParent: Int? = nil,
        ) -> PDFSyntax.Reference {
            let minX = annotation.x
            let minY = annotation.y
            let maxX = annotation.x + annotation.width
            let maxY = annotation.y + annotation.height
            var entries: [PDFSyntax.Dictionary.Entry] = [
                .init("Type", .pdfName("Annot")),
                .init("Subtype", .pdfName("Link")),
                .init(
                    "Rect",
                    .pdfArray([
                        .number(minX),
                        .number(minY),
                        .number(maxX),
                        .number(maxY),
                    ]),
                ),
                .init(
                    "Border",
                    .pdfArray([
                        .int(0),
                        .int(0),
                        .int(0),
                    ]),
                ),
            ]
            if !annotation.quadPoints.isEmpty {
                entries.append(.init("QuadPoints", .pdfArray(annotation.quadPoints.map { .number($0) })))
            }
            switch annotation.target {
            case let .uri(uri):
                entries.append(uriAction(uri))
            case let .destination(destination, fallbackURI):
                if knownDestinations.contains(destination) {
                    entries.append(.init("Dest", .pdfString(destination)))
                } else {
                    entries.append(uriAction(fallbackURI))
                }
            }
            if let structParent {
                entries.append(.init("StructParent", .int(structParent)))
            }

            return addDictionary(
                PDFSyntax.Dictionary(entries),
                style: .multiline,
            )
        }

        private func uriAction(_ uri: String) -> PDFSyntax.Dictionary.Entry {
            PDFSyntax.Dictionary.Entry(
                "A",
                .pdfDictionary([
                    .init("S", .pdfName("URI")),
                    .init("URI", .pdfString(uri)),
                ]),
            )
        }

        func build(
            root: PDFSyntax.Reference,
            info: PDFSyntax.Reference?,
            fileID: (original: PDFSyntax.HexString, modified: PDFSyntax.HexString)? = nil,
        ) -> Data {
            registry.serializedFile(root: root, info: info, fileID: fileID)
        }

        private mutating func setDictionary(_ dictionary: PDFSyntax.Dictionary, for ref: PDFSyntax.Reference) {
            set(ref, Data(dictionary.serialized(style: .multiline).utf8))
        }

        private mutating func addData(_ data: Data) -> PDFSyntax.Reference {
            registry.add(data)
        }

        private func embeddedFontDescriptor(
            _ resource: PDFEmbeddedFontResource,
            fontName: String,
            fontFile: PDFFontDescriptor.EmbeddedFontFile,
        ) -> PDFFontDescriptor {
            let metadata = resource.metadata
            let boundingBox = metadata.head.boundingBox
            // FontDescriptor metrics (FontBBox, Ascent, Descent, CapHeight) are
            // in 1000-unit glyph space, but the font tables store them in
            // `unitsPerEm` space. Scale on emission so viewers derive correct
            // glyph heights and line boxes; otherwise fonts with
            // `unitsPerEm != 1000` (DejaVu, Liberation use 2048) report inflated
            // line heights and collide vertically. See #194.
            let unitsPerEm = Double(metadata.head.unitsPerEm)
            func scaled(_ value: some BinaryInteger) -> Int {
                Int((Double(value) * 1000.0 / unitsPerEm).rounded())
            }
            return PDFFontDescriptor(
                fontName: fontName,
                flags: 32,
                fontBoundingBox: [
                    scaled(boundingBox.xMin),
                    scaled(boundingBox.yMin),
                    scaled(boundingBox.xMax),
                    scaled(boundingBox.yMax),
                ],
                italicAngle: Int(metadata.post.italicAngle.rounded()),
                ascent: scaled(metadata.hhea.ascender),
                descent: scaled(metadata.hhea.descender),
                capHeight: scaled(metadata.hhea.ascender),
                stemV: 80,
                embeddedFontFile: fontFile,
            )
        }

        private struct EmbeddedDescendantFont {
            var reference: PDFSyntax.Reference
            var baseName: String
        }

        private func cidFontWidths(for usage: PDFEmbeddedFontUsage) throws -> PDFCIDFontWidths {
            var widthsByCID: [UInt16: UInt16] = [:]
            for glyph in usage.glyphs {
                if let existing = widthsByCID[glyph.cid] {
                    guard existing == glyph.advanceWidth else {
                        throw PDFEmbeddedFontError.conflictingCIDWidth(
                            cid: glyph.cid,
                            existing: existing,
                            duplicate: glyph.advanceWidth,
                        )
                    }
                } else {
                    widthsByCID[glyph.cid] = glyph.advanceWidth
                }
            }
            guard !widthsByCID.isEmpty else {
                throw PDFEmbeddedFontError.emptyGlyphSet(resourceName: usage.resource.resourceName)
            }
            // CID `/W` values are in 1000-unit glyph space, but `advanceWidth` is in
            // the font's `unitsPerEm` space. Scale on emission so viewers (which
            // advance glyphs from `/W`) agree with the renderer's measured layout.
            // Fonts with `unitsPerEm != 1000` (DejaVu, Liberation use 2048) garble
            // text without this scaling. See #194.
            let unitsPerEm = Double(usage.resource.metadata.head.unitsPerEm)
            let segments = widthsByCID.keys.sorted().compactMap { cid -> PDFCIDFontWidths.Segment? in
                guard let advance = widthsByCID[cid] else {
                    return nil
                }
                let scaled = Int((Double(advance) * 1000.0 / unitsPerEm).rounded())
                return .array(startCID: Int(cid), widths: [scaled])
            }
            return PDFCIDFontWidths(segments: segments)
        }
    }
}
