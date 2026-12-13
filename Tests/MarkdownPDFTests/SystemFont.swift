import Foundation
import Testing

/// A font of macOS that some tests need and the repository cannot hold. A test that needs one carries its
/// `installed` trait, so a machine without the font reports the test as skipped with the reason, never as passed.
/// This is the one place in the test target that names a system font path.
enum SystemFont: CaseIterable {
    case arial
    case hiragino
    case stixGeneral

    var path: String {
        switch self {
        case .arial: "/System/Library/Fonts/Supplemental/Arial.ttf"
        case .hiragino: "/System/Library/Fonts/Hiragino Sans GB.ttc"
        case .stixGeneral: "/System/Library/Fonts/Supplemental/STIXGeneral.otf"
        }
    }

    var installed: ConditionTrait {
        .enabled(if: FileManager.default.fileExists(atPath: path), "needs the font at \(path)")
    }

    /// Throws when the font is absent, so a test that lacks the trait fails instead of passing.
    func data() throws -> Data {
        try Data(contentsOf: URL(fileURLWithPath: path))
    }
}
