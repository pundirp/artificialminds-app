"""python3 check-books.py ORIGINAL_HTML PATCHED_HTML"""
import re
import sys
from html.parser import HTMLParser
from pathlib import Path


class Table(HTMLParser):
    def __init__(self, page):
        super().__init__()
        self.rows = []
        self.attrs = []
        self.labels = []
        self.in_cell = False
        self.feed(page)

    def handle_starttag(self, tag, attrs):
        a = dict(attrs)
        if tag == "tr":
            self.rows.append([])
        if tag in ("th", "td"):
            self.in_cell = True
            self.rows[-1].append("")
            self.attrs.append(a)
        if "book-label" in a.get("class", "").split():
            assert a["aria-hidden"] == "true"
            self.labels.append(a["data-h"])

    def handle_endtag(self, tag):
        if tag in ("th", "td"):
            self.in_cell = False

    def handle_data(self, text):
        if self.in_cell:
            self.rows[-1][-1] += text


old, new = [Path(x).read_text(encoding="utf-8") for x in sys.argv[1:]]
def split(page):
    start = page.index("<div class=\"scroll", page.index(">The three books</h4>"))
    end = page.index("</table></div>", start) + len("</table></div>")
    return page[:start], page[start:end], page[end:]


a, b, c = split(old)
d, e, f = split(new)
assert c == f
assert a == d[:d.index("/* Only the three-book table.")] + d[d.index("/* A note above the runs table"):]
before, after = Table(b), Table(e)
assert before.rows == after.rows
assert [len(row) for row in after.rows] == [4, 4, 4, 4]
assert after.labels == after.rows[0] * 3
assert [row[-2:] for row in after.rows[1:]] == [["1,900", "100"], ["770", "40"], ["2,349", "123"]]
assert e.count('role="row"') == 4 and e.count('role="rowgroup"') == 2
assert e.count('role="table"') == 1
for i, head in enumerate(after.attrs[:4]):
    assert head["scope"] == "col" and head["role"] == "columnheader"
    assert new.count('id="' + head["id"] + '"') == 1
    for cell in after.attrs[4+i::4]:
        assert cell["role"] == "cell" and cell["headers"] == head["id"]
assert "@container (max-width:28rem)" in d
assert ".book-table td:nth-child(-n+2){grid-column:1 / -1}" in d
assert "grid-template-columns:repeat(2,minmax(0,1fr))" in d
print("Three books, 12 values, 4 headings, 12 label associations and surrounding content verified")
