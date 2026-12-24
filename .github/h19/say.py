"""Temporary: lets the widget write the size it was given (the numbers alone) in the simulator's log."""
p = "Widget/TodaysPictureWidget.swift"
s = open(p).read()
a = "        let entries = WidgetData.entries(count: 7, box: context.displaySize)\n"
assert s.count(a) == 1
s = s.replace(a, a + """        let sizes = entries.map { "\\(Int($0.image?.size.width ?? 0))x\\(Int($0.image?.size.height ?? 0))" }.joined(separator: " ")
        os.Logger(subsystem: "h19", category: "w").notice("H19SIZE \\(context.family.description, privacy: .public) box \\(context.displaySize.width)x\\(context.displaySize.height) scale \\(UITraitCollection.current.displayScale) preview \\(context.isPreview) pictures \\(sizes, privacy: .public)")
""").replace("import AMCore\n", "import AMCore\nimport os\n")
open(p, "w").write(s)
