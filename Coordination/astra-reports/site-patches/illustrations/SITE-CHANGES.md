# Artificial Minds illustration review

For Claud • [Website base b48584598d](https://github.com/pundirp/artificialminds/commit/b48584598d79593a4a684ac5905bf4ccfe0bc133)

**Decision requested** · Approve the ink and line refinements for the existing website illustrations. This handoff lives in the app repository. Applying the patches is a separate decision for the website publisher.

### Where to look first

[Five Feel figures](proofs/001.jpg) · [Timeline](proofs/121.jpg) · [Witness chair](proofs/157.jpg) · [Attention](proofs/181.jpg) · [Tray and van](proofs/206.jpg) · [Cubes](proofs/242.jpg) · [Rows](proofs/254.jpg) · [Camera lenses](proofs/290.jpg) · [Menu](proofs/314.jpg)

The main issue was inconsistent ink density. Heavy borders overwhelmed small illustrations, while some faint lines vanished on white paper. Use the pairs below to judge the result. The originals are on the left. Subtle tonal changes are intentional. The menu is enlarged for inspection.

**Scope** · 318 drawings across 341 external image files and 121 embedded placements in nine HTML files. Source names, file formats and dimensions stay the same. Existing grayscale filters can remain. No additional filter is needed. Red stays where it carries meaning. No edits to page text, scripts, menu blocks, shared styles or stats.

The reader behind the book, the motion sequence and the noise studies stay unchanged. The ten separate draft illustrations have no live placement and are excluded.

**Review corrections** · The camera glass and search screen retain their dark planes. The puffin and biscuit tray keep their small red marks. The final export restores the route mark, lit window, paperclip and wing mirror. The tray and van have separate monochrome insets. This branch supersedes the earlier ZIP.

### Apply and verify

Each patch covers one related group. All 31 are independent and have disjoint paths. Use one or all of them. Run the following from this README’s directory in the app checkout. Set SITE to the publisher’s current website source folder. To preview, set it to a disposable copy first. Back up pending edits before applying.

```sh
SITE="/path/to/Final website"
PATCHES="$PWD/patches"
git -C "$SITE" apply --check "$PATCHES"/*.patch &&
git -C "$SITE" apply "$PATCHES"/*.patch
```

If a check fails, leave the current source intact and reconcile just the conflicting patch. For a clean rollback before further edits, run `git -C "$SITE" apply -R --check "$PATCHES"/*.patch` and then repeat without `--check`. The patches contain binary data and long embedded image lines. Download the files through Git rather than copying a rendered diff.

**Checks run** · Applied the complete patch set to a clean copy and compared all 350 outputs byte for byte. Removing only the changed image payloads from the nine pages leaves identical markup. The before and after sheets show the image files, not screenshots of deployed pages. Check menu size, narrow layouts, chair shadows, cover interactions and responsive sources in staging. Use the usual site publication process only after approval.

[Placement and patch index](placements.csv) · [Exact source and output hashes](checksums.csv)

### Patches

| Group | Changed files | Proof numbers |
|---|---:|---|
| [A-Salon-of-Witnesses](patches/A-Salon-of-Witnesses.patch) | 17 | 164, 165, 166, 167, 168, 169, 170, 171, 172, 173, 174, 175, 176, 177, 178, 179, 180 |
| [AI-future-canon](patches/AI-future-canon.patch) | 9 | 192, 193, 194 |
| [about](patches/about.patch) | 4 | 309, 310 |
| [artificial-mind-of-your-own](patches/artificial-mind-of-your-own.patch) | 1 | 139, 140, 141, 142, 143, 144, 145, 146, 147, 148, 149, 150, 151, 152, 153, 154, 155, 156, 157, 158, 159, 160, 161, 162 |
| [artificial-minds-and-the-law](patches/artificial-minds-and-the-law.patch) | 24 | 046, 047, 048, 049, 050, 051, 052, 053, 054, 055, 056, 057, 058 |
| [attention](patches/attention.patch) | 10 | 181, 182, 183, 184, 185, 186, 187, 188, 189, 190 |
| [can-artificial-minds-feel](patches/can-artificial-minds-feel.patch) | 39 | 001, 002, 003, 004, 005, 006, 007, 008, 009, 010, 011, 012, 013, 014, 015, 016, 017, 018, 019, 020, 021, 022, 023, 024, 025, 026, 027, 028, 029, 030, 031, 032, 033, 034, 035, 036, 037, 038, 039, 040, 041, 042, 043, 044, 045 |
| [cover-01](patches/cover-01.patch) | 4 | 303 |
| [cover-03](patches/cover-03.patch) | 3 | 304 |
| [cover-09](patches/cover-09.patch) | 3 | 305 |
| [cover-10](patches/cover-10.patch) | 3 | 006 |
| [cover-14](patches/cover-14.patch) | 3 | 138 |
| [cover-15](patches/cover-15.patch) | 3 | 139 |
| [cover-16](patches/cover-16.patch) | 3 | 163 |
| [cover-19](patches/cover-19.patch) | 3 | 307 |
| [cover-20](patches/cover-20.patch) | 3 | 306 |
| [cover-21](patches/cover-21.patch) | 3 | 308 |
| [cover-24](patches/cover-24.patch) | 3 | 059 |
| [cover-25](patches/cover-25.patch) | 2 | 195 |
| [cover-26](patches/cover-26.patch) | 2 | 229 |
| [cover-27](patches/cover-27.patch) | 11 | 288 |
| [did-ai-write-this](patches/did-ai-write-this.patch) | 20 | 118, 119, 120, 121, 122, 123, 124, 125, 126, 127, 128, 129, 130, 131, 132, 133, 134, 135, 136, 137 |
| [feeding-an-ai-agent-the-facts](patches/feeding-an-ai-agent-the-facts.patch) | 44 | 195, 196, 197, 198, 199, 200, 201, 202, 203, 204, 205, 206, 207, 208, 209, 210, 211, 212, 213, 214, 215, 216, 217, 218, 219, 220, 221, 222, 223, 224, 225, 226, 227, 228 |
| [folding-a-protein-folding-a-shirt](patches/folding-a-protein-folding-a-shirt.patch) | 72 | 229, 230, 231, 232, 233, 234, 235, 236, 237, 238, 239, 240, 241, 242, 243, 244, 245, 246, 247, 248, 249, 250, 251, 252, 253, 254, 255, 256, 257, 258, 259, 260, 261, 262, 263, 264, 265, 266, 267, 268, 269, 270, 271, 272, 273, 281, 282 |
| [lora-fine-tuning](patches/lora-fine-tuning.patch) | 15 | 181, 288, 289, 290, 291, 292, 293, 294, 295, 296, 297, 298, 299, 300, 301 |
| [shared-menu](patches/shared-menu.patch) | 16 | 317, 318, 319, 320, 321, 322, 323, 324, 325, 326, 327, 328, 329, 330, 331 |
| [shared-not-found](patches/shared-not-found.patch) | 6 | 315 |
| [shared-privacy](patches/shared-privacy.patch) | 20 | 311, 312, 313 |
| [site-map](patches/site-map.patch) | 2 | 314, 316 |
| [stillpoint](patches/stillpoint.patch) | 1 | 302 |
| [why-so-much-data](patches/why-so-much-data.patch) | 1 | 059, 060, 061, 062, 063, 064, 065, 066, 067, 068, 069, 070, 071, 072, 073, 074, 075, 076, 077, 078, 079, 080, 081, 082, 083, 084, 085, 086, 087, 088, 089, 090, 091, 092, 093, 094, 095, 096, 097, 098, 099, 100, 101, 102, 103, 104, 105, 106, 107, 108, 109, 110, 111, 112, 113, 114, 115, 116, 117, 141, 219 |

### Rationale by drawing

The same reason applies to each responsive size of a drawing. The placement index lists every affected path.

#### Proofs from 001

![Before and after from 001](proofs/001.jpg)

| No. | Page and drawing | Reason and change |
|---|---|
| 001 | Can Artificial Minds Feel? · **One model, five instances** | Border hatching competed with the active chat. The five rounded instances share a stem and red picks out the one in use. The model keeps its third dimension. |
| 002 | Can Artificial Minds Feel? · **Two turns of a chat** | The reply and the copy could blend together. Two rounded panels and a clearer connector make the order of the turns visible. |
| 003 | Can Artificial Minds Feel? · **Continuity and interruption** | One long span and five separate spans tell the story. Light fills leave the gaps clear without brush marks. |
| 004 | Can Artificial Minds Feel? · **What carries over** | The frames distinguish Monday, Tuesday and today. The notes alone cross between them, so the three conversations stay separate. |
| 005 | Can Artificial Minds Feel? · **What the two minds share** | The overlap carries the argument. A light red wash lets the two outlines meet cleanly. |
| 006 | Can Artificial Minds Feel? · **The empty seat** | Keep the empty place visible among the passengers by defining nearby outlines without closing up the fading edges. Reinforce pale midtones and refine local edges. |
| 007 | Can Artificial Minds Feel? · **The glass tunnel** | The vanishing point needs to stay faint. Local contrast separates the walkers while leaving the tunnel open. Reinforce pale midtones and refine local edges. |
| 008 | Can Artificial Minds Feel? · **Ludwig Wittgenstein** | Keep the original likeness and crop. Match the other portraits in this essay. Lift dense midtones and refine local edges. Save in neutral gray. |
| 009 | Can Artificial Minds Feel? · **David Hume** | Keep the original likeness and crop. Match the other portraits in this essay. Hold the middle grays and refine local edges. Save in neutral gray. |
| 010 | Can Artificial Minds Feel? · **The Buddha** | Keep the original likeness and crop. Match the other portraits in this essay. Reinforce pale midtones and refine local edges. Save in neutral gray. |
| 011 | Can Artificial Minds Feel? · **Ramana Maharshi** | Keep the original likeness and crop. Match the other portraits in this essay. Reinforce pale midtones and refine local edges. Save in neutral gray. |
| 012 | Can Artificial Minds Feel? · **Anil Seth** | Keep the original likeness and crop. Match the other portraits in this essay. Hold the middle grays and refine local edges. Save in neutral gray. |

#### Proofs from 013

![Before and after from 013](proofs/013.jpg)

| No. | Page and drawing | Reason and change |
|---|---|
| 013 | Can Artificial Minds Feel? · **Matthew Nour** | Keep the original likeness and crop. Match the other portraits in this essay. Reinforce pale midtones and refine local edges. Save in neutral gray. |
| 014 | Can Artificial Minds Feel? · **David Nutt** | Keep the original likeness and crop. Match the other portraits in this essay. Reinforce pale midtones and refine local edges. Save in neutral gray. |
| 015 | Can Artificial Minds Feel? · **Robin Carhart-Harris** | Keep the original likeness and crop. Match the other portraits in this essay. Lift dense midtones and refine local edges. Save in neutral gray. |
| 016 | Can Artificial Minds Feel? · **William James** | Keep the original likeness and crop. Match the other portraits in this essay. Lift dense midtones and refine local edges. Save in neutral gray. |
| 017 | Can Artificial Minds Feel? · **David Chalmers** | Keep the original likeness and crop. Match the other portraits in this essay. Lift dense midtones and refine local edges. Save in neutral gray. |
| 018 | Can Artificial Minds Feel? · **Thomas Nagel** | Keep the original likeness and crop. Match the other portraits in this essay. Hold the middle grays and refine local edges. Save in neutral gray. |
| 019 | Can Artificial Minds Feel? · **Jeremy Bentham** | Keep the original likeness and crop. Match the other portraits in this essay. Lift dense midtones and refine local edges. Save in neutral gray. |
| 020 | Can Artificial Minds Feel? · **Buddhaghosa** | Keep the original likeness and crop. Match the other portraits in this essay. Reinforce pale midtones and refine local edges. Save in neutral gray. |
| 021 | Can Artificial Minds Feel? · **Derek Parfit** | Keep the original likeness and crop. Match the other portraits in this essay. Hold the middle grays and refine local edges. Save in neutral gray. |
| 022 | The five experiments · **The mirror** | A fine edge keeps the mirror distinct from its reflection. Lift dense midtones and refine local edges. |
| 023 | The five experiments · **Two reports** | The small question mark needs to stand apart from the two reports. Reinforce pale midtones and refine local edges. |
| 024 | The five experiments · **The missing I** | Keep the displaced letter clear of the pale tiles. Lift dense midtones and refine local edges. |

#### Proofs from 025

![Before and after from 025](proofs/025.jpg)

| No. | Page and drawing | Reason and change |
|---|---|
| 025 | The five experiments · **A stitched film** | The seams matter more than the film border. Keep the red joins legible. Lift dense midtones and refine local edges. |
| 026 | The five experiments · **Where light begins** | The final question mark should read as a break in the sequence of spheres. Lift dense midtones and refine local edges. |
| 027 | The five experiments · **Susan Blackmore** | Keep the original likeness and crop. Match the other portraits in this essay. Reinforce pale midtones and refine local edges. Save in neutral gray. |
| 028 | The five experiments · **Douglas Harding** | Keep the original likeness and crop. Match the other portraits in this essay. Reinforce pale midtones and refine local edges. Save in neutral gray. |
| 029 | The five experiments · **Friedrich Nietzsche** | Keep the original likeness and crop. Match the other portraits in this essay. Lift dense midtones and refine local edges. Save in neutral gray. |
| 030 | The five experiments · **Alan Watts** | Keep the original likeness and crop. Match the other portraits in this essay. Lift dense midtones and refine local edges. Save in neutral gray. |
| 031 | The five experiments · **An adult** | Match the adult’s shading to the infant without changing the expression. Lift dense midtones and refine local edges. |
| 032 | The five experiments · **An infant** | Keep the folds of the blanket separate from the pale face. Reinforce pale midtones and refine local edges. |
| 033 | The five experiments · **A dog** | Use shorter fur strokes so the seated outline reads at small size. Use finer contour strokes. |
| 034 | The five experiments · **A crow** | Open the dark feathers just enough for the wing to separate from the body. Lift dense midtones and refine local edges. |
| 035 | The five experiments · **A fish** | The curve of the fish matters more than individual scales. Keep the fin edges fine. Use finer contour strokes. |
| 036 | The five experiments · **A bee** | Separate the translucent wings from the striped abdomen. Use finer contour strokes. |

#### Proofs from 037

![Before and after from 037](proofs/037.jpg)

| No. | Page and drawing | Reason and change |
|---|---|
| 037 | The five experiments · **A worm** | The outline alone needs to carry the bend. Use lighter internal strokes. Use finer contour strokes. |
| 038 | The five experiments · **A bacterium** | Keep the flagella distinct from the body at icon size. Use finer contour strokes. |
| 039 | The five experiments · **A thermostat** | A fine rim leaves the dial legible without a heavy black ring. Use finer contour strokes. |
| 040 | The five experiments · **A stone** | Retain irregular edges so the last object still looks like a stone. Reinforce pale midtones and refine local edges. |
| 041 | The five experiments · **The room at night** | Keep the dark window distinct from the bookcase in the night scene. Lift dense midtones and refine local edges. |
| 042 | The five experiments · **The top shelf** | Keep the spines readable as a row when the shelf is isolated. Lift dense midtones and refine local edges. |
| 043 | The five experiments · **The study** | Preserve the long panoramic framing and separate the furniture from the room shadows. Lift dense midtones and refine local edges. |
| 044 | The five experiments · **The window seat** | Keep the window light intact when this panorama sits beside the study. Lift dense midtones and refine local edges. |
| 045 | The five experiments · **The weave** | The crossings show which strip is on top. Keep their contact shadows. Lift dense midtones and refine local edges. |
| 046 | Artificial Minds and the Law · **The cookie cutter** | Preserve the impression in the dough while separating the metal rim. Hold the middle grays and refine local edges. |
| 047 | Artificial Minds and the Law · **The airline’s answer** | Keep the plane light so the empty speech bubble remains the joke. Use finer contour strokes. |
| 048 | Artificial Minds and the Law · **The river at the witness stand** | Separate the witness stand from the running water with finer lines. Use finer contour strokes. |

#### Proofs from 049

![Before and after from 049](proofs/049.jpg)

| No. | Page and drawing | Reason and change |
|---|---|
| 049 | Artificial Minds and the Law · **The elephant steps out** | The surrounding frame must read behind the elephant. Keep the trunk clear of the border. Use finer contour strokes. |
| 050 | Artificial Minds and the Law · **A GPS in a ring box** | The GPS needs a dark recess beneath it to stay distinct from its case. Use finer contour strokes. |
| 051 | Artificial Minds and the Law · **The hand in the shadow** | Keep the hand fully visible in the pen’s shadow. Only the surrounding midtones soften. Lift dense midtones and refine local edges. |
| 052 | Artificial Minds and the Law · **Javier Milei** | Keep the likeness and the dark jacket while opening the highlights in the hair. Lift dense midtones and refine local edges. |
| 053 | Artificial Minds and the Law · **The care label** | The tag almost disappears beneath the bubble. Finer edge strokes separate the two. Use finer contour strokes. |
| 054 | Artificial Minds and the Law · **The hand behind the façade** | Retain the hand’s grip while thinning the lines on the façade. Use finer contour strokes. |
| 055 | Artificial Minds and the Law · **A door of bricks** | Keep the depth of the opening visible against the brickwork. Use finer contour strokes. |
| 056 | Artificial Minds and the Law · **The microscope and the stamp** | Separate the stamp from the microscope base so both objects read at margin size. Use finer contour strokes. |
| 057 | Artificial Minds and the Law · **The reader with eight arms** | Keep the tentacles legible around the book without darkening the open pages. Use finer contour strokes. |
| 058 | Artificial Minds and the Law · **The river through the courthouse** | Retain the distant river’s fade while giving the doorway a clear edge. Use finer contour strokes. |
| 059 | Who Learns Faster, a Toddler or a Chatbot? · **Two readers, two histories** | Keep the two readers distinct without altering their relative scale. Reinforce pale midtones and refine local edges. |
| 060 | Who Learns Faster, a Toddler or a Chatbot? · **Four stories** | A finer border around each book lets the small cover symbols read separately. Use finer contour strokes. |

#### Proofs from 061

![Before and after from 061](proofs/061.jpg)

| No. | Page and drawing | Reason and change |
|---|---|
| 061 | Who Learns Faster, a Toddler or a Chatbot? · **Two loops of learning** | Local contrast distinguishes the two routes while leaving their labels in place. Reinforce pale midtones and refine local edges. |
| 062 | Who Learns Faster, a Toddler or a Chatbot? · **A date fixed in advance** | The four calendar pages need a distinct binding even when shown in gray. Lift dense midtones and refine local edges. Save in neutral gray. |
| 063 | Who Learns Faster, a Toddler or a Chatbot? · **Learning by doing** | Keep the joint and the small block distinct in the gray version. Lift dense midtones and refine local edges. Save in neutral gray. |
| 064 | Who Learns Faster, a Toddler or a Chatbot? · **Choosing a path** | Make the diverging paths readable where they meet. Lift dense midtones and refine local edges. Save in neutral gray. |
| 065 | Who Learns Faster, a Toddler or a Chatbot? · **The outlier** | The isolated point needs to stay distinct from the cluster. Lift dense midtones and refine local edges. Save in neutral gray. |
| 066 | Who Learns Faster, a Toddler or a Chatbot? · **A cell** | Separate the cell membrane from the material inside it. Reinforce pale midtones and refine local edges. |
| 067 | Who Learns Faster, a Toddler or a Chatbot? · **Fish** | Leave the scales visible while clearing the gray rectangle around the fish. Reinforce pale midtones and refine local edges. |
| 068 | Who Learns Faster, a Toddler or a Chatbot? · **Lizard** | Keep the thin toes and curving tail legible on white. Lift dense midtones and refine local edges. |
| 069 | Who Learns Faster, a Toddler or a Chatbot? · **Mouse** | Keep the mouse’s tail distinct from the paper. Lift dense midtones and refine local edges. |
| 070 | Who Learns Faster, a Toddler or a Chatbot? · **Monkey** | Separate the outline from the fine fur around the head. Lift dense midtones and refine local edges. |
| 071 | Who Learns Faster, a Toddler or a Chatbot? · **An adult** | Preserve the full silhouette at the same scale as the preceding figures. Lift dense midtones and refine local edges. |
| 072 | Who Learns Faster, a Toddler or a Chatbot? · **DNA** | Keep both strands visible at their crossings. Lift dense midtones and refine local edges. |

#### Proofs from 073

![Before and after from 073](proofs/073.jpg)

| No. | Page and drawing | Reason and change |
|---|---|
| 073 | Who Learns Faster, a Toddler or a Chatbot? · **Baby** | Keep the face legible inside the folds. Reinforce pale midtones and refine local edges. |
| 074 | Who Learns Faster, a Toddler or a Chatbot? · **Child** | Give the standing figure the same paper white as the baby. Lift dense midtones and refine local edges. |
| 075 | Who Learns Faster, a Toddler or a Chatbot? · **Four wooden blocks** | Preserve the soft corners and narrow gaps between blocks. Reinforce pale midtones and refine local edges. |
| 076 | Who Learns Faster, a Toddler or a Chatbot? · **Night** | Keep the tiny stars clear beside the moon. Hold the middle grays and refine local edges. |
| 077 | Who Learns Faster, a Toddler or a Chatbot? · **Random weights** | Keep the random scatter visible on the red tile. Hold the middle grays and refine local edges. |
| 078 | Who Learns Faster, a Toddler or a Chatbot? · **Training examples** | Separate the overlapping cards while matching the surrounding red drawings. Hold the middle grays and refine local edges. |
| 079 | Who Learns Faster, a Toddler or a Chatbot? · **Trained weights** | The ordered dots need to compare directly with the random tile. Lift dense midtones and refine local edges. |
| 080 | Who Learns Faster, a Toddler or a Chatbot? · **A star** | Keep the facets of the star visible in the red shading. Lift dense midtones and refine local edges. |
| 081 | Who Learns Faster, a Toddler or a Chatbot? · **The padlock** | Keep the keyhole open against the body of the lock. Lift dense midtones and refine local edges. |
| 082 | Who Learns Faster, a Toddler or a Chatbot? · **One book** | Preserve the spine so a single volume reads as a book. Hold the middle grays and refine local edges. |
| 083 | Who Learns Faster, a Toddler or a Chatbot? · **Eight novels** | Preserve all eight divisions across the group of novels. Lift dense midtones and refine local edges. |
| 084 | Who Learns Faster, a Toddler or a Chatbot? · **A stack of instructions** | Separate the page edges in the stack. Reinforce pale midtones and refine local edges. |

#### Proofs from 085

![Before and after from 085](proofs/085.jpg)

| No. | Page and drawing | Reason and change |
|---|---|
| 085 | Who Learns Faster, a Toddler or a Chatbot? · **Human checklist** | Keep the human list neutral beside the red one. Reinforce pale midtones and refine local edges. |
| 086 | Who Learns Faster, a Toddler or a Chatbot? · **AI checklist** | Retain the red list so it stays distinct from its human counterpart. Reinforce pale midtones and refine local edges. |
| 087 | Who Learns Faster, a Toddler or a Chatbot? · **A page of text** | Keep the writing separate from the page fold. Hold the middle grays and refine local edges. |
| 088 | Who Learns Faster, a Toddler or a Chatbot? · **Hippocampus** | Retain the fine ridges at thumbnail size. Reinforce pale midtones and refine local edges. |
| 089 | Who Learns Faster, a Toddler or a Chatbot? · **Cortex** | Keep the folds visible beside the other brain drawing. Hold the middle grays and refine local edges. |
| 090 | Who Learns Faster, a Toddler or a Chatbot? · **A conversation on paper** | Keep the small speech marks distinct from the page edge. Reinforce pale midtones and refine local edges. |
| 091 | Who Learns Faster, a Toddler or a Chatbot? · **Locked model weights** | Keep the model’s slots open beside its lock. Reinforce pale midtones and refine local edges. |
| 092 | Who Learns Faster, a Toddler or a Chatbot? · **Milk** | A finer rim separates the bottle neck from the pale body. Use finer contour strokes. |
| 093 | Who Learns Faster, a Toddler or a Chatbot? · **Eggs** | Short contact shadows keep three pale eggs from merging. Use finer contour strokes. |
| 094 | Who Learns Faster, a Toddler or a Chatbot? · **Bread** | Lighter crust shading separates successive slices. Use finer contour strokes. |
| 095 | Who Learns Faster, a Toddler or a Chatbot? · **Ice cream** | Keep the cone’s crosshatching subordinate to the scoop. Use finer contour strokes. |
| 096 | Who Learns Faster, a Toddler or a Chatbot? · **One novel** | Match the spine’s weight to the larger group of novels. Lift dense midtones and refine local edges. |

#### Proofs from 097

![Before and after from 097](proofs/097.jpg)

| No. | Page and drawing | Reason and change |
|---|---|
| 097 | Who Learns Faster, a Toddler or a Chatbot? · **Dario Amodei** | Keep the original likeness and crop. Match the other portraits in this essay. Reinforce pale midtones and refine local edges. Save in neutral gray. |
| 098 | Who Learns Faster, a Toddler or a Chatbot? · **Ilya Sutskever** | Keep the original likeness and crop. Match the other portraits in this essay. Hold the middle grays and refine local edges. Save in neutral gray. |
| 099 | Who Learns Faster, a Toddler or a Chatbot? · **Geoffrey Hinton** | Keep the original likeness and crop. Match the other portraits in this essay. Reinforce pale midtones and refine local edges. Save in neutral gray. |
| 100 | Who Learns Faster, a Toddler or a Chatbot? · **Richard Sutton** | Keep the original likeness and crop. Match the other portraits in this essay. Hold the middle grays and refine local edges. Save in neutral gray. |
| 101 | Who Learns Faster, a Toddler or a Chatbot? · **Raia Hadsell** | Keep the original likeness and crop. Match the other portraits in this essay. Lift dense midtones and refine local edges. Save in neutral gray. |
| 102 | Who Learns Faster, a Toddler or a Chatbot? · **Chelsea Finn** | Keep the original likeness and crop. Match the other portraits in this essay. Lift dense midtones and refine local edges. Save in neutral gray. |
| 103 | Who Learns Faster, a Toddler or a Chatbot? · **Demis Hassabis** | Keep the original likeness and crop. Match the other portraits in this essay. Hold the middle grays and refine local edges. Save in neutral gray. |
| 104 | Who Learns Faster, a Toddler or a Chatbot? · **Yann LeCun** | Keep the original likeness and crop. Match the other portraits in this essay. Lift dense midtones and refine local edges. Save in neutral gray. |
| 105 | Who Learns Faster, a Toddler or a Chatbot? · **Fei-Fei Li** | Keep the original likeness and crop. Match the other portraits in this essay. Lift dense midtones and refine local edges. Save in neutral gray. |
| 106 | Who Learns Faster, a Toddler or a Chatbot? · **Sergey Levine** | Keep the original likeness and crop. Match the other portraits in this essay. Lift dense midtones and refine local edges. Save in neutral gray. |
| 107 | Who Learns Faster, a Toddler or a Chatbot? · **Rodney Brooks** | Keep the original likeness and crop. Match the other portraits in this essay. Lift dense midtones and refine local edges. Save in neutral gray. |
| 108 | Who Learns Faster, a Toddler or a Chatbot? · **David Silver** | Keep the original likeness and crop. Match the other portraits in this essay. Lift dense midtones and refine local edges. Save in neutral gray. |

#### Proofs from 109

![Before and after from 109](proofs/109.jpg)

| No. | Page and drawing | Reason and change |
|---|---|
| 109 | Who Learns Faster, a Toddler or a Chatbot? · **Linda Smith** | Keep the original likeness and crop. Match the other portraits in this essay. Reinforce pale midtones and refine local edges. Save in neutral gray. |
| 110 | Who Learns Faster, a Toddler or a Chatbot? · **Emmanuel Dupoux** | Keep the original likeness and crop. Match the other portraits in this essay. Lift dense midtones and refine local edges. Save in neutral gray. |
| 111 | Who Learns Faster, a Toddler or a Chatbot? · **Jürgen Schmidhuber** | Keep the original likeness and crop. Match the other portraits in this essay. Lift dense midtones and refine local edges. Save in neutral gray. |
| 112 | Who Learns Faster, a Toddler or a Chatbot? · **Pierre-Yves Oudeyer** | Keep the original likeness and crop. Match the other portraits in this essay. Reinforce pale midtones and refine local edges. Save in neutral gray. |
| 113 | Who Learns Faster, a Toddler or a Chatbot? · **Ilya Sutskever** | Keep the original likeness and crop. Match the other portraits in this essay. Hold the middle grays and refine local edges. Save in neutral gray. |
| 114 | Who Learns Faster, a Toddler or a Chatbot? · **Melanie Mitchell** | Keep the original likeness and crop. Match the other portraits in this essay. Lift dense midtones and refine local edges. Save in neutral gray. |
| 115 | Who Learns Faster, a Toddler or a Chatbot? · **Subbarao Kambhampati** | Keep the original likeness and crop. Match the other portraits in this essay. Lift dense midtones and refine local edges. Save in neutral gray. |
| 116 | Who Learns Faster, a Toddler or a Chatbot? · **Yoshua Bengio** | Keep the original likeness and crop. Match the other portraits in this essay. Lift dense midtones and refine local edges. Save in neutral gray. |
| 117 | Who Learns Faster, a Toddler or a Chatbot? · **François Chollet** | Keep the original likeness and crop. Match the other portraits in this essay. Lift dense midtones and refine local edges. Save in neutral gray. |
| 118 | A Likely Story · **Two hands, one page** | Use the same tone curve on the cropped hands and their shared page to limit seams between layers. Lift dense midtones and refine local edges. |
| 119 | A Likely Story · **1950 · The screen** | Finer mesh lets the eye beside the screen carry the joke. Use finer contour strokes. |
| 120 | A Likely Story · **1963 · Counting words** | Separate the tally marks from the scraps of paper. Use finer contour strokes. |

#### Proofs from 121

![Before and after from 121](proofs/121.jpg)

| No. | Page and drawing | Reason and change |
|---|---|
| 121 | A Likely Story · **1966 · A terminal** | Retain the expression on the terminal while opening up the casing. Use finer contour strokes. |
| 122 | A Likely Story · **2001 · Moving the slips** | Keep the slips separate at timeline size. Use a sharper perimeter and finer folds. Use finer contour strokes. |
| 123 | A Likely Story · **2019 · Word patterns** | Separate the marks beneath the lens from the surrounding lines. Use finer contour strokes. |
| 124 | A Likely Story · **2022 · The key** | Retain the gap inside the key’s bow by thinning its contour. Use finer contour strokes. |
| 125 | A Likely Story · **2023 · A list** | Keep the list readable without filling the curled lower edge. Use finer contour strokes. |
| 126 | A Likely Story · **2023 · The gauge** | A finer outline brings the needle forward against the dial. Use finer contour strokes. |
| 127 | A Likely Story · **2023 · The switch** | Keep the switch distinct from its mounting plate. Use finer contour strokes. |
| 128 | A Likely Story · **2024 · The tickets** | Preserve the notches of the tickets without an oversized dark border. Use finer contour strokes. |
| 129 | A Likely Story · **2025 · A label** | The label needs a clear turned corner and a readable writing area. Use finer contour strokes. |
| 130 | A Likely Story · **2026 · The gavel** | Separate the gavel from the block with a small contact shadow. Use finer contour strokes. |
| 131 | A Likely Story · **2026 · The watermark** | Keep the watermark just visible behind the writing. Use finer contour strokes. |
| 132 | A Likely Story · **Cat** | The cat and mouse share a neutral line treatment. Keep the cat’s silhouette clear. Use finer contour strokes. |

#### Proofs from 133

![Before and after from 133](proofs/133.jpg)

| No. | Page and drawing | Reason and change |
|---|---|
| 133 | A Likely Story · **Mouse** | The long tail needs enough contrast at its narrowest point. Use finer contour strokes. |
| 134 | A Likely Story · **Apsley Cherry-Garrard** | Keep the original likeness and crop. Match the other portraits in this essay. Hold the middle grays and refine local edges. Save in neutral gray. |
| 135 | A Likely Story · **Charles Dickens** | Keep the original likeness and crop. Match the other portraits in this essay. Lift dense midtones and refine local edges. Save in neutral gray. |
| 136 | A Likely Story · **William Makepeace Thackeray** | Keep the original likeness and crop. Match the other portraits in this essay. Reinforce pale midtones and refine local edges. Save in neutral gray. |
| 137 | A Likely Story · **Mark Twain** | Keep the original likeness and crop. Match the other portraits in this essay. Reinforce pale midtones and refine local edges. Save in neutral gray. |
| 138 | A Talking Machine of Your Own · **The branching brain** | Keep the branches distinct against the brain’s outer contour. Lift dense midtones and refine local edges. |
| 139 | A Talking Machine of Your Own · **The glass shelves** | The openings in the lattice need to remain white at cover size. Reinforce pale midtones and refine local edges. |
| 140 | A Talking Machine of Your Own · **The cat sat on the…** | Keep the selected option distinct from the available words without changing the values. Hold the middle grays and refine local edges. |
| 141 | A Talking Machine of Your Own · **RL School** | Keep the thin suspension wires visible above the school sign. Lift dense midtones and refine local edges. |
| 142 | A Talking Machine of Your Own · **The teacher’s choice** | Keep the two learners distinct across the desk. Hold the middle grays and refine local edges. |
| 143 | A Talking Machine of Your Own · **The lesson** | Maintain the small figure’s pose against the pale page. Hold the middle grays and refine local edges. |
| 144 | A Talking Machine of Your Own · **The answer key** | Separate the long answer sheet from the table. Reinforce pale midtones and refine local edges. |

#### Proofs from 145

![Before and after from 145](proofs/145.jpg)

| No. | Page and drawing | Reason and change |
|---|---|
| 145 | A Talking Machine of Your Own · **The open case** | Keep the contents distinct from the dark rim of the open case. Lift dense midtones and refine local edges. |
| 146 | A Talking Machine of Your Own · **The laptop** | Open the screen highlights so the network remains legible. Lift dense midtones and refine local edges. |
| 147 | A Talking Machine of Your Own · **A chain of beads** | Retain the gaps between the smallest beads. Lift dense midtones and refine local edges. |
| 148 | A Talking Machine of Your Own · **A weighted connection** | Keep the hanging tag clear of the horizontal line. Lift dense midtones and refine local edges. |
| 149 | A Talking Machine of Your Own · **Folded protein** | Separate the turns of the ribbon at small scale. Hold the middle grays and refine local edges. |
| 150 | A Talking Machine of Your Own · **Two neurons** | Keep the thin connection legible between the two branching cells. Reinforce pale midtones and refine local edges. |
| 151 | A Talking Machine of Your Own · **Locked weights** | The small lock looked pixelated. Use the more detailed matching lock for its keyhole and shackle at the same display size. |
| 152 | A Talking Machine of Your Own · **Weights** | Retain the small red slots that describe the block’s depth. Lift dense midtones and refine local edges. |
| 153 | A Talking Machine of Your Own · **Configuration settings** | Keep the slider positions distinguishable at small size. Lift dense midtones and refine local edges. |
| 154 | A Talking Machine of Your Own · **The tokenizer** | Give the token divisions enough contrast to read in the row. Hold the middle grays and refine local edges. |
| 155 | A Talking Machine of Your Own · **Reference code** | Keep the page curl distinct from the code lines. Lift dense midtones and refine local edges. |
| 156 | A Talking Machine of Your Own · **A grid of four** | The tiny original blurred four cells together. Four rounded, lightly shaded cells make the divisions legible. |

#### Proofs from 157

![Before and after from 157](proofs/157.jpg)

| No. | Page and drawing | Reason and change |
|---|---|
| 157 | A Talking Machine of Your Own · **Server rack** | Keep the rack divisions visible at thumbnail size. Reinforce pale midtones and refine local edges. |
| 158 | A Talking Machine of Your Own · **A laptop** | Make the pale screen separate from its surround. Hold the middle grays and refine local edges. |
| 159 | A Talking Machine of Your Own · **A reply** | Keep the reply distinct from its folded corner. Reinforce pale midtones and refine local edges. |
| 160 | A Talking Machine of Your Own · **Language models** | Match the language-model drawing to its small neighbors. Reinforce pale midtones and refine local edges. |
| 161 | A Talking Machine of Your Own · **AlphaZero** | Keep the small contrasts in the game illustration legible. Lift dense midtones and refine local edges. |
| 162 | A Talking Machine of Your Own · **Image generators** | Keep the noise field visually distinct from the resulting landscape. Reinforce pale midtones and refine local edges. |
| 163 | Who Killed Aldous Finch? · **Harrow Manor** | Open the dark masonry while retaining the single rose-lit window across the cover sizes. Lift dense midtones and refine local edges. |
| 164 | Who Killed Aldous Finch? · **Waiting in the corridor** | Allow the people to separate in the shadowed corridor. Lift dense midtones and refine local edges. |
| 165 | Who Killed Aldous Finch? · **The witness card** | Keep the card readable against the figure holding it. Lift dense midtones and refine local edges. |
| 166 | Who Killed Aldous Finch? · **Seats still to fill** | Keep the empty seats visible in the dim room. Lift dense midtones and refine local edges. |
| 167 | Who Killed Aldous Finch? · **Nine witnesses** | Match the earlier room’s shading so the arrival of witnesses is the visible change. Lift dense midtones and refine local edges. |
| 168 | Who Killed Aldous Finch? · **Witness chair** | The busy upholstery competed with the witnesses. Plain fabric keeps the carved frame and original transparent footprint. |

#### Proofs from 169

![Before and after from 169](proofs/169.jpg)

| No. | Page and drawing | Reason and change |
|---|---|
| 169 | Who Killed Aldous Finch? · **Aldous Finch** | Keep the original expression and framing. Match the cast’s tonal range. Lift dense midtones and refine local edges. |
| 170 | Who Killed Aldous Finch? · **Constable Plodd** | Keep the original expression and framing. Match the cast’s tonal range. Lift dense midtones and refine local edges. |
| 171 | Who Killed Aldous Finch? · **Inspector Verity** | Keep the original expression and framing. Match the cast’s tonal range. Lift dense midtones and refine local edges. |
| 172 | Who Killed Aldous Finch? · **The valet** | Keep the original expression and framing. Match the cast’s tonal range. Lift dense midtones and refine local edges. |
| 173 | Who Killed Aldous Finch? · **Ellen** | Keep the original expression and framing. Match the cast’s tonal range. Lift dense midtones and refine local edges. |
| 174 | Who Killed Aldous Finch? · **The cook** | Keep the original expression and framing. Match the cast’s tonal range. Lift dense midtones and refine local edges. |
| 175 | Who Killed Aldous Finch? · **The gardener** | Keep the original expression and framing. Match the cast’s tonal range. Lift dense midtones and refine local edges. |
| 176 | Who Killed Aldous Finch? · **The colonel** | Keep the original expression and framing. Match the cast’s tonal range. Lift dense midtones and refine local edges. |
| 177 | Who Killed Aldous Finch? · **The footman** | Keep the original expression and framing. Match the cast’s tonal range. Lift dense midtones and refine local edges. |
| 178 | Who Killed Aldous Finch? · **The housekeeper** | Keep the original expression and framing. Match the cast’s tonal range. Lift dense midtones and refine local edges. |
| 179 | Who Killed Aldous Finch? · **Miss Finch** | Keep the original expression and framing. Match the cast’s tonal range. Lift dense midtones and refine local edges. |
| 180 | Who Killed Aldous Finch? · **The butler** | Keep the original expression and framing. Match the cast’s tonal range. Lift dense midtones and refine local edges. |

#### Proofs from 181

![Before and after from 181](proofs/181.jpg)

| No. | Page and drawing | Reason and change |
|---|---|
| 181 | How Attention Works in a Transformer · **Fishing for “Golden”** | Retain the fishing line and the word on the hook at both image sizes. Lift dense midtones and refine local edges. |
| 182 | How Attention Works in a Transformer · **What “Golden” changes** | Keep the red emphasis clear beside the probability bars. Hold the middle grays and refine local edges. |
| 183 | How Attention Works in a Transformer · **After “the Golden Gate”** | Use the same bar treatment for the second prediction so the change is easy to compare. Lift dense midtones and refine local edges. |
| 184 | How Attention Works in a Transformer · **Dzmitry Bahdanau** | Keep the portrait neutral beside the red probability diagrams. Hold the middle grays and refine local edges. |
| 185 | How Attention Works in a Transformer · **Once upon a time** | Preserve the rounded tokens and pale blank tile. The missing word should feel open. Reinforce pale midtones and refine local edges. |
| 186 | How Attention Works in a Transformer · **Four steps to an answer** | Keep the four curved arrows and rounded result box. Fine contrast separates the strokes from the shaded inputs. Reinforce pale midtones and refine local edges. |
| 187 | How Attention Works in a Transformer · **Six layers, four passes** | The loop should carry the eye around the six layers. Shading stays inside the rounded edges. Reinforce pale midtones and refine local edges. |
| 188 | How Attention Works in a Transformer · **Linear attention** | Keep the dimensional shading and the original connections legible. Reinforce pale midtones and refine local edges. |
| 189 | How Attention Works in a Transformer · **A magnifying glass** | Lighten the handle while preserving the fine circular rim. Use finer contour strokes. |
| 190 | How Attention Works in a Transformer · **Fishing from a book** | Separate the line from the open book while retaining the angler’s pose. Lift dense midtones and refine local edges. |
| 192 | The AI-Future Canon · **The historian** | Keep the original likeness and crop. Match the other portraits in this essay. Reinforce pale midtones and refine local edges. |
| 193 | The AI-Future Canon · **The builder** | Keep the original likeness and crop. Match the other portraits in this essay. Reinforce pale midtones and refine local edges. |

#### Proofs from 194

![Before and after from 194](proofs/194.jpg)

| No. | Page and drawing | Reason and change |
|---|---|
| 194 | The AI-Future Canon · **The sage** | Keep the original likeness and crop. Match the other portraits in this essay. Reinforce pale midtones and refine local edges. |
| 195 | Your Order Is on the Truck · **Your order is on the truck** | Keep the truck distinct from the building at both cover and article sizes. Hold the middle grays and refine local edges. |
| 196 | Your Order Is on the Truck · **Madeleine** | Match the portrait to the surrounding neutral drawings. Lift dense midtones and refine local edges. |
| 197 | Your Order Is on the Truck · **Rye flour** | Thin the folds of the sack so the wheat symbol reads first. Use finer contour strokes. |
| 198 | Your Order Is on the Truck · **A fare dispute** | Separate the ticket from the gavel without darkening the tiny plane. Use finer contour strokes. |
| 199 | Your Order Is on the Truck · **The clipboard clip** | The clip needs to sit clearly above the board at icon size. Use finer contour strokes. |
| 200 | Your Order Is on the Truck · **Where is the parcel?** | A fine outline keeps the location pin distinct from the parcel. Use finer contour strokes. |
| 201 | Your Order Is on the Truck · **How late is it?** | Separate the clock hands from the calendar grid. Use finer contour strokes. |
| 202 | Your Order Is on the Truck · **The right offer** | Make the tag visible against the calculator keys. Use finer contour strokes. |
| 203 | Your Order Is on the Truck · **The contract** | A clearer lens edge separates the document layers. Use finer contour strokes. |
| 204 | Your Order Is on the Truck · **Linked delivery records** | Keep the connecting loop and the two trucks legible as a pair. Use finer contour strokes. |
| 205 | Your Order Is on the Truck · **Safe access** | Keep the keyhole and the teeth distinct against the lock. Use finer contour strokes. |

#### Proofs from 206

![Before and after from 206](proofs/206.jpg)

| No. | Page and drawing | Reason and change |
|---|---|
| 206 | Your Order Is on the Truck · **Checking the crates** | Use lighter wood grain so the checklist is visible against the crates. Use finer contour strokes. |
| 207 | Your Order Is on the Truck · **The context tray** | Keep the tray compartments clear, the red clip on the large version and the inset gray. |
| 208 | Your Order Is on the Truck · **The pantry** | Lighten the shelf texture without losing the jar’s red thread. Use finer contour strokes. |
| 209 | Your Order Is on the Truck · **The delivery van** | Keep the sacks visible in the dark van and preserve the red mirror only on the color version. Lift dense midtones and refine local edges. |
| 210 | Your Order Is on the Truck · **An insurance claim** | Thin the page outline so the shield and checks stand out. Use finer contour strokes. |
| 211 | Your Order Is on the Truck · **The recipe and the scale** | Keep the balance distinct from the recipe. Retain red only in the color version. Use finer contour strokes. |
| 212 | Your Order Is on the Truck · **The recipe box** | Open up the box interior so the selected slip stays visible. Use finer contour strokes. |
| 213 | Your Order Is on the Truck · **Contract tags** | Keep the tied ends readable in both the gray and accent versions. Use finer contour strokes. |
| 214 | Your Order Is on the Truck · **The law book** | Retain the contrast between the magnifier and the book cover. Use finer contour strokes. |
| 215 | Your Order Is on the Truck · **One bakery, three records** | The red string links three tags. Finer edges keep the subjects on the tags readable. Use finer contour strokes. |
| 216 | Your Order Is on the Truck · **A knowledge graph** | Sharpen the links so the nodes read as one connected drawing. Lift dense midtones and refine local edges. |
| 217 | Your Order Is on the Truck · **A stale date** | Leave space around the marked date and clock hands. Use finer contour strokes. |

#### Proofs from 218

![Before and after from 218](proofs/218.jpg)

| No. | Page and drawing | Reason and change |
|---|---|
| 218 | Your Order Is on the Truck · **The unrolled record** | A lighter roll separates the written lines from the curl. Use finer contour strokes. |
| 219 | Your Order Is on the Truck · **Andrej Karpathy** | Neutral shading keeps the portrait in scale with the margin drawings. Lift dense midtones and refine local edges. Save in neutral gray. |
| 220 | Your Order Is on the Truck · **Agent search** | The pale search lines need a dark screen behind them. Lift dense midtones and refine local edges. |
| 221 | Your Order Is on the Truck · **Kitchen tools** | Separate the hanging utensils while retaining the tied accent. Use finer contour strokes. |
| 222 | Your Order Is on the Truck · **The biscuit jar** | Leave the lid and clasp clear against the glass and the red tie. Use finer contour strokes. |
| 223 | Your Order Is on the Truck · **The confused deputy** | Keep the concealed card edges readable under the overlapping shapes. Use finer contour strokes. |
| 224 | Your Order Is on the Truck · **The hidden instruction** | A fine line separates the enclosure from the open envelope. Use finer contour strokes. |
| 225 | Your Order Is on the Truck · **The extra enclosure** | Clarify the second sheet peeking from behind the envelope. Use finer contour strokes. |
| 226 | Your Order Is on the Truck · **The test batch** | Lighten the tray hatching and retain the small red checklist tick. Use finer contour strokes. |
| 227 | Your Order Is on the Truck · **The checked reply** | Keep the check distinct from the envelope fold. Use finer contour strokes. |
| 228 | Your Order Is on the Truck · **Baker with a magnifying glass** | The magnifier needs a clear rim against the baker’s hands. Lift dense midtones and refine local edges. |
| 229 | Folding a Protein, Folding a Shirt · **A sleeve around the arm** | Keep the mechanical wrist distinct from the sleeve across the wide and narrow crops. Lift dense midtones and refine local edges. |

#### Proofs from 230

![Before and after from 230](proofs/230.jpg)

| No. | Page and drawing | Reason and change |
|---|---|
| 230 | Folding a Protein, Folding a Shirt · **A record’s fingerprint** | Separate the grooves from the fingerprint without a heavy outer ring. Use finer contour strokes. |
| 231 | Folding a Protein, Folding a Shirt · **The ranking** | Give the three ranks distinct edges while leaving the winner clear. Use finer contour strokes. |
| 232 | Folding a Protein, Folding a Shirt · **The cooling fan** | Keep the fan blades separate from the computer housing. Use finer contour strokes. |
| 233 | Folding a Protein, Folding a Shirt · **An eye test** | Preserve the targets without changing the eye test. Lift dense midtones and refine local edges. |
| 234 | Folding a Protein, Folding a Shirt · **A typewritten picture** | Reduce the typewriter’s texture so the emerging picture is visible. Use finer contour strokes. |
| 235 | Folding a Protein, Folding a Shirt · **Forecast in a suitcase** | Clarify the weather instruments against the suitcase. Use finer contour strokes. |
| 236 | Folding a Protein, Folding a Shirt · **The scroll in the scanner** | Use finer shading at the scanner opening so the scroll stays legible. Use finer contour strokes. |
| 237 | Folding a Protein, Folding a Shirt · **A protein in the mirror** | The reflection needs the same delicate line as the protein. Lift dense midtones and refine local edges. |
| 238 | Folding a Protein, Folding a Shirt · **Film through a funnel** | Keep the film’s perforations distinct where it meets the funnel. Use finer contour strokes. |
| 239 | Folding a Protein, Folding a Shirt · **A dog in the viewfinder** | The dog needs to stay legible through the viewfinder. Hold the middle grays and refine local edges. |
| 240 | Folding a Protein, Folding a Shirt · **Folding a shirt** | Thin the arm’s joints so the shirt remains easy to find. Use finer contour strokes. |
| 241 | Folding a Protein, Folding a Shirt · **The pigeonholes** | Keep the arrow visible against the row of compartments. Use finer contour strokes. |

#### Proofs from 242

![Before and after from 242](proofs/242.jpg)

| No. | Page and drawing | Reason and change |
|---|---|
| 242 | Folding a Protein, Folding a Shirt · **Supervised learning** | Keep the teacher and robot distinct across the table. Lift dense midtones and refine local edges. |
| 243 | Folding a Protein, Folding a Shirt · **Self-supervised learning** | Preserve the gaps in the stacks while matching the first teaching scene. Lift dense midtones and refine local edges. |
| 244 | Folding a Protein, Folding a Shirt · **Learning from a reward** | Match the preceding lesson without changing the reward or the pose. Lift dense midtones and refine local edges. |
| 245 | Folding a Protein, Folding a Shirt · **Honeybee** | Fine, short strokes separate the wings from the darker body. Use finer contour strokes. |
| 246 | Folding a Protein, Folding a Shirt · **Mouse** | Keep the tail fine and the outline distinct from the white page. Use finer contour strokes. |
| 247 | Folding a Protein, Folding a Shirt · **Beagle** | Preserve the dog’s patches without letting the coat become a solid mass. Use finer contour strokes. |
| 248 | Folding a Protein, Folding a Shirt · **Reader** | Keep the scale figure readable while retaining the pose. Reinforce pale midtones and refine local edges. |
| 249 | Folding a Protein, Folding a Shirt · **Multilayer perceptron** | Keep each node distinct from its converging links. Reinforce pale midtones and refine local edges. |
| 250 | Folding a Protein, Folding a Shirt · **Convolutional network** | Retain the rounded cubes, shaded faces and three-cube window. Local contrast brings out the selected cube. Reinforce pale midtones and refine local edges. |
| 251 | Folding a Protein, Folding a Shirt · **Graph neural network** | Preserve the darker node within the original network. Lift dense midtones and refine local edges. |
| 252 | Folding a Protein, Folding a Shirt · **Transformer** | The crossing arcs need fine separation without altering any endpoint. Reinforce pale midtones and refine local edges. |
| 253 | Folding a Protein, Folding a Shirt · **U-Net** | Keep the return path separate from the deeper central step. Lift dense midtones and refine local edges. |

#### Proofs from 254

![Before and after from 254](proofs/254.jpg)

| No. | Page and drawing | Reason and change |
|---|---|
| 254 | Folding a Protein, Folding a Shirt · **Embedding table** | The spaces between five rounded rows matter. Keep the dark row’s seams and right arrow. Reinforce pale midtones and refine local edges. |
| 255 | Folding a Protein, Folding a Shirt · **Yann LeCun** | Keep the original likeness and crop. Match the other portraits in this essay. Hold the middle grays and refine local edges. |
| 256 | Folding a Protein, Folding a Shirt · **Tomas Mikolov** | Keep the original likeness and crop. Match the other portraits in this essay. Hold the middle grays and refine local edges. |
| 257 | Folding a Protein, Folding a Shirt · **Frank Rosenblatt** | Keep the original likeness and crop. Match the other portraits in this essay. Reinforce pale midtones and refine local edges. |
| 258 | Folding a Protein, Folding a Shirt · **Olaf Ronneberger** | Keep the original likeness and crop. Match the other portraits in this essay. Reinforce pale midtones and refine local edges. |
| 259 | Folding a Protein, Folding a Shirt · **Youssef Nader** | Keep the original likeness and crop. Match the other portraits in this essay. Lift dense midtones and refine local edges. |
| 260 | Folding a Protein, Folding a Shirt · **Luke Farritor** | Keep the original likeness and crop. Match the other portraits in this essay. Reinforce pale midtones and refine local edges. |
| 261 | Folding a Protein, Folding a Shirt · **Julian Schilliger** | Keep the original likeness and crop. Match the other portraits in this essay. Hold the middle grays and refine local edges. |
| 262 | Folding a Protein, Folding a Shirt · **Demis Hassabis** | Keep the original likeness and crop. Match the other portraits in this essay. Hold the middle grays and refine local edges. |
| 263 | Folding a Protein, Folding a Shirt · **John Jumper** | Keep the original likeness and crop. Match the other portraits in this essay. Lift dense midtones and refine local edges. |
| 264 | Folding a Protein, Folding a Shirt · **Mechanical arm** | Keep the joints distinct at the seams of the mechanical arm. Lift dense midtones and refine local edges. |
| 265 | Folding a Protein, Folding a Shirt · **Camera watching a shirt** | Separate the camera from the pale folds of the shirt. Lift dense midtones and refine local edges. |

#### Proofs from 266

![Before and after from 266](proofs/266.jpg)

| No. | Page and drawing | Reason and change |
|---|---|
| 266 | Folding a Protein, Folding a Shirt · **Dog in close-up** | Match the fur tone across the three dog details. Lift dense midtones and refine local edges. |
| 267 | Folding a Protein, Folding a Shirt · **A dog’s eye and nose** | Keep the highlights in the eye and nose. Lift dense midtones and refine local edges. |
| 268 | Folding a Protein, Folding a Shirt · **Dog portrait** | Let the wider portrait resolve at the same contrast as the details. Lift dense midtones and refine local edges. |
| 269 | Folding a Protein, Folding a Shirt · **Earth** | Retain the globe’s soft edge beside the retina. Reinforce pale midtones and refine local edges. |
| 270 | Folding a Protein, Folding a Shirt · **Retina** | Keep the thin internal lines visible without a heavy outline. Hold the middle grays and refine local edges. |
| 271 | Folding a Protein, Folding a Shirt · **Folded protein** | Keep the red ribbon’s depth and intervening gaps. Reinforce pale midtones and refine local edges. |
| 272 | Folding a Protein, Folding a Shirt · **A letter on papyrus** | Preserve the surface texture behind the letter. Reinforce pale midtones and refine local edges. |
| 273 | Folding a Protein, Folding a Shirt · **The recovered letter** | Keep the recovered mark distinct against the paper. Reinforce pale midtones and refine local edges. |
| 281 | Folding a Protein, Folding a Shirt · **Windblown tree and cottage** | Keep the cottage distinct beneath the tree’s moving branches. Reinforce pale midtones and refine local edges. |
| 282 | Folding a Protein, Folding a Shirt · **The rolled scroll** | Give the rolled edges enough contrast to show the scroll’s depth. Reinforce pale midtones and refine local edges. |
| 288 | Same Camera, New Lens · **One camera, two lenses** | Keep the camera and its paired lenses dimensional. Apply matching tones to the moving cover layers. Lift dense midtones and refine local edges. |
| 289 | Same Camera, New Lens · **The candle and the sun** | The flame needs to stay distinct from the rays surrounding it. Use finer contour strokes. |

#### Proofs from 290

![Before and after from 290](proofs/290.jpg)

| No. | Page and drawing | Reason and change |
|---|---|
| 290 | Same Camera, New Lens · **Three lenses** | Keep enough dark glass for highlights to read on all three lenses. Lift dense midtones and refine local edges. |
| 291 | Same Camera, New Lens · **The puffin’s correction** | Preserve the tiny red proofreading mark against the white note. Lift dense midtones and refine local edges. |
| 292 | Same Camera, New Lens · **Five cameras or five lenses** | Retain the count of cameras and lenses and the red distinction between them. Lift dense midtones and refine local edges. |
| 293 | Same Camera, New Lens · **The dictionary lenses** | Separate the dark barrels from their highlights so the characters still feel related. Lift dense midtones and refine local edges. |
| 294 | Same Camera, New Lens · **A definition takes the stage** | Keep the page’s writing clear of the stand and microphone. Lift dense midtones and refine local edges. |
| 295 | Same Camera, New Lens · **Webster** | The spectacles rely on the dark glass beneath them. Retain the glints. Lift dense midtones and refine local edges. |
| 296 | Same Camera, New Lens · **The Devil’s Dictionary** | Keep the red ring curved around the barrel while retaining the horn tips. Lift dense midtones and refine local edges. |
| 297 | Same Camera, New Lens · **Slang** | Preserve the cap’s shadow so the lens still sits underneath it. Lift dense midtones and refine local edges. |
| 298 | Same Camera, New Lens · **The obsolete drawer** | Retain the drawer depth and the small label. Lift dense midtones and refine local edges. |
| 299 | Same Camera, New Lens · **A valve on the pen** | Fine ink separates the red valve from the nib. Use finer contour strokes. |
| 300 | Same Camera, New Lens · **Two padlocks** | The gap in the open shackle needs to read beside the closed one. Use finer contour strokes. |
| 301 | Same Camera, New Lens · **Plug and socket** | Keep the pins distinct from the socket holes. Use finer contour strokes. |

#### Proofs from 302

![Before and after from 302](proofs/302.jpg)

| No. | Page and drawing | Reason and change |
|---|---|
| 302 | Still Point and the cover · **The gallery door** | Keep the open doorway legible as the page fades to white. Hold the middle grays and refine local edges. |
| 303 | Still Point and the cover · **The knot** | Keep the crossing strands distinct at every cover size. Lift dense midtones and refine local edges. |
| 304 | Still Point and the cover · **One space left empty** | Keep the single opening visible in the dense field. Reinforce pale midtones and refine local edges. |
| 305 | Still Point and the cover · **Light across the floor** | Let the floor lines fade toward the doorway. Reinforce pale midtones and refine local edges. |
| 306 | Still Point and the cover · **Linen and ink** | Preserve the soft, uneven edge where the ink meets linen. Lift dense midtones and refine local edges. |
| 307 | Still Point and the cover · **The matchstick** | Keep the small detail at the match head legible. Lift dense midtones and refine local edges. |
| 308 | Still Point and the cover · **Four holes** | Keep the four holes distinct from the shaded rim. Lift dense midtones and refine local edges. |
| 309 | About, privacy and navigation · **The octopus in the armchair** | Separate the curling arms from the chair and book. Hold the middle grays and refine local edges. |
| 310 | About, privacy and navigation · **The globe** | Keep the delicate coastline legible on the small globe. Reinforce pale midtones and refine local edges. |
| 311 | About, privacy and navigation · **A single grain of rice** | Let the single grain remain visible against the pale pan. Lift dense midtones and refine local edges. |
| 312 | About, privacy and navigation · **The sealed letter** | A fine slot edge leaves the sealed envelope readable against the shadows. Use finer contour strokes. |
| 313 | About, privacy and navigation · **A pocket for two devices** | Keep the two devices distinct above the pocket. Use finer contour strokes. |

#### Proofs from 314

![Before and after from 314](proofs/314.jpg)

| No. | Page and drawing | Reason and change |
|---|---|
| 314 | About, privacy and navigation · **The cartographer’s table** | Preserve the red route mark and separate the map folds from the line. Reinforce pale midtones and refine local edges. |
| 315 | About, privacy and navigation · **The door to a brick wall** | Keep the recessed brickwork darker than the door edge. Lift dense midtones and refine local edges. |
| 316 | About, privacy and navigation · **The miniature index** | Preserve the divisions between miniature drawings without making the border dominant. Reinforce pale midtones and refine local edges. |
| 317 | The menu · **Knot** | The crossing of the strands must read at menu size. Use finer contour strokes. |
| 318 | The menu · **Horned lens** | Keep the little horns distinct from the lens rim. Use finer contour strokes. |
| 319 | The menu · **Phone and speech bubble** | Separate the three dots from the phone and bubble. Use finer contour strokes. |
| 320 | The menu · **Elephant** | Keep the trunk distinct from the narrow picture frame. Use finer contour strokes. |
| 321 | The menu · **Young reader** | Preserve the reader’s expression and the angle of the book. Reinforce pale midtones and refine local edges. |
| 322 | The menu · **Mechanical pen** | Separate the pen tip from the articulated hand. Use finer contour strokes. |
| 323 | The menu · **Brain** | Give the folds a clear silhouette without filling the central gap. Use finer contour strokes. |
| 324 | The menu · **Inspector** | Keep the inspector’s profile and soften the surrounding shading. Reinforce pale midtones and refine local edges. |
| 325 | The menu · **Magnifier** | Keep the lens open and the handle readable at 56 pixels. Use finer contour strokes. |

#### Proofs from 326

![Before and after from 326](proofs/326.jpg)

| No. | Page and drawing | Reason and change |
|---|---|
| 326 | The menu · **Open book** | The central fold needs to separate the two pages. Use finer contour strokes. |
| 327 | The menu · **Loaf** | A lighter crust keeps the loaf legible at menu size. Use finer contour strokes. |
| 328 | The menu · **Shirt collar** | The opening inside the collar needs to remain distinct. Use finer contour strokes. |
| 329 | The menu · **Globe** | Keep the coastline visible without adding weight to the globe. Reinforce pale midtones and refine local edges. |
| 330 | The menu · **Scales** | Fine chains keep the pans separate from the beam. Use finer contour strokes. |
| 331 | The menu · **Map** | Keep the map’s route visible above the folds. Reinforce pale midtones and refine local edges. |
