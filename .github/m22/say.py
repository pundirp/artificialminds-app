"""Scratch: lets the widget write its size, its memory and its picture's title in the simulator's log."""
p = "Widget/TodaysPictureWidget.swift"
s = open(p).read()
def put(a, b):
    global s
    assert s.count(a) == 1, a
    s = s.replace(a, b)
put("        let entries = WidgetData.entries(kind, size: size)\n", """        let entries = WidgetData.entries(kind, size: size)
        m22("timeline", kind, size, entries, false)
        DispatchQueue.global().asyncAfter(deadline: .now() + 3) { m22("later", kind, size, [], false) }
""")
put("        guard !context.isPreview else {\n", "        guard !context.isPreview else {\n            m22(\"timeline\", kind, size, [], true)\n")
put("        // The list where people add widgets always", "        m22(\"snapshot\", kind, size, [], context.isPreview)\n        // The list where people add widgets always")
put("import AMCore\n", "import AMCore\nimport os\n")
s += """
func m22(_ when: String, _ kind: WidgetPosters.Kind, _ size: CGSize, _ entries: [TodayEntry], _ preview: Bool) {
    var i = task_vm_info_data_t()
    var c = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<integer_t>.size)
    _ = withUnsafeMutablePointer(to: &i) { $0.withMemoryRebound(to: integer_t.self, capacity: Int(c)) { task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &c) } }
    let says = "M22SAY \\(kind.rawValue) \\(when)\\(preview ? " PREVIEW" : "") box \\(size.width)x\\(size.height) peak \\(i.ledger_phys_footprint_peak / 1024) KB group \\(SharedFolder.support != nil) first day \\(WidgetFirstDay.kept?.description ?? "none") days: \\(entries.map(\\.title).joined(separator: ", "))"
    os.Logger(subsystem: "m22", category: "w").notice("\\(says, privacy: .public)")
}
"""
open(p, "w").write(s)
