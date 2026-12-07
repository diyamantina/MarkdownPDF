struct PDFTaggedContentBuilder {
    private var elements: [PDFTaggedContent.Element] = [
        PDFTaggedContent.Element(
            id: 0,
            role: .document,
            parentID: nil,
            kids: [],
            attributes: PDFTaggedContent.Attributes(),
        ),
    ]
    private var elementStack: [Int] = [0]
    private var nextMCIDByPage: [Int: Int] = [:]
    private var marksByPage: [Int: [PDFTaggedContent.Mark]] = [:]

    mutating func beginElement(
        role: PDFTaggedContent.Role,
        attributes: PDFTaggedContent.Attributes = PDFTaggedContent.Attributes(),
    ) -> Int {
        let parentID = elementStack.last ?? 0
        let id = elements.count
        elements.append(
            PDFTaggedContent.Element(
                id: id,
                role: role,
                parentID: parentID,
                kids: [],
                attributes: attributes,
            ),
        )
        elements[parentID].kids.append(.element(id))
        elementStack.append(id)
        return id
    }

    mutating func endElement(_ id: Int) {
        guard elementStack.last == id, elementStack.count > 1 else {
            return
        }
        elementStack.removeLast()
    }

    mutating func markCurrentElement(onPage pageIndex: Int) -> (role: PDFTaggedContent.Role, mcid: Int)? {
        guard let elementID = elementStack.last, elementID != 0 else {
            return nil
        }

        let mcid = nextMCIDByPage[pageIndex] ?? 0
        nextMCIDByPage[pageIndex] = mcid + 1
        let mark = PDFTaggedContent.Mark(pageIndex: pageIndex, mcid: mcid, elementID: elementID)
        elements[elementID].kids.append(.mark(mark))
        marksByPage[pageIndex, default: []].append(mark)
        return (role: elements[elementID].role, mcid: mcid)
    }

    /// Adds an object reference to a link annotation as the next kid of the element on top of the stack.
    mutating func addAnnotation(_ annotation: PDFTaggedContent.AnnotationRef) {
        guard let elementID = elementStack.last, elementID != 0 else {
            return
        }
        elements[elementID].kids.append(.annotation(annotation))
    }

    /// `pageCount` is the number of pages of the document: the keys of the annotations in the parent tree start after the pages' keys.
    func build(language: String, pageCount: Int) -> PDFTaggedContent {
        let marks = marksByPage.mapValues { marks in
            marks.sorted { $0.mcid < $1.mcid }
        }
        let base = max(pageCount, (marks.keys.max() ?? -1) + 1)
        var keys: [PDFTaggedContent.AnnotationRef: Int] = [:]
        var owners: [PDFTaggedContent.AnnotationOwner] = []
        for element in elements {
            for case let .annotation(annotation) in element.kids {
                let key = base + owners.count
                keys[annotation] = key
                owners.append(PDFTaggedContent.AnnotationOwner(key: key, elementID: element.id))
            }
        }
        return PDFTaggedContent(
            language: language,
            elements: elements,
            marksByPage: marks,
            annotationKeyBase: base,
            annotationKeys: keys,
            annotationOwners: owners,
        )
    }
}
