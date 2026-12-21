"""Compare the same Canon revision before and after this CSS change."""
import re
import sys
from pathlib import Path

a, b = [Path(p).read_text(encoding="utf-8") for p in sys.argv[1:]]
old = ".mini-top{display:flex;align-items:center;gap:.5rem;margin-bottom:.6rem}"
left, right = a.split(old)
assert b.startswith(left) and b.endswith(right)
delta = b[len(left):-len(right)]
assert 'flex-wrap:wrap' in delta and 'flex:none' in delta
assert 'repeat(auto-fill,minmax(min(100%,max(10rem,var(--card-floor,0%))),1fr))' in delta
assert 'font-size' not in delta and 'overflow:hidden' not in delta
assert delta.count('(')==delta.count(')') and delta.count('{')==delta.count('}')
assert re.search(r'<div class="controls"[^>]*>.*?</div>\s*<div class="grid">',b,re.S)
for width, floor in [(460,100),(680,45),(1100,30)]:
    assert f'@media (max-width:{width}px){{.grid{{--card-floor:{floor}%}}}}' in delta
cards = re.findall(r'<div class="mini-top">\s*<span class="rank-num">(\d+)</span>\s*<span class="kind-chip">(\w+)</span>\s*<span class="year">(\d{4})</span>', b)
assert [int(n) for n,_,_ in cards] == list(range(21,71))
assert all(k in ("fiction","nonfiction") for _,k,_ in cards)
print("50 complete rank, kind and year groups, all markup and scripts identical")
