extension String {
    /// The address when it may be a link; nil when it is empty or would run something instead of leading somewhere.
    ///
    /// `javascript:`, `vbscript:` and `data:` are no links. Readers of addresses pass over blanks and controls and do not mind capitals, so
    /// "java\nscript:" and "JavaScript:" are the same. Every other scheme, also an unknown one such as `doc:`, is a link.
    var linkAddress: String? {
        guard !isEmpty else {
            return nil
        }
        var scheme = ""
        for scalar in unicodeScalars where !scalar.isPassedOverInAddress {
            if scalar == ":" {
                return ["javascript", "vbscript", "data"].contains(scheme) ? nil : self
            }
            // The longest of the three has ten letters.
            guard scalar.isASCII, scheme.count < 10 else {
                return self
            }
            scheme += String(scalar).lowercased()
        }
        return self
    }

    /// Whether an address that stands for itself, as `<https://a.b>` does, leads somewhere a reader of PDF files can go.
    ///
    /// Any word of two letters and a colon makes such an address in CommonMark, so `<doc:Article>`, `<std::vector>` and `<Key:Value>` in a sentence are
    /// some. They are words here, see ``MarkdownPDF/Input/Inline/words(ofLink:to:)``. An address with "//" is always a link, and so is one that has words of its own,
    /// `[Open](my-app:1)`: its writer asked
    /// for it.
    var leadsSomewhereByItself: Bool {
        guard let colon = firstIndex(of: ":") else {
            return true
        }
        return self[colon...].hasPrefix("://") || ["mailto", "tel", "sms", "facetime", "xmpp", "geo", "magnet"].contains(self[..<colon].lowercased())
    }
}

extension MarkdownPDF.Input.Inline {
    /// The words of a link on the page. What stands in angle brackets and leads nowhere, `<std::vector>`, keeps its brackets: it is drawn as it is
    /// written.
    static func words(ofLink children: [Self], to destination: String) -> [Self] {
        guard children == [.text(destination)], destination.linkAddress == nil || !destination.leadsSomewhereByItself else {
            return children
        }
        return [.text("<\(destination)>")]
    }
}

private extension Unicode.Scalar {
    var isPassedOverInAddress: Bool {
        switch properties.generalCategory {
        case .control, .format, .spaceSeparator, .lineSeparator, .paragraphSeparator: true
        default: false
        }
    }
}
