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
assert b.index("</summary>") < b.index('<div class="rankings">') < b.index("<table")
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
    expected = ''.join(f'<td role="cell" headers="rank-col-{n}"><span aria-hidden="true"></span>{v}</td>'
                       for n,v in enumerate(values,1))
    assert right == expected
assert re.sub(r"<[^>]*>|\s", "", a) == re.sub(r"<[^>]*>|\s", "", b)
assert cells(before, "script") == cells(after, "script")
assert '.tablewrap{overflow-x:auto}' not in after
assert '.rankings table{min-width:0;overflow-wrap:anywhere}' in after
assert '.rankings thead{position:sticky;top:0;' in after
assert '.rankings td:nth-child(3),.rankings td:nth-child(4){grid-column:1 / -1}' in after
assert 'grid-template-columns:repeat(2,minmax(0,1fr))' in after
assert 'grid-template-columns:6rem minmax(0,1fr)' in after
assert 'container:rankings / inline-size' in after
for bound in ('max-width:12rem','min-width:32rem','max-width:52rem'):
    assert bound in after
print("70 rows, 560 cells, 8 original headings, disclosure, data order and scripts preserved")
