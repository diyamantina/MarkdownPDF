extension MarkdownPDF.Bidi {
    /// The property Bidi_Class of a scalar, with the names of the Unicode Character Database.
    enum Class {
        case leftToRight, rightToLeft, arabicLetter
        case europeanNumber, europeanSeparator, europeanTerminator, arabicNumber, commonSeparator, nonspacingMark, boundaryNeutral
        case paragraphSeparator, segmentSeparator, whitespace, otherNeutral
        case leftToRightEmbedding, leftToRightOverride, rightToLeftEmbedding, rightToLeftOverride, popDirectionalFormat
        case leftToRightIsolate, rightToLeftIsolate, firstStrongIsolate, popDirectionalIsolate

        init(_ scalar: UnicodeScalar) {
            let classes = Tables.classes
            var low = 0
            var high = classes.count
            while high - low > 1 {
                let middle = (low + high) / 2
                if classes[middle].start <= scalar.value {
                    low = middle
                } else {
                    high = middle
                }
            }
            self = classes[low].class
        }

        var opensIsolate: Bool {
            self == .leftToRightIsolate || self == .rightToLeftIsolate || self == .firstStrongIsolate
        }

        var isIsolateControl: Bool {
            opensIsolate || self == .popDirectionalIsolate
        }

        /// What rules N1 and N2 give a direction to.
        var isNeutral: Bool {
            self == .paragraphSeparator || self == .segmentSeparator || self == .whitespace || self == .otherNeutral || isIsolateControl
        }

        /// The direction for its neighbours once the rules for numbers are through: a number counts as text from right to left.
        var strongDirection: Class? {
            switch self {
            case .leftToRight: .leftToRight
            case .rightToLeft, .europeanNumber, .arabicNumber: .rightToLeft
            default: nil
            }
        }
    }
}
