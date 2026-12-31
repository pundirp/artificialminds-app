from pathlib import Path
project = Path('project.yml')
s = project.read_text().replace('      - path: App\n', '      - path: App\n      - path: Gloss.icon\n        type: file\n        buildPhase: resources\n').replace('APPICON_NAME: AppIcon','APPICON_NAME: Gloss')
assert 'path: Gloss.icon' in s
project.write_text(s.replace('TEST_TARGET_NAME: ArtificialMinds','TEST_TARGET_NAME: ArtificialMinds\n        GENERATE_INFOPLIST_FILE: YES'))
