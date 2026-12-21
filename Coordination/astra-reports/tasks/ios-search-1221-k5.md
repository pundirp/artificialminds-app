# ios-search-1221-k5

QA-040. Astra / search reconciliation K5. Independent review pending.

Branch `astra/ios-search-1221-k5` at 7bebc2d06dee16b2d5e540696812e034598134ed from C4 c69f55c3f10ae8204c9874e1aa9a0757769bf46e. C4 is 93 ahead of main dd24f6544f494edad6345dde3408429b5d9b3de5 and zero behind. Candidate bdb15728f0f79e53319a3b30de562e049625ff79 unchanged. Verified R5 and K4 ancestors, identical files and explicit transfers before claiming.

## Cause and impact

The lead reproduced this on SE. Version B of Testing/follow-site/make-sites.py removes essay 4 and adds 11 to app.json. Its search file copies A and appends only a new sentence to essay 10. It leaves the removed essay's title and text intact. In the shipped app, catalog and search responses arrive independently. A failed, delayed or stale search file or the bundled fallback can therefore expose results even after Home stops showing the essay. LinkRouter routes missing and held essays outside. AppModel calls UIApplication.shared.open on that path and Search dismisses itself. This can leave the reader without a page or hand the URL to another app.

## Change

AppModel uses the same router for bundled, cached and newly downloaded search pages. Exclude inaccessible destinations and keep live aliases and moved pages. Compare source URLs against the active catalog when it changes, before awaiting a new search response. Ignore a response if the catalog changed during the fetch. SearchView refreshes an open query on engine replacement while keeping Return's exact match behavior. FollowTheSiteUITests checks the title group is present for A and missing for B with a surviving matching group. The intentionally stale fixture and all on-disk search formats are unchanged.

## Evidence

Isolated Swift replay used the bundled search index, site fixture sentence change, matching catalog removals and additions, SearchEngine, LinkRouter and changed filtering code.

- A Likely Story returned 63 including the removed article before. Afterward 48 surviving results remain across six groups. The removed page was absent before the network response, after stale B data, on reloading B and with A search data under B.
- Follow Site Test Essay formerly returned four search excerpts, all from the removed essay. Afterward 31 partial results came from two remaining pages. The native title map is separate. B's search file has no new essay text, so the app cannot supply excerpts for it.
- Zephyrquill still returns one. A's groups were identical across 14 control queries. All three search passes excluded the removed group under B. Held and withdrawn pieces disappeared and restoring a live, moved or aliased page retained it.
- Swift parsing and isolated SDK type-check for the changed model and sheet logic with stubs and the full updated test file passed. No runner, simulator, network fixture server, site or release actions.

## Independent retest

Use the isolated loopback fixture only. On A, search for a likely story and confirm its group. Switch to B. Try returning to Search during the update and after relaunch. Confirm no removed title or Editing history 3.1 result under that title. Try Follow Site Test Essay, Zephyrquill, available essay passages, About, Privacy and images. Test a failed search fetch, stale cache and a return to A. Include both typing and Return. Check responsiveness during the extra engine rebuild when availability changes.

Filtering concerns whole page destinations. It cannot establish the freshness of every sentence on a live page. A missing search response can still delay newly indexed words until a later successful fetch. No extra network requests were introduced.
