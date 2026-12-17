import Foundation
import MarkdownPDF
import Testing

#if canImport(MarkdownPDFMac)
    import MarkdownPDFMac
#endif

@Suite("Fixtures")
struct FixtureTests {
    @Test("Public fixtures are anonymized")
    func publicFixturesAreAnonymized() throws {
        let forbiddenIdentifiers = [
            "Mihaela",
            "Mihaljevic",
            "Mihaljević",
            "mihaelamj",
            "aleahim",
            "diyamantina",
            "+385",
            "Zagreb",
            "Croatia",
            "Maurer",
            "Bundesdruckerei",
            "Code Weaver",
            "Everliv",
            "iOLAP",
            "iRobot",
            "Zumiez",
            "Cherishing",
            "Budtz",
            "Birch",
            "Wheels Up",
            "Masinerija",
            "Purch",
            "Undabot",
            "Cupertino",
            "iRelay",
            "OpenAPIDoctor",
            "ExtremePackaging",
            "OpenAPILoggingMiddleware",
            "CVBuilder",
            "iOSKonf",
            "NSSpain",
            "Skopje",
            "Logrono",
            "Logroño",
        ]

        for fixtureName in publicFixtureNames {
            let fixture = try fixture(named: fixtureName)
            for identifier in forbiddenIdentifiers {
                #expect(!fixture.localizedCaseInsensitiveContains(identifier))
            }
        }
    }

    @Test("Renders demo CV fixture")
    func rendersDemoCVFixture() throws {
        let fixture = try demoCVFixture()
        let data = try MarkdownPDF.Render.Engine().render(markdown: fixture)
        let text = String(decoding: data, as: UTF8.self)

        #expect(text.hasPrefix("%PDF-1.4"))
        #expect(text.contains("/BaseFont /Helvetica"))
        #expect(text.contains("/Type /Page"))
        #expect(text.contains("xref"))
    }

    @Test("Renders article-grade fixtures with valid PDF structure")
    func rendersArticleGradeFixtures() throws {
        for fixtureName in articleGradeFixtureNames {
            let data = try renderArticleFixture(named: fixtureName)
            let inspector = PDFInspector(data)

            #expect(inspector.text.hasPrefix("%PDF-1.4"))
            if fixtureName == "crazy-markdown-torture.md" {
                #expect(inspector.text.contains("/FontFile2"))
                #expect(inspector.text.contains("/ToUnicode"))
            } else {
                #expect(inspector.text.contains("/BaseFont /Helvetica"))
                #expect(!inspector.text.contains("/FontFile"))
            }
            #expect(inspector.pageCount >= expectedMinimumPageCount(for: fixtureName))
            #expect(inspector.hasValidXrefOffsets())
            #expect(inspector.streamLengthsMatch())
            #expect(
                inspector.canonicalStructureIssues().isEmpty,
                "Canonical PDF structure failed for \(fixtureName):\n\(inspector.canonicalStructureReport())",
            )

            PDFValidation.expectSoundStructure(data, name: fixtureName)

            let document = try MarkdownPDF.Inspect.Reader(data: data)
            #expect(document.version == "1.4", "Unexpected PDF version for \(fixtureName): \(document.version)")
            #expect(document.pageCount == inspector.pageCount, "The reader and the inspector count different pages for \(fixtureName)")
            #expect(
                document.text.contains(expectedTextFragment(for: fixtureName)),
                "Unexpected text for \(fixtureName):\n\(document.text)",
            )
            PDFValidation.expectFirstPageHasContent(document, name: fixtureName)
        }
    }

    /// The last step of four fixture tests: an outside rasterizer drew the first
    /// page to a PNG, and the image had to have a size.
    @Test(
        "The first page of a fixture rasterizes to an image",
        .disabled("not verified: needs a rasterizer inside MarkdownPDF, see Docs/NOT-VERIFIED.md"),
        arguments: ["article-grade fixtures", "WWDC large stress fixture", "external fixtures", "manuscript fixtures"],
    )
    func firstPageRasterizes(_ group: String) {
        PDFValidation.notVerified("the raster of the first page of the \(group)")
    }

    @Test("Article stress fixture covers ToC, images, fallback, raw HTML, and Mermaid")
    func articleStressFixtureCoversPortableArticleFeatures() throws {
        let data = try renderArticleFixture(named: "article-grade-stress.md")
        let inspector = PDFInspector(data)
        let extractedText = try PDFValidation.text(data)

        #expect(inspector.pageCount >= 6)
        #expect(inspector.linkAnnotationCount >= 2)
        #expect(inspector.text.contains("/Names << /Dests"))
        #expect(inspector.text.contains("/Subtype /Image"))
        #expect(imageXObjectCount(in: inspector.text) == 1)
        #expect(imageDrawOperatorCount(in: inspector.text) == 1)
        #expect(inspector.text.contains("/Width 96"))
        #expect(inspector.text.contains("/Height 48"))
        #expect(inspector.text.contains("/FlateDecode"))
        #expect(extractedText.contains("Table of Contents"))
        #expect(extractedText.contains("[Remote image: Remote measurement plot]"))
        #expect(extractedText.contains("Raw HTML fallback"))
        #expect(extractedText.contains("Markdown source"))
        #expect(extractedText.contains("Open tool witnesses"))
        #expect(!extractedText.contains("Unsupported Mermaid diagram:"))
        #expect(!extractedText.contains("flowchart TD"))
    }

    @Test("Hard Markdown fixture covers dense portable Markdown features")
    func hardMarkdownFixtureCoversDensePortableMarkdownFeatures() throws {
        let data = try renderArticleFixture(named: "hard-markdown-corpus.md")
        let inspector = PDFInspector(data)
        let extractedText = try PDFValidation.text(data)
        let normalizedText = normalizedExtractedText(extractedText)

        #expect(inspector.pageCount >= 8)
        #expect(inspector.linkAnnotationCount >= 4)
        #expect(inspector.text.contains("/Names << /Dests"))
        #expect(inspector.text.contains("/Subtype /Image"))
        #expect(imageXObjectCount(in: inspector.text) == 1)
        #expect(imageDrawOperatorCount(in: inspector.text) == 2)
        #expect(inspector.text.contains("/Width 96"))
        #expect(inspector.text.contains("/Height 48"))
        #expect(inspector.text.contains("/FlateDecode"))
        #expect(extractedText.contains("Table of Contents"))
        #expect(normalizedText.contains("Portable Hard Markdown Corpus"))
        #expect(normalizedText.contains("Raw HTML fallback for the hard corpus"))
        #expect(extractedText.contains("[Remote image: Remote hard corpus figure]"))
        #expect(normalizedText.contains("Hard input"))
        #expect(normalizedText.contains("Open tools"))
        #expect(!extractedText.contains("Unsupported Mermaid diagram:"))
        #expect(normalizedText.contains("Hard corpus chart"))
        #expect(normalizedText.contains("Hard Fixture Exit Marker"))
        #expect(!extractedText.contains("Source[Hard input]"))
    }

    @Test("Crazy Markdown fixture covers adversarial manuscript features")
    func crazyMarkdownFixtureCoversAdversarialManuscriptFeatures() throws {
        let data = try renderArticleFixture(named: "crazy-markdown-torture.md")
        let inspector = PDFInspector(data)
        let extractedText = try PDFValidation.text(data)
        let normalizedText = normalizedExtractedText(extractedText)

        #expect(inspector.pageCount >= 6)
        #expect(inspector.linkAnnotationCount >= 3)
        #expect(inspector.text.contains("/Names << /Dests"))
        #expect(inspector.internalLinkDestinationNames.contains("3-wide-operations-table"))
        #expect(inspector.internalLinkDestinationNames.contains("closing-marker"))
        #expect(inspector.text.contains("/Subtype /Image"))
        #expect(imageXObjectCount(in: inspector.text) == 1)
        #expect(imageDrawOperatorCount(in: inspector.text) == 3)
        #expect(extractedText.contains("Table of Contents"))
        #expect(normalizedText.contains("Crazy Markdown Torture Manuscript"))
        #expect(normalizedText.contains("DeepListLevelThreeMarker"))
        #expect(normalizedText.contains("QuoteBulletTwoMarker"))
        #expect(normalizedText.contains("Raw HTML fallback for the crazy fixture"))
        #expect(extractedText.contains("[Remote image: Crazy remote chart]"))
        #expect(!normalizedText.contains("crazy-chart]"), "neither the reference nor its definition is left as text")
        #expect(!extractedText.contains("Unsupported Mermaid diagram:"))
        #expect(normalizedText.contains("Crazy chart"))
        // The non-WinAnsi content selects the bundled font. Its precomposed and
        // decomposed Latin plus the CJK fallback remain recoverable in extraction.
        #expect(normalizedText.contains("Café"))
        #expect(normalizedText.contains("naïve"))
        #expect(normalizedText.contains("漢字"))
        #expect(normalizedText.contains("café"))
        #expect(!normalizedText.contains("cafe?"))
        #expect(normalizedText.contains("Crazy Torture Exit Marker"))
        #expect(!extractedText.contains("CI[Crazy input]"))
    }

    @Test("A4 manuscript fixture covers manuscript-scale portable Markdown")
    func a4ManuscriptFixtureCoversManuscriptScalePortableMarkdown() throws {
        let data = try renderArticleFixture(named: "a4-manuscript.md")
        let inspector = PDFInspector(data)
        let document = try MarkdownPDF.Inspect.Reader(data: data)
        let extractedText = document.text
        let normalizedText = normalizedExtractedText(extractedText)

        #expect(inspector.pageCount >= 5)
        #expect(PDFValidation.pagesAreA4(document))
        #expect(inspector.linkAnnotationCount >= 3)
        #expect(inspector.text.contains("/Names << /Dests"))
        #expect(inspector.text.contains("/Subtype /Image"))
        #expect(imageXObjectCount(in: inspector.text) == 1)
        #expect(imageDrawOperatorCount(in: inspector.text) == 1)
        #expect(inspector.text.contains("/Width 96"))
        #expect(inspector.text.contains("/Height 48"))
        #expect(inspector.text.contains("/FlateDecode"))
        #expect(extractedText.contains("Table of Contents"))
        #expect(normalizedText.contains("Portable A4 Manuscript Fixture"))
        #expect(normalizedText.contains("A4 local chart"))
        #expect(extractedText.contains("[Remote image: Remote A4 figure]"))
        #expect(normalizedText.contains("Manuscript source"))
        #expect(normalizedText.contains("Open witnesses"))
        #expect(!extractedText.contains("Unsupported Mermaid diagram:"))
        #expect(extractedText.contains("A4 manuscript chart"))
        #expect(normalizedText.contains("A4 Manuscript Exit Marker"))
        #expect(!extractedText.contains("Manuscript[Manuscript source]"))
        #expect(!extractedText.contains("Writer[PDF writer]"))
    }

    @Test("US patent fixture renders complete local image corpus")
    func usPatentFixtureRendersCompleteLocalImageCorpus() throws {
        try assertExternalFixtureRenders(
            directory: "us-patent-8130226",
            title: "US Patent 8130226",
            expectedTitle: "US Patent 8,130,226",
            expectedFragments: [
                "Framework for Graphics Animation and Compositing Operations",
                "Claim 17 adds that performing comprises using directional information",
            ],
            expectedImageReferences: 23,
            minimumPageCount: 20,
            minimumPDFBytes: 1_000_000,
        )
    }

    @Test("WWDC ray tracing fixture renders optimized large local asset corpus")
    func wwdcRayTracingFixtureRendersOptimizedLargeLocalAssetCorpus() throws {
        let sourceMarkdown = try fixture(named: "\(wwdcFixtureDirectory)/README.md")
        let markdown = selectedLocalImageFixtureMarkdown(
            from: sourceMarkdown,
            allowedAssetNames: wwdcOptimizedAssetNames,
            lineLimit: 223,
            marker: "WWDC Ray Tracing Fixture Excerpt Marker",
        )

        try assertExternalFixtureRenders(
            directory: wwdcFixtureDirectory,
            title: "WWDC 2019 Session 613 Ray Tracing with Metal",
            expectedTitle: "WWDC 2019 Session 613: Ray Tracing with Metal",
            markdown: markdown,
            expectedFragments: [
                "MPSRayIntersector",
                "Now builds on the GPU",
                "Putting the Pipeline Together",
                "WWDC Ray Tracing Fixture Excerpt Marker",
            ],
            expectedImageReferences: 13,
            minimumPageCount: 10,
            minimumPDFBytes: 4_000_000,
        )
    }

    @Test(
        "WWDC large fixture renders selected oversized assets when enabled",
        .enabled(if: FixtureTests.largeFixtureStressTestsEnabled, "set MARKDOWNPDF_LARGE_FIXTURE_TESTS=1"),
    )
    func wwdcLargeFixtureRendersSelectedOversizedAssetsWhenEnabled() throws {
        let artifactName = "wwdc-2019-613-ray-tracing-with-metal-large-stress"
        let sourceMarkdown = try fixture(named: "\(wwdcFixtureDirectory)/README.md")
        let markdown = selectedLocalImageFixtureMarkdown(
            from: sourceMarkdown,
            allowedAssetNames: wwdcLargeStressAssetNames,
            marker: "WWDC Ray Tracing Large Fixture Stress Marker",
        )
        let data = try MarkdownPDF.Render.Engine(
            options: externalFixtureOptions(title: "WWDC 2019 Session 613 Ray Tracing with Metal Large Stress"),
        ).render(
            markdown: markdown,
            assetsBaseURL: externalFixtureAssetsBaseURL(directory: wwdcFixtureDirectory),
        )

        try PDFValidation.writeArtifact(data, name: "\(artifactName).pdf")
        #expect(data.count > 35_000_000)
        #expect(localImageReferenceCount(in: markdown) == wwdcLargeStressAssetNames.count)

        PDFValidation.expectSoundStructure(data, name: artifactName)

        let document = try MarkdownPDF.Inspect.Reader(data: data)
        #expect(document.pageCount >= 25, "Only \(document.pageCount) pages for \(artifactName)")
        #expect(PDFValidation.pagesAreA4(document))

        let normalizedText = normalizedExtractedText(document.text)
        #expect(normalizedText.contains("WWDC 2019 Session 613: Ray Tracing with Metal"))
        #expect(normalizedText.contains("MPSRayIntersector"))
        #expect(normalizedText.contains("WWDC Ray Tracing Large Fixture Stress Marker"))
        PDFValidation.expectFirstPageHasContent(document, name: artifactName)
    }

    @Test("Manuscript fixture image references are audited")
    func manuscriptFixtureImageReferencesAreAudited() throws {
        let entries = try manuscriptImageAuditEntries()
        let summary = imageAuditSummary(entries)

        try PDFValidation.writeTextArtifact(
            imageAuditReport(entries: entries, summary: summary),
            name: "image-reference-audit.txt",
        )

        #expect(entries.count == 402)
        #expect(summary[.rendered] == 42)
        #expect(summary[.renderedInLargeStress] == 4)
        #expect(summary[.fallbackOnly] == 5)
        #expect(summary[.intentionallyOmitted] == 351)
        #expect(summary[.missing, default: 0] == 0)
        #expect(summary[.unsupported, default: 0] == 0)

        for entry in entries where entry.requiresFixtureAsset {
            let url = try fixtureURL(named: entry.fixtureName)
                .deletingLastPathComponent()
                .appendingPathComponent(entry.source)
            #expect(FileManager.default.fileExists(atPath: url.path), "Missing fixture asset for \(entry.reportLine)")
        }

        for entry in entries where entry.policy.requiresLocalAsset {
            #expect(supportedImageSource(entry.source))
        }

        let wwdcEntries = entries.filter { $0.fixtureName == "\(wwdcFixtureDirectory)/README.md" }
        let wwdcAssetFileCount = try localAssetFileCount(directory: wwdcFixtureDirectory)
        #expect(Set(wwdcEntries.map(\.source)).count == wwdcEntries.count)
        #expect(wwdcEntries.count == wwdcAssetFileCount)
        #expect(wwdcEntries.count { $0.policy == .rendered } == wwdcOptimizedAssetNames.count)
        #expect(wwdcEntries.count { $0.policy == .renderedInLargeStress } == wwdcLargeStressAssetNames.count)
        #expect(wwdcEntries.count { $0.policy == .intentionallyOmitted } == 351)
    }

    @Test("Local image failures degrade to a placeholder, deterministically")
    func localImageFailuresDegradeDeterministically() throws {
        let directory = try PDFValidation.temporaryDirectory()
        try Data("not an image".utf8).write(to: directory.appendingPathComponent("unsupported.gif"))

        // A missing file and an undecodable file must each degrade to a visible
        // placeholder and still produce a PDF, not throw (issue #211), and the
        // same input must produce byte-identical output.
        for (markdown, label) in [
            ("![missing](missing.png)", "missing"),
            ("![unsupported](unsupported.gif)", "unsupported"),
        ] {
            let first = try MarkdownPDF.Render.Engine().render(markdown: markdown, assetsBaseURL: directory)
            let second = try MarkdownPDF.Render.Engine().render(markdown: markdown, assetsBaseURL: directory)
            #expect(!first.isEmpty)
            #expect(Array(first) == Array(second), "render of \(label) image is non-deterministic")
            let text = try PDFValidation.text(first)
            #expect(text.contains("[Image: \(label)]"), "expected placeholder for \(label):\n\(text)")
        }
    }

    @Test("Formidabble fixture renders code-heavy manuscript")
    func formidabbleFixtureRendersCodeHeavyManuscript() throws {
        try assertExternalMarkdownFixtureRenders(
            fixtureName: "formidabble.md",
            title: "Formidabble",
            artifactName: "formidabble",
            expectedFragments: [
                "Formidabble",
                "Clean Architecture",
                "Actor-Based Concurrency",
                "Dependency Injection",
            ],
            minimumPageCount: 10,
            minimumPDFBytes: 100_000,
        )
    }

    @Test("App Intents fixture renders framework manuscript")
    func appIntentsFixtureRendersFrameworkManuscript() throws {
        try assertExternalMarkdownFixtureRenders(
            fixtureName: "appintents.md",
            title: "App Intents Voice Data Manuscript",
            artifactName: "appintents",
            expectedFragments: [
                "Voice Input and Understanding",
                "Speech-to-Text Transcription",
                "App Intents framework",
                "MailKit",
                "Tool Calling",
            ],
            minimumPageCount: 5,
            minimumPDFBytes: 75000,
        )
    }

    @Test("Scientific article fixture covers links, image fallback, and Mermaid")
    func scientificArticleFixtureCoversLinksImageFallbackAndMermaid() throws {
        let data = try MarkdownPDF.Render.Engine().render(markdown: fixture(named: "scientific-article.md"))
        let inspector = PDFInspector(data)
        let streamText = inspector.streams.map(\.body).joined(separator: "\n")

        #expect(inspector.linkAnnotationCount >= 1)
        #expect(inspector.text.contains("/URI (https://example.com/research/layout-measurements)"))
        #expect(streamText.contains("([Remote )"))
        #expect(streamText.contains("(image: )"))
        #expect(streamText.contains("(Markdown )"))
        #expect(streamText.contains("(source)"))
        #expect(streamText.contains("(PDF )"))
        #expect(streamText.contains("(bytes)"))
        #expect(!streamText.contains("(flowchart TD)"))
    }

    #if canImport(MarkdownPDFMac)
        @Test("Mac product renders scientific article fixture")
        func macProductRendersScientificArticleFixture() throws {
            let data = try MarkdownPDF.Mac.Renderer().render(markdown: fixture(named: "scientific-article.md"))
            let inspector = PDFInspector(data)

            #expect(inspector.text.hasPrefix("%PDF-1.4"))
            #expect(!inspector.text.contains("/FontFile"))
            #expect(inspector.hasValidXrefOffsets())
            #expect(inspector.streamLengthsMatch())
        }
    #endif

    @Test("Math formula corpus typesets the supported subset and falls back to visible source")
    func mathFormulaCorpusRendersSubsetAndFallback() throws {
        let data = try MarkdownPDF.Render.Engine(
            options: MarkdownPDF.Render.Options(mathTypesetting: .enabled),
        ).render(markdown: fixture(named: "math-formulas.md"))
        try PDFValidation.writeArtifact(data, name: "math-formulas.pdf")
        let inspector = PDFInspector(data)
        PDFValidation.expectSoundStructure(data, name: "math-formulas")
        let document = try MarkdownPDF.Inspect.Reader(data: data)
        let extractedText = document.text
        let extracted = normalizedExtractedText(extractedText)
        let streamText = inspector.streams.map(\.body).joined(separator: "\n")
        // The characters of the words the reader finds on the pages, the
        // /ActualText of a formula standing in for the glyphs that draw it.
        let visibleGlyphCount = ReaderTextLayout(document).visibleCharacterCount

        // Per-glyph geometry is witnessed on controlled formulas in
        // rendersOptInTeXMathSubset. This corpus witnesses breadth: structural
        // validity, readable extraction, the visible-source fallback, typeset
        // rules, and nonblank output across the supported subset.

        // Prose around the formulas survives extraction.
        #expect(extracted.contains("golden ratio"))
        // Supported constructs emit a readable linearization for extraction.
        #expect(extracted.contains("frac("), "Unexpected extraction:\n\(extractedText)")
        #expect(extracted.contains("sqrt("), "Unexpected extraction:\n\(extractedText)")
        #expect(extracted.contains("sum_"), "Unexpected extraction:\n\(extractedText)")
        // Unsupported constructs render as visible source rather than being dropped.
        #expect(
            streamText.contains("binom") || extracted.contains("binom"),
            "Unsupported math should fall back to visible source",
        )
        // The boxed and coloured formula is typeset, not shown as its source.
        #expect(extracted.contains("cboxed(x)"), "Unexpected extraction:\n\(extractedText)")
        #expect(!extracted.contains("textcolor"), "Unexpected extraction:\n\(extractedText)")
        // Typeset fraction bars and radical rules emit rule rectangles.
        #expect(streamText.components(separatedBy: " re f").count - 1 >= 5)
        #expect(visibleGlyphCount >= 200)
        #expect(inspector.hasValidXrefOffsets())
        #expect(inspector.streamLengthsMatch())
    }

    @Test("CJK corpus renders validly and uses the portable fallback without a CJK font")
    func cjkCorpusRendersWithPortableFallback() throws {
        let data = try MarkdownPDF.Render.Engine().render(markdown: fixture(named: "cjk-corpus.md"))
        try PDFValidation.writeArtifact(data, name: "cjk-corpus.pdf")
        let inspector = PDFInspector(data)
        PDFValidation.expectSoundStructure(data, name: "cjk-corpus")
        let extracted = try normalizedExtractedText(PDFValidation.text(data))

        // ASCII headings and romaji survive extraction.
        #expect(extracted.contains("CJK corpus"))
        #expect(extracted.contains("Hiragana"))
        #expect(extracted.contains("Katakana"))
        #expect(extracted.contains("nihon"))
        #expect(extracted.contains("hiragana"))
        // DejaVu lacks these CJK glyphs, so the page shows its visible missing-glyph
        // signal while ActualText keeps the author's text recoverable.
        #expect(extracted.contains("你好"))
        #expect(extracted.contains("ひらがな"))
        #expect(inspector.hasValidXrefOffsets())
        #expect(inspector.streamLengthsMatch())
    }

    private func demoCVFixture() throws -> String {
        try fixture(named: "democv.md")
    }

    private func fixture(named name: String) throws -> String {
        let testFile = URL(fileURLWithPath: #filePath)
        let fixtureURL = testFile
            .deletingLastPathComponent()
            .appendingPathComponent("Fixtures/\(name)")
        return try String(contentsOf: fixtureURL, encoding: .utf8)
    }

    private func renderArticleFixture(named fixtureName: String) throws -> Data {
        try MarkdownPDF.Render.Engine(options: articleFixtureOptions(for: fixtureName)).render(
            markdown: fixture(named: fixtureName),
            assetsBaseURL: articleFixtureAssetsBaseURL(for: fixtureName),
        )
    }

    private func assertExternalFixtureRenders(
        directory: String,
        title: String,
        expectedTitle: String,
        markdown providedMarkdown: String? = nil,
        artifactName providedArtifactName: String? = nil,
        expectedFragments: [String],
        expectedImageReferences: Int,
        minimumPageCount: Int,
        minimumPDFBytes: Int,
    ) throws {
        let markdown: String = if let providedMarkdown {
            providedMarkdown
        } else {
            try fixture(named: "\(directory)/README.md")
        }
        let artifactName = providedArtifactName ?? directory
        let data = try MarkdownPDF.Render.Engine(options: externalFixtureOptions(title: title)).render(
            markdown: markdown,
            assetsBaseURL: externalFixtureAssetsBaseURL(directory: directory),
        )
        let inspector = PDFInspector(data)

        try PDFValidation.writeArtifact(data, name: "\(artifactName).pdf")
        #expect(data.count > minimumPDFBytes)
        #expect(inspector.pageCount >= minimumPageCount)
        #expect(inspector.hasValidXrefOffsets())
        #expect(inspector.streamLengthsMatch())
        #expect(
            inspector.canonicalStructureIssues().isEmpty,
            "Canonical PDF structure failed for \(directory):\n\(inspector.canonicalStructureReport())",
        )
        #expect(localImageReferenceCount(in: markdown) == expectedImageReferences)
        #expect(imageXObjectCount(in: inspector.text) == expectedImageReferences)
        #expect(imageDrawOperatorCount(in: inspector.text) == expectedImageReferences)

        PDFValidation.expectSoundStructure(data, name: artifactName)

        let document = try MarkdownPDF.Inspect.Reader(data: data)
        #expect(PDFValidation.pagesAreA4(document))
        #expect(document.pageCount == inspector.pageCount, "The reader and the inspector count different pages for \(directory)")

        let normalizedText = normalizedExtractedText(document.text)
        #expect(normalizedText.contains(expectedTitle))
        for fragment in expectedFragments {
            #expect(normalizedText.contains(fragment))
        }
        PDFValidation.expectFirstPageHasContent(document, name: artifactName)
    }

    private func assertExternalMarkdownFixtureRenders(
        fixtureName: String,
        title: String,
        artifactName: String,
        expectedFragments: [String],
        minimumPageCount: Int,
        minimumPDFBytes: Int,
    ) throws {
        let markdown = try fixture(named: fixtureName)
        let data = try MarkdownPDF.Render.Engine(options: externalFixtureOptions(title: title)).render(markdown: markdown)
        let inspector = PDFInspector(data)

        try PDFValidation.writeArtifact(data, name: "\(artifactName).pdf")
        #expect(data.count > minimumPDFBytes)
        #expect(inspector.pageCount >= minimumPageCount)
        #expect(inspector.hasValidXrefOffsets())
        #expect(inspector.streamLengthsMatch())
        #expect(
            inspector.canonicalStructureIssues().isEmpty,
            "Canonical PDF structure failed for \(fixtureName):\n\(inspector.canonicalStructureReport())",
        )

        PDFValidation.expectSoundStructure(data, name: artifactName)

        let document = try MarkdownPDF.Inspect.Reader(data: data)
        #expect(PDFValidation.pagesAreA4(document))
        #expect(document.pageCount == inspector.pageCount, "The reader and the inspector count different pages for \(fixtureName)")

        let normalizedText = normalizedExtractedText(document.text)
        for fragment in expectedFragments {
            #expect(normalizedText.contains(fragment))
        }
        PDFValidation.expectFirstPageHasContent(document, name: artifactName)
    }

    private func articleFixtureOptions(for fixtureName: String) -> MarkdownPDF.Render.Options {
        if ["article-grade-stress.md", "hard-markdown-corpus.md", "crazy-markdown-torture.md"].contains(fixtureName) {
            return MarkdownPDF.Render.Options(
                pageSize: MarkdownPDF.Render.Options.PageSize(width: 260, height: 320),
                margins: MarkdownPDF.Render.Options.Margins(top: 24, right: 22, bottom: 24, left: 22),
                baseFontSize: 10,
                title: expectedTextFragment(for: fixtureName),
                tableOfContents: .enabled,
            )
        }

        if fixtureName == "a4-manuscript.md" {
            return MarkdownPDF.Render.Options(
                pageSize: .a4,
                margins: MarkdownPDF.Render.Options.Margins(top: 56, right: 54, bottom: 56, left: 54),
                baseFontSize: 11,
                title: "Portable A4 Manuscript Fixture",
                tableOfContents: .enabled,
            )
        }

        return MarkdownPDF.Render.Options()
    }

    private func externalFixtureOptions(title: String) -> MarkdownPDF.Render.Options {
        MarkdownPDF.Render.Options(
            pageSize: .a4,
            margins: MarkdownPDF.Render.Options.Margins(top: 56, right: 54, bottom: 56, left: 54),
            baseFontSize: 10,
            title: title,
            tableOfContents: .enabled,
        )
    }

    private func articleFixtureAssetsBaseURL(for fixtureName: String) throws -> URL? {
        if ["article-grade-stress.md", "hard-markdown-corpus.md", "crazy-markdown-torture.md", "a4-manuscript.md"].contains(fixtureName) {
            return try TestImageAssets.directoryWithChartPNG()
        }

        return nil
    }

    private func externalFixtureAssetsBaseURL(directory: String) throws -> URL {
        try fixtureURL(named: "\(directory)/README.md").deletingLastPathComponent()
    }

    private var publicFixtureNames: [String] {
        ["democv.md", "syntax-coloring-manuscript.md", "cjk-diacritics-manuscript.md"] + articleGradeFixtureNames
    }

    private var articleGradeFixtureNames: [String] {
        [
            "article-grade-stress.md",
            "hard-markdown-corpus.md",
            "crazy-markdown-torture.md",
            "a4-manuscript.md",
            "scientific-article.md",
            "technical-report.md",
        ]
    }

    private func expectedTextFragment(for fixtureName: String) -> String {
        switch fixtureName {
        case "article-grade-stress.md":
            "Portable Article Stress Corpus"
        case "hard-markdown-corpus.md":
            "Portable Hard Markdown Corpus"
        case "crazy-markdown-torture.md":
            "Crazy Markdown Torture Manuscript"
        case "a4-manuscript.md":
            "Portable A4 Manuscript Fixture"
        case "scientific-article.md":
            "Reproducible Layout Measurements"
        case "technical-report.md":
            "Portable PDF Validation Technical Report"
        default:
            fixtureName
        }
    }

    private func expectedMinimumPageCount(for fixtureName: String) -> Int {
        switch fixtureName {
        case "article-grade-stress.md", "hard-markdown-corpus.md", "crazy-markdown-torture.md":
            6
        case "a4-manuscript.md":
            5
        default:
            1
        }
    }

    private func normalizedExtractedText(_ text: String) -> String {
        text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    }

    private func fixtureURL(named name: String) throws -> URL {
        let testFile = URL(fileURLWithPath: #filePath)
        return testFile
            .deletingLastPathComponent()
            .appendingPathComponent("Fixtures/\(name)")
    }

    private func localImageReferenceCount(in markdown: String) -> Int {
        markdown.components(separatedBy: "![](assets/").count - 1
    }

    private func imageXObjectCount(in pdfText: String) -> Int {
        pdfText.components(separatedBy: "/Subtype /Image").count - 1
    }

    private func imageDrawOperatorCount(in pdfText: String) -> Int {
        pdfText.components(separatedBy: " Do").count - 1
    }

    private func selectedLocalImageFixtureMarkdown(
        from markdown: String,
        allowedAssetNames: Set<String>,
        lineLimit: Int? = nil,
        marker: String,
    ) -> String {
        let sourceLines = markdown
            .split(separator: "\n", omittingEmptySubsequences: false)
            .map(String.init)
        let limitedLines = lineLimit.map { Array(sourceLines.prefix($0)) } ?? sourceLines
        let filteredLines = limitedLines.filter { line in
            guard let assetName = localImageAssetName(in: line) else {
                return true
            }

            return allowedAssetNames.contains(assetName)
        }

        return (filteredLines + ["", "## Fixture Boundary", marker]).joined(separator: "\n")
    }

    private func localImageAssetName(in line: String) -> String? {
        let prefix = "![](assets/"
        guard line.hasPrefix(prefix), line.hasSuffix(")") else {
            return nil
        }

        return String(line.dropFirst(prefix.count).dropLast())
    }

    private func manuscriptImageAuditEntries() throws -> [ImageAuditEntry] {
        try manuscriptImageFixtureNames.flatMap { fixtureName in
            let markdown = try fixture(named: fixtureName)
            return try markdownImageReferences(in: markdown).map { reference in
                let policy = try imageAuditPolicy(fixtureName: fixtureName, source: reference.source)
                return ImageAuditEntry(
                    fixtureName: fixtureName,
                    line: reference.line,
                    source: reference.source,
                    policy: policy,
                )
            }
        }
    }

    private func markdownImageReferences(in markdown: String) -> [MarkdownImageReference] {
        markdown
            .split(separator: "\n", omittingEmptySubsequences: false)
            .enumerated()
            .flatMap { index, line in
                imageReferences(in: String(line), lineNumber: index + 1)
            }
    }

    private func imageReferences(in line: String, lineNumber: Int) -> [MarkdownImageReference] {
        var references: [MarkdownImageReference] = []
        var searchIndex = line.startIndex

        while let bang = line[searchIndex...].firstIndex(of: "!") {
            let bracket = line.index(after: bang)
            guard bracket < line.endIndex, line[bracket] == "[" else {
                searchIndex = line.index(after: bang)
                continue
            }
            guard let altEnd = line[bracket...].firstIndex(of: "]") else {
                break
            }
            let parenStart = line.index(after: altEnd)
            guard parenStart < line.endIndex, line[parenStart] == "(" else {
                searchIndex = line.index(after: altEnd)
                continue
            }
            guard let parenEnd = line[parenStart...].firstIndex(of: ")") else {
                break
            }

            let sourceStart = line.index(after: parenStart)
            let source = String(line[sourceStart ..< parenEnd])
            references.append(MarkdownImageReference(line: lineNumber, source: source))
            searchIndex = line.index(after: parenEnd)
        }

        return references
    }

    private func imageAuditPolicy(fixtureName: String, source: String) throws -> ImageAuditPolicy {
        if source.hasPrefix("http://") || source.hasPrefix("https://") {
            return .fallbackOnly
        }

        if generatedFixtureAssetSources.contains(source) {
            return .rendered
        }

        guard try fixtureAssetExists(fixtureName: fixtureName, source: source) else {
            return .missing
        }

        guard supportedImageSource(source) else {
            return .unsupported
        }

        if fixtureName == "\(wwdcFixtureDirectory)/README.md",
           let assetName = localImageAssetName(source: source)
        {
            if wwdcOptimizedAssetNames.contains(assetName) {
                return .rendered
            }
            if wwdcLargeStressAssetNames.contains(assetName) {
                return .renderedInLargeStress
            }
            return .intentionallyOmitted
        }

        return .rendered
    }

    private func supportedImageSource(_ source: String) -> Bool {
        let lowercasedSource = source.lowercased()
        return lowercasedSource.hasSuffix(".png")
            || lowercasedSource.hasSuffix(".jpg")
            || lowercasedSource.hasSuffix(".jpeg")
    }

    private func fixtureAssetExists(fixtureName: String, source: String) throws -> Bool {
        let url = try fixtureURL(named: fixtureName)
            .deletingLastPathComponent()
            .appendingPathComponent(source)
        return FileManager.default.fileExists(atPath: url.path)
    }

    private func imageAuditSummary(_ entries: [ImageAuditEntry]) -> [ImageAuditPolicy: Int] {
        entries.reduce(into: [:]) { summary, entry in
            summary[entry.policy, default: 0] += 1
        }
    }

    private func imageAuditReport(
        entries: [ImageAuditEntry],
        summary: [ImageAuditPolicy: Int],
    ) -> String {
        let summaryLines = ImageAuditPolicy.allCases.map { policy in
            "\(policy.rawValue): \(summary[policy, default: 0])"
        }
        let entryLines = entries.map(\.reportLine)

        return (["MarkdownPDF fixture image reference audit", ""] + summaryLines + [""] + entryLines)
            .joined(separator: "\n")
    }

    private func localAssetFileCount(directory: String) throws -> Int {
        let assetsURL = try fixtureURL(named: "\(directory)/README.md")
            .deletingLastPathComponent()
            .appendingPathComponent("assets")
        return try FileManager.default.contentsOfDirectory(
            at: assetsURL,
            includingPropertiesForKeys: nil,
            options: [.skipsHiddenFiles],
        ).count
    }

    private func localImageAssetName(source: String) -> String? {
        let prefix = "assets/"
        guard source.hasPrefix(prefix) else {
            return nil
        }

        return String(source.dropFirst(prefix.count))
    }

    private static var largeFixtureStressTestsEnabled: Bool {
        ProcessInfo.processInfo.environment["MARKDOWNPDF_LARGE_FIXTURE_TESTS"] == "1"
    }

    private var manuscriptImageFixtureNames: [String] {
        articleGradeFixtureNames + [
            "us-patent-8130226/README.md",
            "\(wwdcFixtureDirectory)/README.md",
        ]
    }

    private var generatedFixtureAssetSources: Set<String> {
        Set(["local-chart.png"])
    }

    private var wwdcFixtureDirectory: String {
        "wwdc-2019-613-ray-tracing-with-metal"
    }

    private var wwdcOptimizedAssetNames: Set<String> {
        Set([
            "2019_613_page-001.png",
            "frame_00001.jpg",
            "2019_613_page-002.png",
            "2019_613_page-005.png",
            "2019_613_page-009.png",
            "2019_613_page-015.png",
            "2019_613_page-018.png",
            "2019_613_page-020.png",
            "2019_613_page-027.png",
            "frame_00042.jpg",
            "2019_613_page-030.png",
            "2019_613_page-031.png",
            "2019_613_page-032.png",
        ])
    }

    private var wwdcLargeStressAssetNames: Set<String> {
        Set([
            "2019_613_page-154.png",
            "2019_613_page-155.png",
            "2019_613_page-216.png",
            "2019_613_page-232.png",
        ])
    }

    private struct MarkdownImageReference {
        var line: Int
        var source: String
    }

    private struct ImageAuditEntry {
        var fixtureName: String
        var line: Int
        var source: String
        var policy: ImageAuditPolicy

        var reportLine: String {
            "\(fixtureName):\(line) \(policy.rawValue) \(source) - \(policy.reason)"
        }

        var requiresFixtureAsset: Bool {
            policy.requiresLocalAsset && source.hasPrefix("assets/")
        }
    }

    private enum ImageAuditPolicy: String, CaseIterable {
        case rendered
        case renderedInLargeStress = "rendered-in-large-stress"
        case intentionallyOmitted = "intentionally-omitted"
        case fallbackOnly = "fallback-only"
        case missing
        case unsupported

        var requiresLocalAsset: Bool {
            switch self {
            case .rendered, .renderedInLargeStress, .intentionallyOmitted:
                true
            case .fallbackOnly, .missing, .unsupported:
                false
            }
        }

        var reason: String {
            switch self {
            case .rendered:
                "rendered by default fixture tests"
            case .renderedInLargeStress:
                "rendered by opt-in large fixture stress test"
            case .intentionallyOmitted:
                "omitted from default fixture render to keep CI bounded"
            case .fallbackOnly:
                "remote image policy renders visible fallback text without network access"
            case .missing:
                "local asset is absent"
            case .unsupported:
                "local asset format is outside the portable JPEG and PNG policy"
            }
        }
    }
}
