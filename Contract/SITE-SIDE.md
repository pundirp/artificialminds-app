# The website's side: publishing `app.json` so installed apps follow the site

For whoever adds the `app.json` generator to the website's publish script (`_publish/publish.py`). Written 17 December 2026 on the app branch `feature/follow-the-site`. The field-by-field contract is `Contract/app-json-v1.md` (schema 1, and section 3a for schema 1.1). This file says what to build, how to check it, in what order to publish, how to test before the first real publish, and how to roll back.

## 1. What happens when `app.json` goes live

Every installed copy of the app asks for `https://artificial-minds.org/app.json` at each launch, when it comes to the front (at most every 10 minutes), on a pull to refresh on Home, and when the network comes back. Today the site has no such file, so the app shows the pages it was built with. From the moment the file is live, every installed copy follows it: new and changed essays, experiments, removals, moves, gallery pictures, search words, and (with schema 1.1 `files`) About, the privacy policy and pictures replaced under the same name. No App Store update is needed for any of these.

So the file is as live as the site itself. A draft, a test file or a half-built file at that address reaches every reader. The app refuses some bad files (section 6), but a file that is valid and wrong is followed.

## 2. Order of publishing: pages first, `app.json` last

1. Build the whole site as today: every page, picture, style sheet, font, script, `search-index.json`, the site map, the menus.
2. Generate `app.json` from the folder exactly as it will be published (after every other step has written its files). Never from sources.
3. Run the checks in section 5 on that folder. Stop on any FAIL.
4. Push 1: everything except `app.json`. Wait for `publish.py` to verify the live bytes, as it does today.
5. Push 2: `app.json` alone. Wait for the same verification.

Why two pushes: an app that reads the new `app.json` asks for the pages it names at once. A page that is not live yet costs a reader with no copy of it "This did not load.", and a reader with an older copy keeps that copy until the next check. `search-index.json` must be live before `app.json`, because the app fetches the search words right after it takes a new index.

One push for both is acceptable when the pages and `app.json` land in the same commit, because GitHub Pages deploys a commit whole. The app also copes with a page cached by the CDN for a few minutes: it retries once with `?h=<hash>` to get past the cache, refuses bytes that do not match, keeps its own copy, and asks again later. Two pushes remove even that window.

## 3. The fields

The full rules for each field are in `Contract/app-json-v1.md`. The words a reader sees must be taken verbatim from where the site already holds them; `tools/sync-index-words.py` in the app repository maps each field to its place on the site (page titles, meta descriptions, card lines, experiment labels, chapter headings) and is the reference for the generator.

Top level:

| Field | Value | Where it comes from |
|---|---|---|
| `schema` | `"1.1"` | fixed. A version 1 app ignores `files` and reads the rest |
| `generated` | UTC time of the build, exactly as `"2026-12-31T13:51:46Z"`: whole seconds, no fraction. New at each build, also when an old list is published again: the app does not take a list that is older than its own. The publish tool stops when it is more than a few minutes from the true UTC time, or not later than that of the live list | the clock |
| `site` | `"https://artificial-minds.org/"` | fixed |
| `pieces` | one Piece per essay, experiment and the gallery, in the home page's order, including held and withdrawn ones | the home page's list and each page |
| `moved` | `{old, new}` for each page that moved | the four redirect pages (`did-ai-write-this.html`, `feeding-an-ai-agent-the-facts.html`, `an-artificial-mind-of-your-own.html`, `why-so-much-data.html`) and any later one |
| `gallery` | `{url, data, hash, bytes}`: `stillpoint/collection.html` and `stillpoint/data.js` | the published files |
| `pictures` | one Picture per gallery picture, in `data.js`'s order | `stillpoint/data.js` (`GALLERY`) |
| `retired` | ids of pictures taken out | `data.js` (`GALLERY_RETIRED`) |
| `files` | one File `{url, hash, bytes}` for every other file the app shows (section 3a of the contract) | the published folder |

Piece (every field the app reads today):

| Field | Value |
|---|---|
| `id` | the piece's lasting id (`"10"`, `"2a"`, `"mirror-search"`). Never reuse an old id |
| `kind` | `essay`, `experiment` or `gallery` |
| `url` | the page's absolute address, percent-encoded |
| `title` | the page's title as the home page shows it |
| `status` | `live`, `held` or `withdrawn` |
| `date`, `modified` | `YYYY-MM-DD` (or `YYYY-MM`): first published, last real change of the text |
| `description` | the page's meta description |
| `subtitle` | the page's subtitle, where it has one |
| `card` | `{url, width, height, alt, line}`: the home card's picture and sentence |
| `image` | `{url, width, height, alt}`: the share picture (`og:image`) |
| `project` | the home card's project number |
| `partOf` | the id of the piece this one belongs under (an experiment: its essay; 2b: `"2a"`; 6b: `"6a"`) |
| `label` | the short name in a list of parts (`"Experiment 1"`) |
| `experiments` | on an essay: its experiments' ids, in order |
| `chapters`, `appendix` | `{num, title, id}` per Contents entry, with the number that the page's own Contents prints, and `sections` where that Contents lists numbered sections under a chapter (1.1, 1.2 and so on); `id` must be an `id` on the page (`tools/check-pages.py` reports any that is not) |
| `was` | earlier addresses of the page |
| `hash`, `bytes` | of the page as published (section 4) |
| `gallery` | on the gallery piece only: `{url, title, hash, bytes}` for `stillpoint/collection.html` |
| `lang` | `"en"` |
| `files` | optional: the files this page loads, each `{url, hash, bytes}`. The top-level `files` does the same job for the app; use one or the other, or both (a piece's hash wins where both name an address) |

Do not publish yet: `rotation`, `home`, `textMax`, `text`. The app has bundled stand-ins for them; publishing `home` would replace Home's heading and introduction with whatever the file says.

Picture: `id`, `title`, `file`, `width`, `height`, `sizes` (every entry of `data.js` `widths`, as `{"600": url, "1200": url}`), `maker` (`artist`, verbatim), `note`, `url` (`collection.html#<id>`), `colour` (`lc`). All addresses absolute and percent-encoded (`Opus%205.5`).

What goes in the top-level `files`: About (`about/about.html`), the privacy policy (`privacy/privacy.html`), and every picture, style sheet, font and script any page or the app's own screens load: each page's pictures at every size, `design/fonts/fonts.css` and the font files, the home cards' pictures (`img/home/...`), the menu drawings (`img/menu/p<id>.webp`), the gallery's pictures at every size. The simplest correct rule: every file under the published folder except `app.json` itself, `stats/`, `site-map/`, the redirect pages and `.well-known/`. The file grows by about 120 bytes per entry before compression; the app asks for it with `If-None-Match`, so an unchanged file costs a 304.

## 4. How each hash is computed

`hash` is the SHA-256 of the exact bytes the server sends for that address (the file as it sits in the published repository), written as 64 lowercase hexadecimal characters. `bytes` is the number of those bytes. No normalising: no line-ending change, no trimming, no re-encoding.

- The app's function: `SHA256Hex.hash(_:)` in `AMCore/Sources/AMCore/Util/SHA256.swift` (CryptoKit on Apple devices, a portable copy on Linux checked against the FIPS 180-4 vectors).
- The same in Python: `hashlib.sha256(open(path, "rb").read()).hexdigest()` and `os.path.getsize(path)`.
- Check your code first on the empty input: `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855`.

Worked examples, from the copies bundled in the app (`Pages/` in the public app repository; the file name on the left of each line is the bundled copy, so the other side can download it and run its own code on it):

| Address | Bundled copy | `hash` | `bytes` |
|---|---|---|---|
| `https://artificial-minds.org/privacy/privacy.html` | `Pages/5c087ff09ff143034622.html` | `f0590992b2396ab0fe48402596d3e956eb5d152877997a4a3e71afb38c8dc284` | `89725` |
| `https://artificial-minds.org/design/fonts/fonts.css` | `Pages/04364ab029b6deda400b.css` | `c9668aa826911e9370a004c162285d5cb0c6f94d610215fdc85ecf97af252b92` | `6252` |
| `https://artificial-minds.org/lora-fine-tuning/same-camera-new-lens.html` | `Pages/21733584940a6af6c76e.html` | `112e5cdb2878f6f56b7df3d6ade9d58045182d1779ce06d330fe64ca07631123` | `235874` |

The third line is piece 10 of `Starter/app.json` as shipped: `"hash": "112e5cdb...07631123", "bytes": 235874`. If the site's current file for that address has other bytes, its hash differs; that is expected after any edit.

Addresses: the app files each hash under the address with its query and fragment removed and with percent-escapes of letters, digits and `-._~` decoded (`SiteURL.key`). Write each address once, percent-encoded as the server expects (`Opus%205.5`), and the app matches it.

## 5. Checks before publishing

Run both on the folder as it will be published, with `app.json` already written into it. Either one failing stops the publish.

1. The page hooks the app's reader layer relies on:
   `python3 tools/check-pages.py SITE_FOLDER --baseline tools/page-hooks.json`
   (Python standard library; the two files come from the app repository.) It reports, for each page in `app.json` plus About and the privacy policy, the running head, the h1 and its date line, `[data-end]`, the Contents ids, and the class names the app's seven patches look for. A hook a page had in the baseline and has lost is a FAIL: the site renamed something the app uses, and that feature of the app would stop without an error. Agree such a change with the app first. A Contents id in `app.json` that names no heading on the page is a FAIL too.
2. The round trip through the app's own index code:
   `swift run --package-path AMCore am-index-check SITE_FOLDER --previous LIVE_APP_JSON`
   (from a clone of the app repository; runs on the Mac with Xcode's Swift, and on Linux with Swift 6.4). It reads `app.json` with `IndexDecoder`, exactly as an installed app does, and fails when the app would refuse the file, when the app would skip a piece or a picture, when a page a shown piece names is not in the folder, when any listed hash or size differs from the published bytes, or (with `--previous`, the `app.json` live now) when installed apps would refuse the file for removing more than half of the shown pieces at once. It also prints what an installed app would see change (added, changed, removed). Exit status 0 is the go.

If Swift cannot run where `publish.py` runs, repeat the hash and size check in Python (section 4) for every `hash` in the file, check that every shown piece's `url` is in the folder, and run `am-index-check` on a copy of the folder elsewhere before the first publish and after any change to the generator.

After push 2, fetch the live `app.json` and compare it byte for byte with the file built, as `publish.py` already does for every changed file.

## 6. What installed apps refuse, and what they follow

Refused, and the last good index stays (proven in `AMCore/Tests/AMCoreTests/FollowTheSiteTests.swift`): an empty answer, a cut or truncated file, an HTML page answered with 200, anything that is not a JSON object, no `schema`, a major schema other than 1, another host in `site`, no live piece, two pieces with one id, and a file that removes more than half of the pieces shown now (left out, held or withdrawn in one go). A 404, a 500 or no connection also change nothing.

A page or file whose bytes do not match its listed hash is refused where the device already has a copy (the copy stays, and the app asks again at the next check); a page the device never had is shown even if it does not match, because the alternative is "This did not load.". So a stale hash is never a disaster, but it leaves readers on old copies: section 5 must pass.

Followed: anything else. Removing pieces: a few at a time, or mark them `withdrawn` (the app then removes them from Home, Latest, Spotlight and the device, and a link to one says it was withdrawn).

## 7. Testing against another address before the first real publish

The shipped app has no setting that changes the address. The index code takes one, and Debug builds have a test switch:

- In code: `IndexSync(client:folder:address:)` in `AMCore/Sources/AMCore/Sync/IndexSync.swift` (default `IndexSync.address`, `https://artificial-minds.org/app.json`). The AMCore tests use it with a fake network.
- In a Debug build on a simulator: the launch argument `-uiTestingSiteAt <port>` (`App/Support/TestSwitch.swift`, `App/Support/LocalSiteClient.swift`) sends every request the app makes for the site, `app.json` included, to `http://127.0.0.1:<port>/`. Nothing goes to the live site. A Release build (TestFlight, the App Store) holds none of this.

The steps for a candidate site:
1. Put the candidate folder (with its `app.json`) at `TEST/a`, and the site as the app ships it, or the site live now, at `TEST/now` if you want to compare.
2. `python3 Testing/follow-site/site-server.py TEST TEST/port TEST/server.log` serves `TEST/a` on 127.0.0.1 at the port it writes to `TEST/port` (`/__am/use?v=now` switches to another folder).
3. Run the app's Debug build on a simulator with the launch arguments `-uiTesting -uiTestingSiteAt <port>`, and look: Home, Latest, the new pages, About, the gallery, a search for a new word.
4. `FollowTheSiteTests` (with `Testing/follow-site/make-sites.py`) is the automatic version of this, with a small made-up version B: run it after any change to the app's refresh code.

## 8. Rolling back

- To undo a publish: publish the previous `app.json` again (`publish.py` keeps the live versions in `exploration/site-history`), with the pages it names. Installed apps take it at their next check: the next launch, a return to the app after 10 minutes, or a pull to refresh on Home. It is a normal file to them: pieces it lists come back, pieces it drops go.
- Roll back the pages with it, or rebuild `app.json` from the pages that are live. An old `app.json` over new pages lists hashes the pages no longer have: apps then keep whatever copies they hold and ask again at every check.
- Deleting `app.json` does not roll back. A 404 changes nothing, so every app keeps the last file it took, bad or good, and never returns to the pages it shipped with. Only a corrected file undoes a wrong one.
- To stop following the site altogether, publish an `app.json` that matches the shipped one (`Starter/app.json` of the app build in the App Store): apps then show the copies they carry.

## 9. What still needs an app update

The app's own screens and words, the reader layer (`Contract/reader.css`, `Contract/reader.js`), and the lists compiled into the app: the reader's cover plan (`Starter/covers.json`) and Home's hand-framed art and card motions (`Starter/home-art.json`, CardFX), all keyed by page address. A new essay works without them: its Home card shows the index's card picture with no hand framing and no motion, and its reader cover uses the card picture. A renamed page loses its framing the same way. A new folder on the site needs one line in `.well-known/apple-app-site-association` (contract section 7) for links to it to open the app; that file is on the site, so no app update is needed for it.
