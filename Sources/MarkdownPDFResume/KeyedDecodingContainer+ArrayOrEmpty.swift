import Foundation

extension KeyedDecodingContainer {
    func decodeArrayIfPresent<Element: Decodable>(
        _: Element.Type,
        forKey key: Key,
    ) throws -> [Element] {
        try decodeIfPresent([Element].self, forKey: key) ?? []
    }
}
