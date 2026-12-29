"""Scratch: lets the widget write its size and its memory (numbers alone) in the simulator's log."""
p = "Widget/TodaysPictureWidget.swift"
s = open(p).read()
a = "            let entries = WidgetData.entries(kind, size: size)\n"
assert s.count(a) == 1
s = s.replace(a, """            m22("before", kind, size, [])
            let entries = WidgetData.entries(kind, size: size)
            m22("read", kind, size, entries)
            Task { @MainActor in for s in [1, 3] { try? await Task.sleep(for: .seconds(s)); m22("later", kind, size, []) } }
""").replace("import AMCore\n", "import AMCore\nimport os\n") + """
func m22(_ when: String, _ kind: WidgetPosters.Kind, _ size: CGSize, _ entries: [TodayEntry]) {
    var i = task_vm_info_data_t()
    var c = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<integer_t>.size)
    _ = withUnsafeMutablePointer(to: &i) { $0.withMemoryRebound(to: integer_t.self, capacity: Int(c)) { task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &c) } }
    if when == "before", let f = UIFont(name: "IowanOldStyle-Roman", size: 100) {
        let h = NSAttributedString(string: "Hp", attributes: [.font: f]).size().height
        let r = MainActor.assumeIsolated { ImageRenderer(content: Text(verbatim: "Hp").font(.custom("Iowan Old Style", fixedSize: 100)).fixedSize()).uiImage?.size.height ?? 0 }
        os.Logger(subsystem: "m22", category: "w").notice("M22SAY font asc \(f.ascender) desc \(f.descender) lead \(f.leading) line \(f.lineHeight) string \(h) text \(r)")
    }
    let pictures = entries.map { "\\(Int(($0.image?.size.width ?? 0) * ($0.image?.scale ?? 1)))x\\(Int(($0.image?.size.height ?? 0) * ($0.image?.scale ?? 1)))" }.joined(separator: " ")
    let says = "M22SAY \\(kind.rawValue) \\(when) box \\(size.width)x\\(size.height) days \\(entries.count) now \\(i.phys_footprint / 1024) KB peak \\(i.ledger_phys_footprint_peak / 1024) KB pictures \\(pictures)"
    os.Logger(subsystem: "m22", category: "w").notice("\\(says, privacy: .public)")
}
"""
open(p, "w").write(s)
