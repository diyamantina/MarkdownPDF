import Foundation
import MarkdownPDFNamespace

public extension MarkdownPDF.Resume {
    /// Turns a resume into Markdown, ready for the renderer.
    struct Template: Sendable {
        /// How it writes.
        public var options: Options

        /// A template with `options`.
        public init(options: Options = Options()) {
            self.options = options
        }

        /// The Markdown of `document`: the name and contact line, then each part that has something in it.
        public func markdown(for document: MarkdownPDF.Resume.Document) -> String {
            var writer = Writer(options: options)
            writer.render(document)
            return writer.output()
        }
    }
}

struct Writer {
    var options: MarkdownPDF.Resume.Template.Options
    var lines: [String] = []

    mutating func render(_ document: MarkdownPDF.Resume.Document) {
        heading(1, markdownText(document.basics.name))
        if let headline = document.basics.headline.cleanValue {
            heading(2, markdownText(headline))
        }
        contact(document.basics)
        paragraphs(document.summary)
        experience(document.experience)
        education(document.education)
        projects(document.projects)
        publications(document.publications)
        skills(document.skills)
        customSections(document.sections)

        if options.includeGeneratedNote {
            thematicBreak()
            line("*Generated from a structured resume template.*")
        }
    }

    func output() -> String {
        lines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines) + "\n"
    }

    mutating func contact(_ basics: MarkdownPDF.Resume.Document.Basics) {
        var parts: [String] = []
        if let email = basics.email.cleanValue {
            // The address itself is the link text, so it is readable on paper. It
            // is an address, not prose, so it is never read as Markdown.
            let address = email.hasPrefix("mailto:") ? String(email.dropFirst("mailto:".count)) : email
            parts.append("[\(plainText(address))](\(markdownDestination("mailto:\(address)")))")
        }
        if let phone = basics.phone.cleanValue {
            parts.append(markdownText(phone))
        }
        if let location = basics.location.cleanValue {
            parts.append(markdownText(location))
        }
        parts.append(contentsOf: basics.links.map { link($0.label, url: $0.url) })

        guard !parts.isEmpty else {
            return
        }

        blank()
        line(parts.joined(separator: " | "))
    }

    mutating func paragraphs(_ values: [String]) {
        for value in values {
            guard let value = value.cleanValue else {
                continue
            }
            blank()
            line(markdownText(value))
        }
    }

    mutating func experience(_ values: [MarkdownPDF.Resume.Document.Experience]) {
        guard !values.isEmpty else {
            return
        }

        section("Experience")
        for item in values {
            let title = [
                linkedTitle(item.organization, url: item.url),
                "(\(markdownText(item.start)) - \(markdownText(item.end))), \(markdownText(item.title))",
            ].joined(separator: " ")
            heading(3, title)
            if let location = item.location.cleanValue {
                line(markdownText(location))
            }
            paragraphs([item.summary].compactMap(\.self))
            list(item.highlights)
            nestedProjects(item.projects)
            technologies(item.technologies)
        }
    }

    mutating func education(_ values: [MarkdownPDF.Resume.Document.Education]) {
        guard !values.isEmpty else {
            return
        }

        section("Education")
        for item in values {
            var title = markdownText(item.degree)
            if let field = item.field.cleanValue {
                title += " in \(markdownText(field))"
            }
            var subtitle = linkedTitle(item.institution, url: item.url)
            if let range = dateRange(start: item.start, end: item.end) {
                subtitle += " (\(range))"
            }
            heading(3, title)
            line(subtitle)
            list(item.details)
        }
    }

    mutating func projects(_ values: [MarkdownPDF.Resume.Document.Project]) {
        guard !values.isEmpty else {
            return
        }

        section("Projects")
        for item in values {
            project(item, level: 3)
        }
    }

    mutating func publications(_ values: [MarkdownPDF.Resume.Document.Publication]) {
        guard !values.isEmpty else {
            return
        }

        section("Publications")
        for item in values {
            var title = linkedTitle(item.title, url: item.url)
            let metadata = [item.venue.cleanValue, item.date.cleanValue]
                .compactMap(\.self)
                .map(markdownText)
                .joined(separator: ", ")
            if !metadata.isEmpty {
                title += " (\(metadata))"
            }
            heading(3, title)
            list(item.details)
        }
    }

    mutating func skills(_ values: [MarkdownPDF.Resume.Document.SkillGroup]) {
        let nonEmptyValues = values.filter { !$0.items.isEmpty }
        guard !nonEmptyValues.isEmpty else {
            return
        }

        section("Skills")
        var wroteGroup = false
        for group in nonEmptyValues {
            if wroteGroup {
                blank()
            }
            let items = group.items.map(markdownText).joined(separator: ", ")
            line("**\(markdownText(group.name)):** \(items)")
            wroteGroup = true
        }
    }

    mutating func customSections(_ values: [MarkdownPDF.Resume.Document.Section]) {
        for sectionValue in values {
            guard !sectionValue.entries.isEmpty else {
                continue
            }
            section(sectionValue.title)
            for entry in sectionValue.entries {
                var title = linkedTitle(entry.title, url: entry.url)
                if let subtitle = entry.subtitle.cleanValue {
                    title += " (\(markdownText(subtitle)))"
                }
                heading(3, title)
                list(entry.details)
                technologies(entry.technologies)
            }
        }
    }

    mutating func nestedProjects(_ values: [MarkdownPDF.Resume.Document.Project]) {
        for item in values {
            project(item, level: 4)
        }
    }

    mutating func project(_ item: MarkdownPDF.Resume.Document.Project, level: Int) {
        var title = linkedTitle(item.name, url: item.url)
        if let role = item.role.cleanValue {
            title += ", \(markdownText(role))"
        }
        heading(level, title)
        paragraphs([item.summary].compactMap(\.self))
        list(item.highlights)
        technologies(item.technologies)
    }

    mutating func technologies(_ values: [String]) {
        guard !values.isEmpty else {
            return
        }
        blank()
        line("**Technologies:** \(values.map(markdownText).joined(separator: ", "))")
    }

    mutating func list(_ values: [String]) {
        for value in values {
            guard let value = value.cleanValue else {
                continue
            }
            line("- \(markdownText(value))")
        }
    }

    mutating func section(_ title: String) {
        let sectionTitle = options.uppercaseSectionHeadings ? title.uppercased() : title
        heading(2, markdownText(sectionTitle))
    }

    mutating func heading(_ level: Int, _ text: String) {
        blank()
        line(String(repeating: "#", count: level) + " " + text)
    }

    mutating func thematicBreak() {
        blank()
        line("---")
    }

    mutating func blank() {
        if lines.last?.isEmpty == false {
            lines.append("")
        }
    }

    mutating func line(_ value: String) {
        lines.append(value)
    }

    func linkedTitle(_ title: String, url: String?) -> String {
        guard let url = url.cleanValue else {
            return markdownText(title)
        }
        return link(title, url: url)
    }

    func link(_ label: String, url: String) -> String {
        let text = markdownText(label)
        // Links do not nest: a Markdown label that holds a link keeps its own.
        if options.fieldSyntax == .markdown, text.contains("](") {
            return text
        }
        return "[\(text)](\(markdownDestination(url)))"
    }

    func dateRange(start: String?, end: String?) -> String? {
        let values = [start.cleanValue, end.cleanValue].compactMap(\.self)
        guard !values.isEmpty else {
            return nil
        }
        return values.map(markdownText).joined(separator: " - ")
    }

    /// The text of a field as one line of Markdown, under ``MarkdownPDF/Resume/Template/Options/fieldSyntax``.
    func markdownText(_ value: String) -> String {
        switch options.fieldSyntax {
        case .plainText:
            plainText(value)
        case .markdown:
            value.onOneLine().escapingInitialBlockMarker().escapingInitialMarkdownBlockMarker()
        }
    }

    /// The field with every Markdown character escaped.
    func plainText(_ value: String) -> String {
        var output = ""
        for character in value.onOneLine() {
            switch character {
            case "\\", "`", "*", "_", "[", "]", "(", ")", "<", ">", "!", "|", "~":
                output.append("\\")
                output.append(character)
            default:
                output.append(character)
            }
        }

        return output.escapingInitialBlockMarker()
    }

    func markdownDestination(_ value: String) -> String {
        var output = ""
        for scalar in value.unicodeScalars {
            switch scalar {
            case " ":
                output += "%20"
            case "\"":
                output += "%22"
            case "(":
                output += "%28"
            case ")":
                output += "%29"
            case "<":
                output += "%3C"
            case ">":
                output += "%3E"
            case "\\":
                output += "%5C"
            case "\n":
                output += "%0A"
            case "\r":
                output += "%0D"
            default:
                output.append(Character(scalar))
            }
        }
        return output
    }
}
