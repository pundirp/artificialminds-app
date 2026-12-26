#!/usr/bin/env python3
"""The five sheets are built of the shared parts, and of nothing of their own in their place.

  python3 Tests/sheets/check_sheets.py

App/Support/SheetParts.swift holds each part once: the header, the title, the search field, the heading, the row, the grey
line and the card, with every size, colour, space and corner. This reads the code of the Menu, Contents, Search, Share and
Settings and fails when one of them leaves a part out, or sets a font, a colour, a space or a corner by itself, and when
Settings has a hair line. What a sheet
may do all the same stands in ALLOWED, each line with its reason. Python 3 standard library only.
"""
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
PARTS = "App/Support/SheetParts.swift"
SHEETS = {
    "Menu": ([("App/Shell/ReadingMenu.swift", "ReadingMenu"), ("App/Shell/ReadingMenu.swift", "ArticleMap"),
              ("App/Shell/MenuCards.swift", "MenuCards"), ("App/Shell/MenuCards.swift", "LoadMore")],
             ["SheetHeader", "SearchField", "SheetHeading", "SheetRow", "ArticleCard"]),
    "Contents": ([("App/Reader/ContentsSheet.swift", "ContentsSheet")],
                 ["SheetHeader", "SheetTitle", "SheetHeading", "SheetRow", "ArticleCard"]),
    "Search": ([("App/Search/SearchView.swift", "SearchContent"), ("App/Search/SearchRows.swift", "SearchItemRow"),
                ("App/Search/SearchRows.swift", "SiteMapList")],
               ["SheetHeader", "SearchField", "SheetLabel", "SheetHeading", "SheetRow", "ArticleCard", "SecondaryText"]),
    "Share": ([("App/Support/SharePanel.swift", "SharePanelView"), ("App/Support/SharePanel.swift", "ShareRow")],
              ["SheetHeader", "SheetTitle", "SheetRow", "ArticleCard"]),
    "Settings": ([("App/Settings/SettingsView.swift", "SettingsView"), ("App/Settings/SettingsView.swift", "NavRowLabel"),
                  ("App/Settings/SettingsView.swift", "NavRow"), ("App/Settings/SettingsView.swift", "KeepRow")],
                 ["SheetHeader", "SheetTitle", "SheetHeading", "SheetRow", "SheetSlider", "SheetPreview", "SecondaryText"]),
}
OWN = {
    "a font": r"Theme\.(?:serif|sans)|\.font\(|\.italic\(|\bSmallCapsLabel\b",
    "a colour": r"\bColor\((?!s)|Theme\.(?:ink|inkSoft|grey|hair|red|tint)\b",
    "a space": r"\.padding\([^()]*(?<![\w.])(?!0\b)\d",
    "a corner or a card": r"cornerRadius|CornerRadius: *\d|\.siteCard(?:Look)?\(|SiteCard\.(?:border|tile|corner)",
}
# Settings has no hair line: space parts its sections (the owner, 26 December 2026).
LINES = r"\bSheetRow\((?![^\n]*\brule: false)|\bSheetRule\b|\bDivider\("
ALLOWED = {
    ".font(.system(size: 1)).opacity(0.01)": "Settings: the trace that a screen test reads, which nobody sees",
    ".tint(Theme.ink)": "Settings: the bar that shows how far a Keep has come, and the system's own controls",
    ".underline(color: Theme.hair)": "Search: the line under Show 9 more",
    ".bold().foregroundStyle(Theme.ink)": "Search: the typed word in a sentence",
    "Theme.ink.opacity(sheet && state.up ? 0.04 : 0)": "Share: the veil over the page",
    "topLeadingRadius: corner, bottomLeadingRadius: sheet ? 0 : corner": "Share: the panel's corners, SheetGrid.corner",
    "bottomTrailingRadius: sheet ? 0 : corner, topTrailingRadius: corner": "Share: the panel's corners, SheetGrid.corner",
    ".shadow(color: Theme.ink.opacity(0.08), radius: 12, y: 8)": "Share: the panel's shadow on the page",
    "configuration.label.font(SheetType.label.font)": "Menu: Load more in the label's own font, whose letters its chevron follows",
    ".foregroundStyle(configuration.isPressed || moment != nil ? Theme.ink : Theme.grey)": "Menu: Load more is in ink under a finger",
    ".padding(.horizontal, 12)": "Menu: a finger's room at the sides of Load more",
}


def code(path):
    text = open(os.path.join(ROOT, path), encoding="utf-8").read()
    return re.sub(r"(?m)(^|[^:\"])//.*$", r"\1", text)


def struct(path, name):
    """The code of a struct, by its braces."""
    text = code(path)
    m = re.search(r"\bstruct %s\b[^{]*\{" % name, text)
    if not m:
        return None
    depth, i = 1, m.end()
    while depth and i < len(text):
        depth += {"{": 1, "}": -1}.get(text[i], 0)
        i += 1
    return text[m.start():i]


def main():
    bad, used = [], set()
    parts = code(PARTS)
    for name in sorted({p for _, ps in SHEETS.values() for p in ps}):
        n = len(re.findall(r"\bstruct %s\b" % name, parts))
        if n != 1:
            bad.append(f"{PARTS}: {name} is there {n} times, and it must be there once")
    for sheet, (places, needs) in SHEETS.items():
        whole = ""
        for path, name in places:
            body = struct(path, name)
            if body is None:
                bad.append(f"{sheet}: {name} is not in {path} any more. Name the struct that draws it now")
                continue
            whole += body
            for line in ALLOWED:
                if line in body:
                    used.add(line)
                    body = body.replace(line, "")
            for what, pattern in OWN.items():
                for m in re.finditer(pattern, body):
                    line = body[body.rfind("\n", 0, m.start()) + 1:].split("\n", 1)[0].strip()
                    bad.append(f"{sheet}: {name} in {path} sets {what} by itself: {line[:140]}")
        if sheet == "Settings":
            for m in re.finditer(LINES, whole):
                bad.append(f"{sheet}: a hair line stands in it: {whole[m.start():].split(chr(10), 1)[0].strip()[:140]}")
        for part in needs:
            if not re.search(r"\b%s\s*[({]" % part, whole):
                bad.append(f"{sheet}: it has no {part}, the shared part for that")
    for line in ALLOWED:
        if line not in used:
            bad.append(f"ALLOWED in this file names a line that no sheet has any more: {line}")
    for b in bad:
        print("FAIL", b)
    if bad:
        return 1
    print(f"OK: {len(SHEETS)} sheets are built of the shared parts alone")
    return 0


if __name__ == "__main__":
    sys.exit(main())
