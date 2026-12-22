MERGE: GO after dropping .github/workflows/b9-mac.yml and .github/b9/run.txt

Known cost: three AMCore search tests fail on this commit, so ci.yml will be red on `main` until they are settled (section 6). It is not a reader-facing blocker. This was a safety check, not a review.

Task ios-merge-check-1221-f4, family Fable, 21 December 2026. Checked commit f10a1e8f48c19f566bb067b884047ea5ce4392bb against main dd24f6544f494edad6345dde3408429b5d9b3de5.

## 1. Identity: clean
`astra/release` is f10a1e8f48c19f566bb067b884047ea5ce4392bb. It contains main: 0 commits behind, 184 ahead. 157 files changed, 11929 lines added, 941 removed. A trial merge fast-forwards to the identical tree. A trial `--no-ff --no-commit` merge with the two files removed has no conflict: 155 files, and `.github` equal to main's.

## 2. What is not product
No Coordination folder, screenshots, report folders or patch folders. No AGENTS.md or CLAUDE.md anywhere in the tree.
Outside the product folders: `.github/b9/run.txt`, `.github/workflows/b9-mac.yml`, NOTES.md (changed), `Testing/follow-site/` (2 files, the local server for the follow-the-site UI tests) and `Testing/isolated/` (5 files, her isolated test configuration). Both Testing folders are inert: project.yml does not name them. Keep them.
The tree grows by 1,358,394 bytes (52,295,765 to 53,654,159). No added or changed file is over 1 MB. The largest new one is Pages/bffb275fd31a879d5d50.webp, 356,480 bytes. Files over 1 MB in the tree were already on main.

## 3. Workflows: drop one, with its trigger file
ci.yml, testflight-api.yml, testflight.yml and asc-status.yml are unchanged.
One workflow is added: b9-mac.yml. Triggers: push to `fix/build9-first-four` when .github/b9/run.txt changes, and workflow_dispatch. Runners: ubuntu-24.04 for the plan, [self-hosted, pundir-mac] for the tests. No secret, no schedule, no pull_request, no push to main. It breaks none of the owner's three rules as written, but on main it would give anyone with write access a button that starts jobs on the owner's Mac. Its own header says it is removed before merge. It is Claude's leftover (commits 619d4e1f and 28d2abfa), not Astra's.

## 4. Privacy and store: clean
- check-privacy.py and sync-index-words.py --check-bundle both pass (198 words). The second says it does not cover stillpoint/data.js.
- countVisitsOnDevices is false. BuildFlagsTests still ties it to the collected data types in PrivacyInfo.xcprivacy.
- No change to project.yml, any PrivacyInfo, entitlements or Info.plist, so bundle id, team, version and build settings are main's.
- No new required-reason API category.
- New host names in the app: wa.me, www.linkedin.com, twitter.com, bsky.app, and mailto. They open outside the app only when a reader picks a share choice at the end of an article (SiteWebView.shareArticle). The other new literals are artificial-minds.org.
- Release is clean of the test harness. LocalSiteClient.swift is wholly inside #if DEBUG. The AM_ISOLATED_REGRESSION code compiles only with a flag that lives in Testing/isolated/*.xcconfig, which project.yml does not use, and it is a compile error outside a Debug simulator build. The "19 isolation exclusions" are 19 UI tests that skip themselves under that flag. They do not touch the product.
- In the built Release binary, these strings occur 0 times: -uiTesting, AM_SITE_TEST_ID, 127.0.0.1, LocalSiteClient, site-test-.
- One loose end: GalleryView.swift:354 names "-uiTestingGalleryDecode" outside #if DEBUG. The optimizer removes it today. It belongs in TestSwitch. Low severity, high confidence.

## 5. Hygiene: clean
In the added lines: no em-dash, email address, token or key by pattern search. The one home-path match is the site folder img/home in Contract/SITE-SIDE.md, a false alarm. Commit messages have no em-dash and no address except Claude's noreply line. Commit authors use noreply addresses.

## 6. Builds pass, three core tests fail
Run 50940570776, branch fable/ios-merge-check-1221-f4 (4a8cb0be: f10a1e8 plus one workflow file), GitHub-hosted runners, first attempt, not rerun.
- macOS, Xcode 27.2: unsigned Release device build succeeded. Debug build for testing (generic iPhone simulator) succeeded.
- Linux: both Python checks pass. AMCore: 495 tests started, 492 not reported as failed, 3 failed. The parallel log does not list skips, so a skip count is not available.
  - DeepSearchParityTests.testAccentsDiacriticsAndLookAlikeLetters (486 of 3075 answers differ from the website's)
  - DeepSearchPropertyTests.testWhatEachPassMaySay
  - SearchFuzzParityTests.testHostileAndRandomQueriesAnswerAsTheWebsiteDoes (2 queries differ)
Cause: f17d324d (QA-051) makes the app compose accents before it searches. "cafe" typed with a separate accent mark now finds two pages in the app and none on the website. The failures printed in the log are all of this form; the log prints only a sample of the 486. The change looks deliberate and better for readers. These tests hold the app to the website's exact answers and were not updated. Decide after the merge: update the tests, or change the website's search too.

Astra's own build run 50922548521 succeeded on the owner's Mac.

## 7. Quick read of the reader and the model
Read: the diffs of ReaderView.swift, AppModel.swift, RootView.swift, and most of SiteWebView.swift. No crash at launch, dead screen or removed safeguard found by reading. Nothing was run on a device or simulator.
- Still there: spare web views parked in the window, the cover waiting for the drawn page, the load-start watch with its second web view, and the outside address winning over the kept screen (now checked again just before reopening).
- New force unwraps are on constant addresses or a constant response, so they are safe.
- One narrow risk: ReaderView.back() returns early while a Canon book is marked open, and waits for the page to say it closed. retry() does not reset bookOpen. If the page process dies with a book open and the page does not come back, Back does nothing. Medium severity, low likelihood. Fix: set bookOpen = false in retry(). Not tested.
- Expected visible changes: the navigation bars are replaced by one persistent bar (ReadingBar), and the text size limit falls from 2.0 to 1.35.

## 8. Companions today
1. Data: app.json has no companion number field. Pieces have ids 2a, 2b, 6a, 6b and a shared `project` ("2", "6"); 2b and 6b also carry `partOf`. The five experiments point at `partOf` "2a". The Swift type `Piece.companion` is something else: the gallery's collection page.
2. Screens: HomeList.cards makes one card per project and hangs the second piece in `also`; HomeView draws it under "Companion article" (Words.alsoInProject). Search shows the site map's number (2a, 6b) from search-index.json.
3. The change touches: Starter/app.json, search-index.json, home-art.json (one entry per Home card, see its cards list), HomeList and its tests, the companion line that reader.js moves in the page, the "Companion article" UI test, and many AMCore tests that use these ids. Contract/SITE-SIDE.md says never to reuse an old id, and saved screens are kept by piece id, so keep the ids and change only the numbers shown. SiteWebView.installEnding has a fixed table of what to read next for 11 articles, keyed by address; a twelfth gets no suggestions until it is added.

## Paths to exclude from the merge commit
- .github/workflows/b9-mac.yml
- .github/b9/run.txt

Commands: `git merge --no-ff --no-commit origin/astra/release`, `git rm -f .github/workflows/b9-mac.yml .github/b9/run.txt`, commit. Check first that astra/release is still f10a1e8.
