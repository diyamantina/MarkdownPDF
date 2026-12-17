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
}

private extension Unicode.Scalar {
    var isPassedOverInAddress: Bool {
        switch properties.generalCategory {
        case .control, .format, .spaceSeparator, .lineSeparator, .paragraphSeparator: true
        default: false
        }
    }
}
