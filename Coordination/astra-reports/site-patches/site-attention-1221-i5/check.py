"""Run after applying both patches to a temporary source copy. No network."""
import re
import sys
from pathlib import Path

old, new = [Path(p).read_text() for p in sys.argv[1:]]
# Ignore styles and markup spacing, require identical words and unchanged diagrams.
def text(source):
    main = source.split('<main', 1)[1].split('>', 1)[1].split('</main>', 1)[0]
    return ' '.join(re.sub('<[^>]+>', ' ', main).split())

assert text(old) == text(new)
assert re.findall(r'<svg\b.*?</svg>', old, re.S) == re.findall(r'<svg\b.*?</svg>', new, re.S)
assert '<meta name="viewport" content="width=device-width, initial-scale=1.0">' in new
assert new.count('id="layer-three-caption"') == 1
assert 'class="layer-pan" tabindex="0" role="region" aria-labelledby="layer-three-caption"' in new
assert '.fig.mid .layer-pan svg { min-width: max(560px, 33rem); max-width: none; }' in new
assert '.head-n { font-size: 9px;' in new
assert 'grid-template-areas: "id" "slab" "use"' in new
assert '.fig.mats-fig { container-type: inline-size; }' in new
assert '@container (max-width: 32rem)' in new
assert '.mats .mslab { width: min(100%, 10.75rem);' in new
assert 'calc(100% * 96.5 / 145)' in new
assert '.ff .mrow:first-child .mslab svg { width: 100%; }' in new
slabs = re.findall(r'<div class="mslab"><svg viewBox="0 0 ([0-9.]+) ', new)
assert [float(n) for n in slabs] == [96.5] * 4 + [145, 96.5]
# Arithmetic checks, not browser layout measurements.
checks = 0
for column in (240, 288, 343, 361, 375, 398, 528, 620, 714):
    for rem in (15, 17, 17.5, 19, 22.95, 25.65, 34):
        art = max(column, 560, rem * 33)
        assert 9 * art / 420 >= 12
        if column <= 32 * rem:
            for slab in slabs:
                width = min(column, 10.75 * rem) * float(slab) / 145
                assert width <= column + .001
                assert width >= float(slab)
        checks += 1
print(f'{checks} geometry combinations. Words and SVGs unchanged.')
