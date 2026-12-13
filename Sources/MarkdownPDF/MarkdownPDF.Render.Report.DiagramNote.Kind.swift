public extension MarkdownPDF.Render.Report.DiagramNote {
    /// What was left out or flagged.
    enum Kind: Equatable, Sendable {
        /// A `classDef` property the engine does not draw (`font-weight`, `stroke-dasharray`, ...): `name` is the property.
        case unknownProperty
        /// A `classDef` value that is not a colour (`fill`, `stroke`, `color`) or a width (`stroke-width`): `name` is the property.
        case invalidValue
        /// A `class` line names a class no `classDef` defines: `name` is the class.
        case undefinedClass
        /// A `class` line names a node the diagram does not have: `name` is the node.
        case undefinedNode
        /// The text colour of a node on its fill is below the contrast ratio of 4.5: `name` is the node, `detail` the ratio.
        case lowContrast
    }
}
