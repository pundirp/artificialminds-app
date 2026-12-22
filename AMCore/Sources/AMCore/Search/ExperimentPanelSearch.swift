extension SearchIndex.Page {
    /// Global Search opens each experiment in its initial state.
    public mutating func preparePanelResults() {
        guard kind == "experiment" else { return }
        switch id {
        case "c01-mirror-search":
            // Timed steps have no IDs. They inherit p-intro in the index, so the
            // anchor alone cannot tell them apart from the introduction. Stop at
            // its last visible sentence. If it changes, keep the title searchable.
            headings.removeAll()
            guard let intro = anchors.firstIndex(of: "p-intro"),
                  let end = sentences.firstIndex(where: {
                      $0.anchor == intro && $0.text == "It is only you, and this."
                  }) else {
                sentences.removeAll()
                return
            }
            sentences = Array(sentences[...end].prefix { $0.anchor == intro && $0.heading < 0 })
        case "c08-where-light-begins":
            // A label also occurs in the introduction. Keep the column's scope
            // when the generated link gives only the label or no link at all.
            guard let row = anchors.firstIndex(of: "row") else { return }
            for i in sentences.indices where sentences[i].anchor == row {
                switch sentences[i].landing {
                case .range("", let prefix, let first, let last):
                    sentences[i].landing = .range(id: "row", prefix: prefix, first: first, last: last)
                case .literal(""), nil:
                    sentences[i].landing = .range(id: "row", prefix: "", first: sentences[i].text.split(separator: " ").count, last: 0)
                default:
                    break
                }
            }
        default:
            break
        }
    }
}
