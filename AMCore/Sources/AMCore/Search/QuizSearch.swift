extension SearchIndex.Page {
    /// Global Search opens a fresh quiz. Only the reader can choose Reveal.
    public mutating func omitQuizReveal() {
        guard kind == "experiment", id == "c03-two-reports" else { return }
        // Keep filtering the joined placeholder score even when the heading is missing.
        sentences.removeAll { $0.text.hasPrefix("Your score: 0 of ") }
        guard let reveal = headings.firstIndex(where: { $0.anchor == "after" }) else { return }

        // The explanation, source and transient bar labels all target the hidden section.
        headings.remove(at: reveal)
        sentences.removeAll { $0.heading == reveal }
        for i in sentences.indices where sentences[i].heading > reveal {
            sentences[i].heading -= 1
        }
    }
}
