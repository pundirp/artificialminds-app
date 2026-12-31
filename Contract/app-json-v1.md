# `/app.json`, schema 1: the contract between the website and the app

For the engineer who adds the `app.json` generator to the website's publish tool. Written 10 December 2026 (sitting 7) against the app on `main`. The app's reader is `AMCore/Sources/AMCore/Index/IndexDecoder.swift`; its tests read `AMCore/Tests/AMCoreTests/Fixtures/app.json`, which is byte for byte the working copy `web/site-work/app.json` (9 December 2026, 02:34). Every example below is taken from that file unless it says otherwise.

**NOW** means the app reads the field from `app.json` today and behaves worse without it. **LATER** means the app carries a bundled stand-in today (named in the field's row) or ignores the field; when the field is published, a small app change switches to it. Publishing a LATER field early never breaks the app: unknown fields are ignored.

## 1. Where, how, when

- Address: `https://artificial-minds.org/app.json`. HTTPS, status 200, no redirect, `Content-Type: application/json`, UTF-8 without a byte order mark.
- The app asks at most once every 10 minutes, with `If-None-Match` when it holds the copy the ETag describes. GitHub Pages' ETags are enough; nothing to configure.
- **Build it last.** Every `hash` and `bytes` must be computed from the files exactly as they are published, after every other step of the publish has touched them (see section 5). Today 16 of the 17 pieces in the working copy carry a stale hash, because the pages were edited after the index was built.
- Order of publishing: pages and pictures first, then `search-index.json`, then `app.json`, in one push if possible. An `app.json` that names a page not yet live costs a reader a "This did not load." screen.

## 2. How the app treats what it reads

Strict where a mistake could not be undone on a reader's phone, lenient everywhere else.

The whole file is refused, and the last good copy kept, when:
- it is not a JSON object;
- `schema` is missing, or its major number is not 1 (`2`, `"2.0"` are refused; `1`, `"1"`, `1.1`, `"1.4"` are read);
- `site` names another host;
- no piece has status `live`;
- two pieces share an `id`.

A piece is skipped (the rest of the file is kept) when it lacks `id`, `kind`, `url` on the site's host, or `title`. A picture is skipped when it lacks `id`, `title` or `file`; a repeated picture id keeps the first.

**A missing or malformed optional field is dropped alone**, and the app uses the default named in its row. Wrong type, an address on another host, a hash that is not 64 hex characters, a date that is not `YYYY`, `YYYY-MM` or `YYYY-MM-DD`: each is treated as absent. Unknown fields, at any level, are ignored. An unknown `kind` opens in the reader with the share picture. **An unknown `status` hides the piece.**

Addresses: absolute `https://artificial-minds.org/...` or relative to `site`. The app keeps only addresses on `artificial-minds.org`. Spaces and other reserved characters must be percent-encoded (`Opus%205.5`).

Schema changes: adding a field is a minor step (`"schema": "1.1"`, optional; the app reads `1` and `1.x` alike). Changing a field's type or meaning is a new major and goes to a new address (`/app-v2.json`), never to this one.

## 3. Top level

| Field | Type | Meaning | Example | App |
|---|---|---|---|---|
| `schema` | number or string | Major schema, optionally with a minor | `1` | NOW, required |
| `generated` | string, UTC, exactly as `2026-12-31T13:51:46Z`: whole seconds, no fraction, and `Z` | When the file was built. **The app keeps the list with the later moment**: a file that is older than the list in use is not taken, so a file that is published again needs a new moment. A moment of another form, or of more than an hour from now by the Date line of the site's answer, counts as none | `"2026-12-31T13:51:46Z"` | NOW, optional: a file without it replaces the list in use |
| `site` | string | The site's root; relative addresses resolve against it | `"https://artificial-minds.org/"` | NOW, optional (default that value); another host refuses the file |
| `pieces` | array of Piece | Every essay, experiment and the gallery, in the website's home order, **including held and withdrawn ones** (the app removes withdrawn ones from its store, Spotlight and Continue reading) | 17 items | NOW, required |
| `moved` | array of `{old, new}` | Pages that moved; links and saved reading places follow them | `{"old": ".../did-ai-write-this/did-ai-write-this.html", "new": ".../did-ai-write-this/a-likely-story.html"}` | NOW, optional (default none) |
| `gallery` | object `{url, data, hash, bytes}` | The collection page and its `data.js`, for offline keeping | `{"url": ".../stillpoint/collection.html", "data": ".../stillpoint/data.js", "hash": "c093...1e05", "bytes": 47796}` | NOW, optional |
| `pictures` | array of Picture | Every gallery picture, in the collection's order | 99 items | NOW, optional (the gallery is empty without it) |
| `retired` | array of string ids, or of `{id, retired}` | Pictures taken out of the gallery; the app drops them | `[]` | NOW, optional |
| `rotation` | object `{start, ids}` | Today's picture: `ids[(days from start to the reader's local date) mod count]`, changing at local midnight. `start` is `YYYY-MM-DD`; `ids` are picture ids | not published | LATER. Stand-in: the mock's mulberry32 shuffle of `pictures`, reproduced bit for bit (TodayTests). Publish the order the website itself uses, so the site and the app show the same picture on the same day |
| `home` | object, see section 6 | Home's heading, introduction, and later its cards' art | not published | `heading` and `intro`: NOW (read today; default the website's own words, bundled). `cards`: LATER |

## 3a. Schema 1.1: top-level `files` (added 17 December 2026)

One optional field, added as a minor step. A file with it says `"schema": "1.1"`. A build that reads only version 1 ignores the field and reads the rest as before; this build reads a file with or without it.

| Field | Type | Meaning | Example | App |
|---|---|---|---|---|
| `files` | array of File (`{url, hash, bytes}`) | Other files the app shows from the site, with their hashes: About (`about/about.html`), the privacy policy (`privacy/privacy.html`), and every picture, style sheet (`design/fonts/fonts.css`), font and script that a page or one of the app's own screens loads, including Home's card pictures, the menu drawings and the gallery's pictures at every size | `{"url": "https://artificial-minds.org/privacy/privacy.html", "hash": "f0590992...c8dc284", "bytes": 89725}` | NOW (this build). Optional; without it About, the privacy policy and a file replaced under the same name keep the copy on the device |

How the app uses it:
- The app looks up the hash of any address in one table: the top-level `files` first, then each piece's `url`, `files` and `gallery`. Where a piece and `files` both name an address, the piece's hash is used.
- A file listed with a hash the device does not hold: the copy on the device shows at once, the listed copy is fetched behind it, and the next look shows it. A file with no hash anywhere: the copy on the device answers for good.
- A change in `files` alone (say, only About changed) is news: the app puts the new index in front of the reader and fetches `search-index.json` again.
- `files` is not a list of things to keep offline. Nothing in it is fetched ahead; each file is fetched when a page or a screen asks for it.

Rules that hold for every hash in the file, `files` included (section 5 has the formula):
- A download that does not match its listed hash, for an address the device already has a copy of, is refused. The good copy stays, and the app asks again at the next check (at most every 10 minutes, and at every launch). Only a file the device has never had is shown when it does not match.
- A file that would take away more than half of the pieces shown now (left out, held or withdrawn in one go) is refused as half-built (`tooManyRemoved`). Remove pieces a few at a time, or mark them `withdrawn`.

## 4. Piece

| Field | Type | Meaning | Example | App |
|---|---|---|---|---|
| `id` | string (a number is read as its text) | The piece's id, unique in the file. Do not reuse an old id for another piece. The app keys reading places by address, not id, so an id may change; a new id that collides with a project number makes `partOf` ambiguous (section 5) | `"2b"`, `"mirror-search"` | NOW, required |
| `kind` | string | `essay`, `experiment` or `gallery`; anything else opens in the reader | `"essay"` | NOW, required |
| `url` | string | The page | `".../artificial-minds-and-the-law/artificial-minds-and-the-law.html"` | NOW, required |
| `title` | string | Title | `"Artificial Minds and the Law"` | NOW, required |
| `status` | string | `live` (shown), `held` (not shown yet), `withdrawn` (removed from the device). Missing means live; anything else hides it | `"live"` | NOW |
| `date` | `YYYY`, `YYYY-MM` or `YYYY-MM-DD` | First published; Latest's order and dates (undated last) | `"2026-12-02"` | NOW, optional |
| `modified` | same | Last real change to the text; Latest's "Updated" mark | `"2026-12-02"` | NOW, optional |
| `description` | string | Spotlight's text; the line under the title when `card.line` and `subtitle` are missing | (2a's meta description) | NOW, optional |
| `subtitle` | string | Second choice for the line under the title | `"Try to catch the one doing the reading."` | NOW, optional |
| `card` | Image with `line` | Home's band picture, Latest's thumbnail, Spotlight's picture. `line` is the card's sentence | `{"url": ".../hero-cutter-white-740.webp", "width": 740, "height": 493, "alt": "", "line": "Can an AI own property, ..."}` | NOW, optional (falls back to `image`, then a tint) |
| `image` | Image | The share picture (og), used for unknown kinds and as a fallback | `{"url": ".../og/artificial-minds-and-the-law-2026-12-02.jpg", "width": 1200, "height": 630, "alt": "A pen drawing ..."}` | NOW, optional |
| `project` | string | The home card's project number | `"2"` | NOW, optional |
| `partOf` | string | **The id of the piece this one belongs under.** See section 5 | `"2a"` (an experiment); today 2b says `"2"` | NOW, optional |
| `label` | string | Short name in a list of parts | `"Experiment 1"` | NOW, optional |
| `experiments` | array of piece ids | The essay's experiments, in order (Experiments tab) | `["mirror-search", "human-or-machine", ...]` on 2a | NOW, optional |
| `chapters` | array of `{num?, title, id, sections?}` | Contents, and Spotlight's chapter items. `id` is the heading's anchor on the page. `num`: the number that the page prints, without a point. `sections` (28 December 2026): the numbered sections under a chapter, `{num, title, id}` each, which the article's own Contents shows one step in; the site map and Search leave them out | `{"num": "I", "title": "Is there anyone in there to feel? First, the artificial mind", "id": "ch1"}` | NOW, optional |
| `appendix` | same | Contents' appendix entries | `{"title": "Appendix", "id": "appendix"}` | NOW, optional |
| `was` | string or array of strings | The piece's earlier addresses | `[".../why-so-much-data/why-so-much-data.html"]` | NOW, optional |
| `hash` | string, 64 lowercase hex | SHA-256 of the page's bytes as published (section 5) | `"ae0d5745...5daa7"` | NOW, optional; must be right (section 5) |
| `bytes` | integer | Length of those bytes | `342544` | NOW, optional; Settings' sizes |
| `gallery` | `{url, title, hash, bytes}` | On the gallery piece only: its second page, The Collection | `{"url": ".../stillpoint/collection.html", "title": "The Collection", "hash": "58be...e385", "bytes": 286069}` | NOW, optional |
| `lang` | string | Language | `"en"` | read, not used |
| `textMax` | number, 1.00 to 2.00 | The largest text factor at which the page still fits 320 CSS px with no sideways scrolling, measured by the publish tool | not published | LATER. Default 1.35 (today's measured ceiling). Needed before the app can claim Larger Text |
| `minutes` | integer, 1 to 600 | Minutes to read the essay, for Home's open card ("September 2026 · 21 min"). The app's own count is the words before the appendix at 230 a minute | not published | LATER, read by the app when present. Stand-in: `Starter/reading-minutes.json`, made by `tools/reading-minutes.py` from the bundled pages |
| `files` | array of File | Every file the page loads (pictures with every srcset size, style sheets, fonts, scripts), with hash and bytes | not published | LATER. Today the app learns them by reading the page (`PageAssets`). Gives Settings true sizes and checked files |
| `text` | File | Reserved: a text-only copy of the piece | not published | LATER, read but nothing depends on it; do not publish in 1.0 |

**Image**: `{url (required), width, height, alt, line}`; `width` and `height` in pixels of the file. Missing sizes: the app uses the box it is drawn in.

**File**: `{url (required), hash, bytes}`, or a bare address string.

## 5. The two things that are wrong today

**Hashes.** `hash` is the SHA-256, in lowercase hex, of the exact bytes the server sends for that address (the file as it sits in the published repository; HTTP compression is undone before hashing). `bytes` is their count. Both must be computed **after** every other publish step has written the file (minifying, menu injection, the Search row, anything). The app copes with a wrong hash (it keeps the page under the hash it computes itself and fetches it again next time), but every stale hash costs readers a download and leaves offline copies uncertain. The publish tool should refuse to go live when any hash or size disagrees: the check is `IndexAudit.check(index, pages:)` in AMCore (findings `staleHash`, `staleBytes`), easy to repeat in Python.

**`partOf`.** Today it has two meanings: the experiments say `"partOf": "2a"` (a piece id), while 2b and 6b say `"2"` and `"6"` (a project number; and a project number can also be a piece id: `"3"` is both piece 3 and project 3). The contract: **`partOf` always names a piece id.** 2b becomes `"2a"`, 6b becomes `"6a"`; the project stays in `project`. The app reads both forms today (rule in `PartOf`: own project number, then a piece id, then a project number, else none), so the change is safe to publish at once; `IndexAudit` flags the old form.

## 6. Pictures and Home

**Picture** (top-level `pictures`):

| Field | Type | Meaning | Example | App |
|---|---|---|---|---|
| `id` | string | Lasting id; the address is `collection.html#<id>` | `"eight-hundred-years-on-one-stone"` | NOW, required |
| `title` | string | | `"Eight Hundred Years on One Stone"` | NOW, required |
| `file` | string | The full-size file | `".../stillpoint/_img/Opus%205.5/eight-hundred-years-on-one-stone.jpg"` | NOW, required |
| `width`, `height` | integers | Pixels of `file` | `1800`, `1800` | NOW (missing: drawn square) |
| `sizes` | object, width as a string to address | The smaller copies. **These now exist on the live site** (`-600w` and `-1200w`, data.js `widths`); copy every entry of `widths`, percent-encoded. The grid and the widget take 600, the viewer the smallest copy at least as wide as the screen needs, else `file` | `{"600": ".../eight-hundred-years-on-one-stone-600w.jpg", "1200": ".../eight-hundred-years-on-one-stone-1200w.jpg"}` | NOW. Missing or 404: the full file is used (more data, slower) |
| `maker` | string | data.js `artist`, verbatim | `"Opus 4.8 featuring Fable 5.2"` | NOW, optional |
| `note` | string | The "i" text | | NOW, optional |
| `url` | string | `collection.html#<id>` | | NOW, optional |
| `colour` | `#rrggbb` | The tint shown while the picture loads; today equals data.js `lc` | `"#adafa7"` | NOW, optional (`avg` is read as a synonym) |
| `lbl` | `"d"` or `"l"` | data.js `lbl`, verbatim: the shadow under the maker's name (`"l"` light, anything else dark) | `"d"` | LATER. Stand-in: `Starter/gallery-marks.json` |
| `mark` | `#rrggbb` | data.js `lc`: the colour of the maker's name on the picture | `"#adafa7"` | LATER, same stand-in |
| `bytes` | integer | Size of `file` | | LATER: Settings' gallery size (today blank) |
| `sizeBytes` | object, width to integer | Size of each copy in `sizes` | `{"600": 61234, "1200": 210345}` | LATER, same. (A new field, so `sizes` keeps its type) |
| `focus` | `{x, y}`, each 0 to 1 | The point the widget keeps when it crops | `{"x": 0.5, "y": 0.4}` | LATER. Default: the centre |
| `was` | string or array | Earlier ids that should reach this picture | | LATER, optional |
| `added`, `retired` | dates | | | read; `retired` hides the picture |

**Home** (top-level `home`):

| Field | Type | Meaning | App |
|---|---|---|---|
| `home.heading` | string | Home's heading. Example: `"Getting to know the new artificial minds among us"` | NOW. Default: the website's words, bundled |
| `home.intro` | array of strings | The introduction's paragraphs, plain text | NOW, same default |
| `home.cards` | array of Card | Home's art per band, matched to pieces by `address` | LATER. Stand-in: `Starter/home-art.json` (`tools/home-art.py`) |

**Card** (`home.cards[]`): the shape of `Starter/home-art.json`'s `cards`, which the app already decodes (`HomeArt.decode`), plus `motion`:
- `n` (int, the band's number), `address` (the piece's url).
- `closed` (array of strings: the title as the closed band shows it) and `lines` (array of `{t, nowrap}`: the title's lines where the website breaks it, cards 6 and 10).
- `when` (string as Home prints it: `"May 2026 · Updated Nov 2026"`).
- `kind`: `one`, `mosaic` (the gallery's six), `pair` or `layers`. `far`: width over height of the open drawing (`1.7769`).
- `alt`: the open drawing's description.
- `pics`: array of `{url, w, h, alt, tint}`. `tint` is the `#rrggbb` shown before the picture arrives (`"#121212"`).
- `frame` (one, pair, layers) or `frames` (one per picture, mosaic): the website's `FRAMES` entry, boxes as fractions of the picture `[left, top, right, bottom]`: `ink` (where the drawing is), `bs` (the band's subject), `ss` (the slice's subject, which also means "fill"), `bclip`, `bink`. Example, card 4: `{"ink": [0,0,1,1], "bs": [0,0,1,1], "ss": [0.06,0,0.9,0.766]}`. The app's `SliceFrame.band` is the website's `frameB` line for line (60 vectors).
- `motion` (string, new): which CardFX plays when the card is open. Names: `bubble` (card 2), `roots` (3), `hand` (4), `lattice` (5), `lamp` (6), `foot` (7), `gust` (8), `arm` (9), `lenses` (10); absent or unknown means still. Today the app chooses by card number, which breaks the day a card is added or reordered.

Reader covers (`Starter/covers.json`, where each essay's page sets its title and picture at measured widths) stay bundled for 1.0: they need a browser to measure and are refreshed with `tools/covers.py`. Not part of this contract.

## 7. The universal-links file

Path: `https://artificial-minds.org/.well-known/apple-app-site-association` (no extension), HTTPS, status 200, no redirect, `Content-Type: application/json`. GitHub Pages serves `.well-known` only when the repository has a `.nojekyll` file (or `include: [".well-known"]` in `_config.yml`). Today: 404. Content, as in `Website/apple-app-site-association`:

```json
{
  "applinks": {
    "details": [
      {
        "appIDs": ["R4UBQGZ5K9.org.artificial-minds.app"],
        "components": [
          { "/": "/stats/*", "exclude": true, "comment": "The stats page stays in Safari." },
          { "/": "/site-map/*", "exclude": true, "comment": "The site map stays in Safari; the app has its own Search." },
          { "/": "/404.html", "exclude": true },
          { "/": "/", "comment": "Home." },
          { "/": "/index.html" },
          { "/": "/stillpoint/*" },
          { "/": "/can-artificial-minds-feel/*" },
          { "/": "/artificial-minds-and-the-law/*" },
          { "/": "/why-so-much-data/*" },
          { "/": "/did-ai-write-this/*" },
          { "/": "/artificial-mind-of-your-own/*" },
          { "/": "/A-Salon-of-Witnesses/*" },
          { "/": "/AI-future-canon/*" },
          { "/": "/feeding-an-ai-agent-the-facts/*" },
          { "/": "/folding-a-protein-folding-a-shirt/*" },
          { "/": "/lora-fine-tuning/*" }
        ]
      }
    ]
  }
}
```

It lists each piece's folder, not every page, so the About page, the privacy policy, the stats and the site map open in Safari. A new piece in a new folder needs one line here (the generator can write it from `pieces[].url`'s first folder). Apple's CDN fetches the file when the app is installed, so a change reaches phones within about a day.

## 8. Checklist for the generator

1. Run after every other publish step. Read the files from the output folder, not from sources.
2. For each piece: every field in section 4 marked NOW; `hash` and `bytes` from the output bytes; `partOf` as a piece id.
3. `gallery` and the gallery piece's `gallery`: hash and bytes of `collection.html` and `data.js`.
4. `pictures` from `stillpoint/data.js` (`GALLERY`), in its order: `src` to `file`, `w`/`h`, `artist` to `maker`, `lc` to `colour` (and later `mark`), `widths` to `sizes`, all addresses absolute and percent-encoded. `GALLERY_RETIRED` to `retired`.
5. `moved` and `was` from the site's redirect list.
6. Validate: no duplicate ids, at least one live piece, every address on the site and answering 200 after the push, every hash re-computed and equal (IndexAudit).
7. Write `app.json` last, then `.well-known/apple-app-site-association` if a folder was added.
