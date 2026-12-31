from pathlib import Path
project = Path('project.yml')
s = project.read_text().replace('      - path: App\n', '      - path: App\n      - path: Gloss.icon\n        type: file\n        buildPhase: resources\n').replace('APPICON_NAME: AppIcon','APPICON_NAME: Gloss')
assert 'path: Gloss.icon' in s
project.write_text(s.replace('TEST_TARGET_NAME: ArtificialMinds','TEST_TARGET_NAME: ArtificialMinds\n        GENERATE_INFOPLIST_FILE: YES'))
# Only this disposable simulator checkout can select the old opening.
src = Path('App/Support/Opening.swift')
s = src.read_text().replace('if TestSwitch.openingAt.map({ $0 >= 0 }) ?? TestSwitch.force("SLOWOPENING")', 'if Self.baseline || (TestSwitch.openingAt.map({ $0 >= 0 }) ?? TestSwitch.force("SLOWOPENING"))')
s = s.replace('private var slow: Double {','private static let baseline = Bundle.main.object(forInfoDictionaryKey: "AMNoArrival") != nil\n    private var slow: Double { if Self.baseline { return 1 }; return')
assert 'if Self.baseline ||' in s
src.write_text(s)
