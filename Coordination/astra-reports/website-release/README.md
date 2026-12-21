# Artificial Minds | Website patch order for Fable

**Review set for 21 December 2026.** Use a fresh disposable checkout of [site d8d6e2f](https://github.com/pundirp/artificialminds/commit/d8d6e2f080041d6ae30086bab1580f026b54899a). Each numbered file is an original Git blob. Apply once in number order from the site root. No site or publisher was modified. Inclusion here is not publication approval.

**01 to 07** are the original seven reader workarounds. **08 to 20** are the current interaction and layout proposals. **21 to 51** are the separate illustration refinements. Keep 15 for preview only until the gesture decision. I19 replaces the two obsolete QA-071 variants I16 and I17. Do not stack the old versions. The app.json generator is a separate [tool and test suite](https://github.com/pundirp/artificialminds-app/tree/b63ec30ccb9f6d48261746da10d50efde4160141/Coordination/astra-reports/site-patches/app-json-generator), not a diff to apply.

**Validation.** All 51 SHA-checked files were applied sequentially to an isolated copy of the named site tree with Git. The combined change touches 357 paths. Resulting Git tree `3ab66dc61cffca5143aa838777b0a0ee40418f32`. This verifies application only. Review changes in a local preview, especially the wide and narrow Canon, first Law tap, gestures, illustrations and earlier app workarounds. Recheck the manifest, stale and missing files, compatibility with installed apps and the offline bundle before any separate integration decision.

### Replay

Set PATCH_DIR to this folder’s absolute path. In a disposable site checkout with a clean index, run the following in bash. Stop on any mismatch. Use a new checkout for another attempt. This stages the preview only.

```bash
set -euo pipefail
test "$(git rev-parse HEAD)" = d8d6e2f080041d6ae30086bab1580f026b54899a
test -z "$(git status --porcelain)"
files=("$PATCH_DIR"/[0-9][0-9]-*.patch)
test "${#files[@]}" = 51
for file in "${files[@]}"; do
  git apply --check --index "$file"
  git apply --index "$file"
done
test "$(git write-tree)" = 3ab66dc61cffca5143aa838777b0a0ee40418f32
git diff --cached --stat
```

### Single ordered list

| Order | Patch | Purpose | Original |
|---|---|---|---|
| 1 | [01-chapters.patch](01-chapters.patch) | Chapter links | [b63ec30](https://github.com/pundirp/artificialminds-app/blob/b63ec30ccb9f6d48261746da10d50efde4160141/Coordination/astra-reports/site-patches/01-chapters.patch) |
| 2 | [02-shelves.patch](02-shelves.patch) | Book titles | [b63ec30](https://github.com/pundirp/artificialminds-app/blob/b63ec30ccb9f6d48261746da10d50efde4160141/Coordination/astra-reports/site-patches/02-shelves.patch) |
| 3 | [03-networks.patch](03-networks.patch) | Network links | [b63ec30](https://github.com/pundirp/artificialminds-app/blob/b63ec30ccb9f6d48261746da10d50efde4160141/Coordination/astra-reports/site-patches/03-networks.patch) |
| 4 | [04-choices.patch](04-choices.patch) | Answer buttons | [b63ec30](https://github.com/pundirp/artificialminds-app/blob/b63ec30ccb9f6d48261746da10d50efde4160141/Coordination/astra-reports/site-patches/04-choices.patch) |
| 5 | [05-clipping.patch](05-clipping.patch) | Clipping controls | [b63ec30](https://github.com/pundirp/artificialminds-app/blob/b63ec30ccb9f6d48261746da10d50efde4160141/Coordination/astra-reports/site-patches/05-clipping.patch) |
| 6 | [06-book-dialog.patch](06-book-dialog.patch) | Book dialog | [b63ec30](https://github.com/pundirp/artificialminds-app/blob/b63ec30ccb9f6d48261746da10d50efde4160141/Coordination/astra-reports/site-patches/06-book-dialog.patch) |
| 7 | [07-side-card.patch](07-side-card.patch) | Pinned network cards | [b63ec30](https://github.com/pundirp/artificialminds-app/blob/b63ec30ccb9f6d48261746da10d50efde4160141/Coordination/astra-reports/site-patches/07-side-card.patch) |
| 8 | [08-visibility.patch](08-visibility.patch) | QA-022 · Visible reading time | [127c0ff](https://github.com/pundirp/artificialminds-app/blob/127c0ff7d6c215be94a398c6b3de96548f885247/Coordination/astra-reports/site-patches/site-stitched-1221-i2/visibility.patch) |
| 9 | [09-idle.patch](09-idle.patch) | QA-025 · Detector idle contrast | [fc521f5](https://github.com/pundirp/artificialminds-app/blob/fc521f5999211f0278188253c6c565f7678cb7da/Coordination/astra-reports/site-patches/site-pangram-1221-i3/idle.patch) |
| 10 | [10-passages.patch](10-passages.patch) | QA-024 · Passage disclosure | [fc521f5](https://github.com/pundirp/artificialminds-app/blob/fc521f5999211f0278188253c6c565f7678cb7da/Coordination/astra-reports/site-patches/site-pangram-1221-i3/passages.patch) |
| 11 | [11-newspaper.patch](11-newspaper.patch) | QA-036 · Newspaper controls | [1fdc44c](https://github.com/pundirp/artificialminds-app/blob/1fdc44cf68a3e6ebe7366ec418731507092e49c1/Coordination/astra-reports/site-patches/site-clip-1221-i4/newspaper.patch) |
| 12 | [12-layer.patch](12-layer.patch) | QA-041 · Layer diagram | [c81b2b2](https://github.com/pundirp/artificialminds-app/blob/c81b2b205ebd9106a0229f4202685fec9154a235/Coordination/astra-reports/site-patches/site-attention-1221-i5/layer.patch) |
| 13 | [13-matrices.patch](13-matrices.patch) | QA-042 · Matrix layout | [c81b2b2](https://github.com/pundirp/artificialminds-app/blob/c81b2b205ebd9106a0229f4202685fec9154a235/Coordination/astra-reports/site-patches/site-attention-1221-i5/matrices.patch) |
| 14 | [14-QA-062.patch](14-QA-062.patch) | QA-062 · Grammar Trap state | [33f159c](https://github.com/pundirp/artificialminds-app/blob/33f159c68e60bf5d98ee6644d6895f2c301f6b2d/Coordination/astra-reports/site-patches/site-grammar-1221-i11/QA-062.patch) |
| 15 | [15-QA-063.patch](15-QA-063.patch) | QA-063 · Optional marker gesture, requires design decision | [03b2f54](https://github.com/pundirp/artificialminds-app/blob/03b2f54809a4755f0c5c681c6174805cc1625089/Coordination/astra-reports/site-patches/site-marker-1221-i12/QA-063.patch) |
| 16 | [16-QA-066.patch](16-QA-066.patch) | QA-066 · Law legend | [3efaf35](https://github.com/pundirp/artificialminds-app/blob/3efaf35a51a006c545eff4cfc47d4d23367d5391/Coordination/astra-reports/site-patches/site-lawkey-1221-i13/QA-066.patch) |
| 17 | [17-QA-069.patch](17-QA-069.patch) | QA-069 · Training tables | [47e4916](https://github.com/pundirp/artificialminds-app/blob/47e49163531d8878abf8e69600548f0f076a0599/Coordination/astra-reports/site-patches/site-books-1221-i15/QA-069.patch) |
| 18 | [18-QA-076.patch](18-QA-076.patch) | QA-076 · Canon dates | [ef70b62](https://github.com/pundirp/artificialminds-app/blob/ef70b62c5b1c4edd4350e72b3c78f11b87236c08/Coordination/astra-reports/site-patches/site-cards-1221-i18/QA-076.patch) |
| 19 | [19-QA-071.patch](19-QA-071.patch) | QA-071 · Current ranking layout I19 | [7c14c5f](https://github.com/pundirp/artificialminds-app/blob/7c14c5fc1b88dc31879ccd8a8846c2013553d8f7/Coordination/astra-reports/site-patches/site-rankrows-1221-i19/QA-071.patch) |
| 20 | [20-QA-084.patch](20-QA-084.patch) | QA-084 · First California tap | [94e2f40](https://github.com/pundirp/artificialminds-app/blob/94e2f4086836bdf5453f14f2033963f476f9552c/Coordination/astra-reports/site-patches/site-lawtile-1221-i20/QA-084.patch) |
| 21 | [21-art-A-Salon-of-Witnesses.patch](21-art-A-Salon-of-Witnesses.patch) | Illustrations · A-Salon-of-Witnesses | [b63ec30](https://github.com/pundirp/artificialminds-app/blob/b63ec30ccb9f6d48261746da10d50efde4160141/Coordination/astra-reports/site-patches/illustrations/patches/A-Salon-of-Witnesses.patch) |
| 22 | [22-art-AI-future-canon.patch](22-art-AI-future-canon.patch) | Illustrations · AI-future-canon | [b63ec30](https://github.com/pundirp/artificialminds-app/blob/b63ec30ccb9f6d48261746da10d50efde4160141/Coordination/astra-reports/site-patches/illustrations/patches/AI-future-canon.patch) |
| 23 | [23-art-about.patch](23-art-about.patch) | Illustrations · about | [b63ec30](https://github.com/pundirp/artificialminds-app/blob/b63ec30ccb9f6d48261746da10d50efde4160141/Coordination/astra-reports/site-patches/illustrations/patches/about.patch) |
| 24 | [24-art-artificial-mind-of-your-own.patch](24-art-artificial-mind-of-your-own.patch) | Illustrations · artificial-mind-of-your-own | [b63ec30](https://github.com/pundirp/artificialminds-app/blob/b63ec30ccb9f6d48261746da10d50efde4160141/Coordination/astra-reports/site-patches/illustrations/patches/artificial-mind-of-your-own.patch) |
| 25 | [25-art-artificial-minds-and-the-law.patch](25-art-artificial-minds-and-the-law.patch) | Illustrations · artificial-minds-and-the-law | [b63ec30](https://github.com/pundirp/artificialminds-app/blob/b63ec30ccb9f6d48261746da10d50efde4160141/Coordination/astra-reports/site-patches/illustrations/patches/artificial-minds-and-the-law.patch) |
| 26 | [26-art-attention.patch](26-art-attention.patch) | Illustrations · attention | [b63ec30](https://github.com/pundirp/artificialminds-app/blob/b63ec30ccb9f6d48261746da10d50efde4160141/Coordination/astra-reports/site-patches/illustrations/patches/attention.patch) |
| 27 | [27-art-can-artificial-minds-feel.patch](27-art-can-artificial-minds-feel.patch) | Illustrations · can-artificial-minds-feel | [b63ec30](https://github.com/pundirp/artificialminds-app/blob/b63ec30ccb9f6d48261746da10d50efde4160141/Coordination/astra-reports/site-patches/illustrations/patches/can-artificial-minds-feel.patch) |
| 28 | [28-art-cover-01.patch](28-art-cover-01.patch) | Illustrations · cover-01 | [b63ec30](https://github.com/pundirp/artificialminds-app/blob/b63ec30ccb9f6d48261746da10d50efde4160141/Coordination/astra-reports/site-patches/illustrations/patches/cover-01.patch) |
| 29 | [29-art-cover-03.patch](29-art-cover-03.patch) | Illustrations · cover-03 | [b63ec30](https://github.com/pundirp/artificialminds-app/blob/b63ec30ccb9f6d48261746da10d50efde4160141/Coordination/astra-reports/site-patches/illustrations/patches/cover-03.patch) |
| 30 | [30-art-cover-09.patch](30-art-cover-09.patch) | Illustrations · cover-09 | [b63ec30](https://github.com/pundirp/artificialminds-app/blob/b63ec30ccb9f6d48261746da10d50efde4160141/Coordination/astra-reports/site-patches/illustrations/patches/cover-09.patch) |
| 31 | [31-art-cover-10.patch](31-art-cover-10.patch) | Illustrations · cover-10 | [b63ec30](https://github.com/pundirp/artificialminds-app/blob/b63ec30ccb9f6d48261746da10d50efde4160141/Coordination/astra-reports/site-patches/illustrations/patches/cover-10.patch) |
| 32 | [32-art-cover-14.patch](32-art-cover-14.patch) | Illustrations · cover-14 | [b63ec30](https://github.com/pundirp/artificialminds-app/blob/b63ec30ccb9f6d48261746da10d50efde4160141/Coordination/astra-reports/site-patches/illustrations/patches/cover-14.patch) |
| 33 | [33-art-cover-15.patch](33-art-cover-15.patch) | Illustrations · cover-15 | [b63ec30](https://github.com/pundirp/artificialminds-app/blob/b63ec30ccb9f6d48261746da10d50efde4160141/Coordination/astra-reports/site-patches/illustrations/patches/cover-15.patch) |
| 34 | [34-art-cover-16.patch](34-art-cover-16.patch) | Illustrations · cover-16 | [b63ec30](https://github.com/pundirp/artificialminds-app/blob/b63ec30ccb9f6d48261746da10d50efde4160141/Coordination/astra-reports/site-patches/illustrations/patches/cover-16.patch) |
| 35 | [35-art-cover-19.patch](35-art-cover-19.patch) | Illustrations · cover-19 | [b63ec30](https://github.com/pundirp/artificialminds-app/blob/b63ec30ccb9f6d48261746da10d50efde4160141/Coordination/astra-reports/site-patches/illustrations/patches/cover-19.patch) |
| 36 | [36-art-cover-20.patch](36-art-cover-20.patch) | Illustrations · cover-20 | [b63ec30](https://github.com/pundirp/artificialminds-app/blob/b63ec30ccb9f6d48261746da10d50efde4160141/Coordination/astra-reports/site-patches/illustrations/patches/cover-20.patch) |
| 37 | [37-art-cover-21.patch](37-art-cover-21.patch) | Illustrations · cover-21 | [b63ec30](https://github.com/pundirp/artificialminds-app/blob/b63ec30ccb9f6d48261746da10d50efde4160141/Coordination/astra-reports/site-patches/illustrations/patches/cover-21.patch) |
| 38 | [38-art-cover-24.patch](38-art-cover-24.patch) | Illustrations · cover-24 | [b63ec30](https://github.com/pundirp/artificialminds-app/blob/b63ec30ccb9f6d48261746da10d50efde4160141/Coordination/astra-reports/site-patches/illustrations/patches/cover-24.patch) |
| 39 | [39-art-cover-25.patch](39-art-cover-25.patch) | Illustrations · cover-25 | [b63ec30](https://github.com/pundirp/artificialminds-app/blob/b63ec30ccb9f6d48261746da10d50efde4160141/Coordination/astra-reports/site-patches/illustrations/patches/cover-25.patch) |
| 40 | [40-art-cover-26.patch](40-art-cover-26.patch) | Illustrations · cover-26 | [b63ec30](https://github.com/pundirp/artificialminds-app/blob/b63ec30ccb9f6d48261746da10d50efde4160141/Coordination/astra-reports/site-patches/illustrations/patches/cover-26.patch) |
| 41 | [41-art-cover-27.patch](41-art-cover-27.patch) | Illustrations · cover-27 | [b63ec30](https://github.com/pundirp/artificialminds-app/blob/b63ec30ccb9f6d48261746da10d50efde4160141/Coordination/astra-reports/site-patches/illustrations/patches/cover-27.patch) |
| 42 | [42-art-did-ai-write-this.patch](42-art-did-ai-write-this.patch) | Illustrations · did-ai-write-this | [b63ec30](https://github.com/pundirp/artificialminds-app/blob/b63ec30ccb9f6d48261746da10d50efde4160141/Coordination/astra-reports/site-patches/illustrations/patches/did-ai-write-this.patch) |
| 43 | [43-art-feeding-an-ai-agent-the-facts.patch](43-art-feeding-an-ai-agent-the-facts.patch) | Illustrations · feeding-an-ai-agent-the-facts | [b63ec30](https://github.com/pundirp/artificialminds-app/blob/b63ec30ccb9f6d48261746da10d50efde4160141/Coordination/astra-reports/site-patches/illustrations/patches/feeding-an-ai-agent-the-facts.patch) |
| 44 | [44-art-folding-a-protein-folding-a-shirt.patch](44-art-folding-a-protein-folding-a-shirt.patch) | Illustrations · folding-a-protein-folding-a-shirt | [b63ec30](https://github.com/pundirp/artificialminds-app/blob/b63ec30ccb9f6d48261746da10d50efde4160141/Coordination/astra-reports/site-patches/illustrations/patches/folding-a-protein-folding-a-shirt.patch) |
| 45 | [45-art-lora-fine-tuning.patch](45-art-lora-fine-tuning.patch) | Illustrations · lora-fine-tuning | [b63ec30](https://github.com/pundirp/artificialminds-app/blob/b63ec30ccb9f6d48261746da10d50efde4160141/Coordination/astra-reports/site-patches/illustrations/patches/lora-fine-tuning.patch) |
| 46 | [46-art-shared-menu.patch](46-art-shared-menu.patch) | Illustrations · shared-menu | [b63ec30](https://github.com/pundirp/artificialminds-app/blob/b63ec30ccb9f6d48261746da10d50efde4160141/Coordination/astra-reports/site-patches/illustrations/patches/shared-menu.patch) |
| 47 | [47-art-shared-not-found.patch](47-art-shared-not-found.patch) | Illustrations · shared-not-found | [b63ec30](https://github.com/pundirp/artificialminds-app/blob/b63ec30ccb9f6d48261746da10d50efde4160141/Coordination/astra-reports/site-patches/illustrations/patches/shared-not-found.patch) |
| 48 | [48-art-shared-privacy.patch](48-art-shared-privacy.patch) | Illustrations · shared-privacy | [b63ec30](https://github.com/pundirp/artificialminds-app/blob/b63ec30ccb9f6d48261746da10d50efde4160141/Coordination/astra-reports/site-patches/illustrations/patches/shared-privacy.patch) |
| 49 | [49-art-site-map.patch](49-art-site-map.patch) | Illustrations · site-map | [b63ec30](https://github.com/pundirp/artificialminds-app/blob/b63ec30ccb9f6d48261746da10d50efde4160141/Coordination/astra-reports/site-patches/illustrations/patches/site-map.patch) |
| 50 | [50-art-stillpoint.patch](50-art-stillpoint.patch) | Illustrations · stillpoint | [b63ec30](https://github.com/pundirp/artificialminds-app/blob/b63ec30ccb9f6d48261746da10d50efde4160141/Coordination/astra-reports/site-patches/illustrations/patches/stillpoint.patch) |
| 51 | [51-art-why-so-much-data.patch](51-art-why-so-much-data.patch) | Illustrations · why-so-much-data | [b63ec30](https://github.com/pundirp/artificialminds-app/blob/b63ec30ccb9f6d48261746da10d50efde4160141/Coordination/astra-reports/site-patches/illustrations/patches/why-so-much-data.patch) |
