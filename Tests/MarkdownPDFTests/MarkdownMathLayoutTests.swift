import MathTypeset
import Testing

@Suite("Markdown math layout")
struct MathLayoutTests {
    @Test("Default metrics preserve fraction geometry")
    func defaultMetricsPreserveFractionGeometry() throws {
        let box = try makeLayout().layout(
            .fraction(numerator: .text("a"), denominator: .text("b")),
            size: 10,
            displayStyle: false,
        )

        let rule = try #require(box.ruleElements.first)
        let numerator = try #require(box.textElement(containing: "a"))
        let denominator = try #require(box.textElement(containing: "b"))

        #expect(abs(rule.y + 0.225) < 0.0001)
        #expect(abs(rule.height - 0.45) < 0.0001)
        // In a line the parts are scripts, 6.8 large: 4.08 wide, 4.896 high and 1.496 deep. The padding is 2.2 on each side,
        // and half the rule and the gap are 0.225 + 2.4.
        #expect(abs(rule.width - 8.48) < 0.0001)
        #expect(abs(numerator.y - 4.121) < 0.0001)
        #expect(abs(denominator.y + 7.521) < 0.0001)
        #expect(abs(box.height - 9.017) < 0.0001)
        #expect(abs(box.depth - 9.017) < 0.0001)
    }

    @Test("Accents position above the base")
    func accentsPositionAboveTheBase() throws {
        let layout = makeLayout()
        let baseBox = try layout.layout(.text("x"), size: 10, displayStyle: false)

        let hat = try layout.layout(
            .accent(symbol: "^", linearized: "hat", isOverline: false, base: .text("x")),
            size: 10,
            displayStyle: false,
        )
        let accentGlyph = try #require(hat.textElement(containing: "^"))
        let baseGlyph = try #require(hat.textElement(containing: "x"))
        #expect(accentGlyph.y > baseGlyph.y)
        #expect(accentGlyph.x >= 0)
        #expect(hat.height > baseBox.height)
        #expect(abs(hat.depth - baseBox.depth) < 0.0001)

        let overline = try layout.layout(
            .accent(symbol: "", linearized: "overline", isOverline: true, base: .text("a")),
            size: 10,
            displayStyle: false,
        )
        let rule = try #require(overline.ruleElements.first)
        let aGlyph = try #require(overline.textElement(containing: "a"))
        #expect(rule.y > aGlyph.y)
        #expect(rule.width > 0)
        #expect(overline.height > baseBox.height)
    }

    @Test("Matrix lays out a row-major grid with delimiters")
    func matrixLaysOutGridWithDelimiters() throws {
        let layout = makeLayout()
        let box = try layout.layout(
            .matrix(
                rows: [[.text("a"), .text("b")], [.text("c"), .text("d")]],
                open: "(",
                close: ")",
                leftAlign: false,
            ),
            size: 10,
            displayStyle: true,
        )

        let a = try #require(box.textElement(containing: "a"))
        let b = try #require(box.textElement(containing: "b"))
        let c = try #require(box.textElement(containing: "c"))

        #expect(a.y > c.y) // first row sits above the second row
        #expect(b.x > a.x) // second column sits right of the first column
        #expect(box.textElement(containing: "(") != nil) // open delimiter present
        #expect(box.textElement(containing: ")") != nil) // close delimiter present
        #expect(box.width > 0)
        #expect(box.height > 0)
    }

    @Test("Scaling delimiters grow taller than a base delimiter")
    func scalingDelimitersGrowTaller() throws {
        let layout = makeLayout()
        let plain = try layout.layout(.text("("), size: 10, displayStyle: false)
        let big = try layout.layout(.scaledDelimiter(symbol: "(", scale: 1.8), size: 10, displayStyle: false)

        #expect(big.height > plain.height)
        #expect(big.textElement(containing: "(") != nil)
    }

    @Test("Default metrics preserve script radical and limit geometry")
    func defaultMetricsPreserveScriptRadicalAndLimitGeometry() throws {
        let layout = makeLayout()
        let scripts = try layout.layout(
            .scripts(base: .text("x"), subscript: .text("i"), superscript: .text("2")),
            size: 10,
            displayStyle: false,
        )
        let superscript = try #require(scripts.textElement(containing: "2"))
        let subscriptText = try #require(scripts.textElement(containing: "i"))

        #expect(abs(superscript.x - 6.8) < 0.0001)
        #expect(abs(superscript.y - 4.176) < 0.0001)
        #expect(abs(subscriptText.x - 6.8) < 0.0001)
        #expect(abs(subscriptText.y + 4.104) < 0.0001)
        #expect(abs(scripts.height - 9.072) < 0.0001)
        #expect(abs(scripts.depth - 5.6) < 0.0001)

        let radical = try layout.layout(
            .radical(radicand: .text("x")),
            size: 10,
            displayStyle: true,
        )
        let radicalRule = try #require(radical.ruleElements.first)

        // The content keeps the size of the text: 7.2 high, then a gap of 0.8 and the rule.
        #expect(abs(radicalRule.y - 8) < 0.0001)
        #expect(abs(radicalRule.height - 0.45) < 0.0001)
        #expect(abs(radical.height - 8.45) < 0.0001)

        let limits = try layout.layout(
            .scripts(
                base: .symbol(display: "\u{2211}", linearized: "sum", isBigOperator: true),
                subscript: .text("i"),
                superscript: .text("n"),
            ),
            size: 10,
            displayStyle: true,
        )
        let upper = try #require(limits.textElement(containing: "n"))
        let lower = try #require(limits.textElement(containing: "i"))

        #expect(abs(upper.y - 11.376) < 0.0001)
        #expect(abs(lower.y + 9.026) < 0.0001)
        #expect(abs(limits.height - 16.272) < 0.0001)
        #expect(abs(limits.depth - 10.522) < 0.0001)
    }

    @Test("OpenType metrics influence fraction axis and gaps")
    func openTypeMetricsInfluenceFractionAxisAndGaps() throws {
        let box = try makeLayout(metrics: .openType(constants: mathConstants(), unitsPerEm: 1000)).layout(
            .fraction(numerator: .text("a"), denominator: .text("b")),
            size: 10,
            displayStyle: true,
        )

        let rule = try #require(box.ruleElements.first)
        let numerator = try #require(box.textElement(containing: "a"))
        let denominator = try #require(box.textElement(containing: "b"))

        #expect(abs(rule.y - 1) < 0.0001)
        #expect(abs(rule.height - 1) < 0.0001)
        // Displayed, the parts are as large as the text, 7.2 high and 2.2 deep: 1.5 + 0.5 + 2.8 + 2.2 above the baseline and
        // 1.5 - 0.5 - 2.6 - 7.2 below it.
        #expect(abs(numerator.y - 7) < 0.0001)
        #expect(abs(denominator.y + 8.8) < 0.0001)
        #expect(abs(box.height - 14.2) < 0.0001)
        #expect(abs(box.depth - 11) < 0.0001)
    }

    @Test("OpenType metrics influence script size and placement")
    func openTypeMetricsInfluenceScriptSizeAndPlacement() throws {
        let box = try makeLayout(metrics: .openType(constants: mathConstants(), unitsPerEm: 1000)).layout(
            .scripts(base: .text("x"), subscript: .text("i"), superscript: .text("2")),
            size: 10,
            displayStyle: false,
        )

        let base = try #require(box.textElement(containing: "x"))
        let subscriptText = try #require(box.textElement(containing: "i"))
        let superscript = try #require(box.textElement(containing: "2"))

        #expect(abs(base.y) < 0.0001)
        #expect(abs(superscript.x - 7) < 0.0001)
        #expect(abs(superscript.y - 5) < 0.0001)
        #expect(abs(superscript.run.size - 8) < 0.0001)
        #expect(abs(subscriptText.x - 7) < 0.0001)
        #expect(abs(subscriptText.y + 4) < 0.0001)
        #expect(abs(subscriptText.run.size - 8) < 0.0001)
        #expect(abs(box.height - 10.76) < 0.0001)
        #expect(abs(box.depth - 5.76) < 0.0001)
    }

    @Test("OpenType metrics influence radical and display limit spacing")
    func openTypeMetricsInfluenceRadicalAndDisplayLimitSpacing() throws {
        let metrics = MathTypeset.Layout.Metrics.openType(constants: mathConstants(), unitsPerEm: 1000)
        let radical = try makeLayout(metrics: metrics).layout(
            .radical(radicand: .text("x")),
            size: 10,
            displayStyle: true,
        )
        let radicalRule = try #require(radical.ruleElements.first)

        // The content is 7.2 high, then a gap of 2, the rule of 0.8 and 0.7 above it.
        #expect(abs(radicalRule.y - 9.2) < 0.0001)
        #expect(abs(radicalRule.height - 0.8) < 0.0001)
        #expect(abs(radical.height - 10.7) < 0.0001)

        let limits = try makeLayout(metrics: metrics).layout(
            .scripts(
                base: .symbol(display: "\u{2211}", linearized: "sum", isBigOperator: true),
                subscript: .text("i"),
                superscript: .text("n"),
            ),
            size: 10,
            displayStyle: true,
        )
        let upper = try #require(limits.textElement(containing: "n"))
        let lower = try #require(limits.textElement(containing: "i"))

        #expect(abs(upper.y - 13.36) < 0.0001)
        #expect(abs(lower.y + 11.51) < 0.0001)
        #expect(abs(limits.height - 19.12) < 0.0001)
        #expect(abs(limits.depth - 13.27) < 0.0001)
    }

    private func makeLayout(metrics: MathTypeset.Layout.Metrics = .default) -> MathTypeset.Layout.Engine {
        MathTypeset.Layout.Engine(
            font: .regular,
            color: .black,
            measureText: { run in Double(run.text.count) * run.size * 0.6 },
            metrics: metrics,
        )
    }

    private func mathConstants() -> MathTypeset.OpenType.Table.Constants {
        var values: [MathTypeset.OpenType.Table.Constants.ValueName: MathTypeset.OpenType.Table.ValueRecord] = [:]
        values[.axisHeight] = value(150)
        values[.fractionRuleThickness] = value(100)
        values[.fractionNumeratorGapMin] = value(210)
        values[.fractionNumDisplayStyleGapMin] = value(280)
        values[.fractionDenominatorGapMin] = value(220)
        values[.fractionDenomDisplayStyleGapMin] = value(260)
        values[.radicalVerticalGap] = value(120)
        values[.radicalDisplayStyleVerticalGap] = value(200)
        values[.radicalRuleThickness] = value(80)
        values[.radicalExtraAscender] = value(70)
        values[.spaceAfterScript] = value(100)
        values[.superscriptShiftUp] = value(500)
        values[.subscriptShiftDown] = value(400)
        values[.upperLimitGapMin] = value(260)
        values[.lowerLimitGapMin] = value(300)

        return MathTypeset.OpenType.Table.Constants(
            scriptPercentScaleDown: 80,
            scriptScriptPercentScaleDown: 60,
            delimitedSubFormulaMinHeight: 0,
            displayOperatorMinHeight: 900,
            values: values,
            radicalDegreeBottomRaisePercent: 0,
        )
    }

    private func value(_ value: Int16) -> MathTypeset.OpenType.Table.ValueRecord {
        MathTypeset.OpenType.Table.ValueRecord(value: value, deviceOffset: 0)
    }
}

private extension MathTypeset.Layout.Box {
    typealias RuleElement = (x: Double, y: Double, width: Double, height: Double)
    typealias TextElement = (run: MathTypeset.Layout.Run, x: Double, y: Double)

    var ruleElements: [RuleElement] {
        var rules: [RuleElement] = []
        for element in elements {
            if case let .rule(x, y, width, height, _) = element {
                rules.append((x: x, y: y, width: width, height: height))
            }
        }
        return rules
    }

    func textElement(containing text: String) -> TextElement? {
        for element in elements {
            // A variable is drawn as its math italic letter; the tests name it by the letter typed.
            if case let .text(run, x, y) = element,
               MathTypeset.Layout.Engine.readingText(ofDrawn: run.text).contains(text)
            {
                return (run: run, x: x, y: y)
            }
        }
        return nil
    }
}
