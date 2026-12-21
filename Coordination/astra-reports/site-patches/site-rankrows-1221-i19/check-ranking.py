"""Run with the original and patched Canon HTML files, in that order."""
import re
import sys
from pathlib import Path

before, after = (Path(p).read_text(encoding="utf-8") for p in sys.argv[1:])
def table(html):
    match = re.search(r'<details class="tablewrap">(.*?)</details>', html, re.S)
    return match.group(1)

def cells(group, tag):
    return re.findall(r'<'+tag+r'\b[^>]*>(.*?)</'+tag+'>', group, re.S)

a, b = table(before), table(after)
assert cells(a, "summary") == cells(b, "summary")
assert re.search(r'</summary>\s*<table role="table">', b)
assert b.count('role="table"') == 1 and b.count('role="rowgroup"') == 2
heads = cells(a, "th")
assert len(heads) == 8 and heads == cells(b, "th")
for n, name in enumerate(heads, 1):
    assert f'<th role="columnheader" scope="col" id="rank-col-{n}">{name}</th>' in b
    assert after.count(f'id="rank-col-{n}"') == 1
    assert f'td:nth-child({n})>span[aria-hidden]::before{{content:"{name}"}}' in after
original, actual = cells(a, "tr"), cells(b, "tr")
assert len(actual) == len(original) == 71
assert b.count('role="row"') == 71
for left, right in zip(original[1:], actual[1:]):
    values = cells(left, "td")
    assert len(values) == 8
    expected = ''.join(f'<td role="cell" headers="rank-col-{n}">{v}<span aria-hidden="true"></span></td>'
                       for n,v in enumerate(values,1))
    assert right == expected
assert re.sub(r"<[^>]*>|\s", "", a) == re.sub(r"<[^>]*>|\s", "", b)
assert cells(before, "script") == cells(after, "script")
assert '.tablewrap{overflow-x:auto}' not in after
css = after.split('/* Keep the original path')[1].split('@media (max-width:680px)')[0]
base = css.split('@container')[0]
assert '.tablewrap table{width:100%;min-width:0;margin-left:0}' in base
assert '.tablewrap thead{display:block;width:1px;height:1px;overflow:hidden;clip-path:inset(50%)}' in base
assert 'display:grid;grid-template-columns:minmax(0,1fr)' in base
assert 'pointer-events:none' in base and 'order:-1' in base
assert 'position:sticky' not in css and 'max-width:' not in css
assert 'overflow-wrap:normal;word-break:normal' in base and css.count('overflow-wrap:anywhere') == 1
assert '.tablewrap td:nth-child(3),.tablewrap td:nth-child(4){grid-column:1 / -1;overflow-wrap:anywhere}' in base
assert css.count('::before{content:') == 8
assert css.count('.tablewrap thead') == 1
assert 'grid-template-columns:repeat(2,minmax(0,1fr))' in css
assert 'grid-template-columns:repeat(4,minmax(0,1fr))' in css
assert '.tablewrap tbody td:nth-child(-n+4){grid-column:span 2}' in css
assert 'grid-template-columns:6rem minmax(0,1fr)' in css
assert 'container:rankings / inline-size' in base
assert re.findall(r'@container rankings \(min-width:(\d+)rem\)', css) == ['14','32','54']
print("70 rows, 560 cells, 8 original headings, disclosure, data order and scripts preserved")

# The app stores each element as a path of child element indexes. Appending
# aria-hidden spans after text must not change any legacy path or text value.
from html.parser import HTMLParser
class Paths(HTMLParser):
    def __init__(self):
        super().__init__()
        self.nodes = {}
        self.path = ()
        self.next_index = [0]
    def handle_starttag(self, name, attrs):
        self.path += (self.next_index[-1],)
        self.next_index[-1] += 1
        self.next_index.append(0)
        self.nodes[self.path] = [name, ""]
    def handle_data(self, value):
        if self.path:
            self.nodes[self.path][1] += value
    def handle_endtag(self, name):
        assert self.nodes[self.path][0] == name
        self.path = self.path[:-1]
        self.next_index.pop()

old, new = Paths(), Paths()
old.feed(a)
new.feed(b)
assert not old.path and not new.path
for path, value in old.nodes.items():
    assert new.nodes[path] == value
added = set(new.nodes) - set(old.nodes)
assert len(added) == 560
assert all(new.nodes[p] == ['span',''] and old.nodes[p[:-1]][0]=='td' for p in added)
print(len(old.nodes), "legacy element paths and direct text unchanged")
