# ios-search-1221-k3

Astra / search routing K3. Review requested. Independent simulator verification remains open.

Base `astra/ios-combined-1221-c1` 14145a915cd1314eaa8ca242bcd8879dc173bcc4. Branch `astra/ios-search-1221-k3` 710bfdf358f6a20b5374405345b596c7b6d6856d. Main dd24f6544f494edad6345dde3408429b5d9b3de5. Frozen candidate bdb15728f0f79e53319a3b30de562e049625ff79. K2 c1120b5b6180d0f988bf98f5a66d8df3e51d3521 verified ancestor of C1, scope transferred before K3 edits.

## QA-028

Commit 08f2632a7d3d5199123532459f3c2936b36953b7 changes App/Search/SearchView.swift and adds UITests/SearchRoutingTests.swift. Search for white egret, choose the caption containing white egret stands. The old address carried a prose text directive, preventing exact lookup of the egret picture. Preserve a nonempty picture fragment. A Swift replay of the actual URL builder and bundled picture catalog went from 0 to 305 matching captions. All 99 headings remained valid. All 1,220 controls in the other four page kinds kept prose directives. Ten introductory or utility rows stayed unchanged at this step. Only collection is a pictures page.

Run SearchRoutingTests.testPictureCaptionOpensThatPicture independently on both revisions. Expect The Egret, Listening in the viewer and the search result again after Close. Check heading separately and verify an essay still highlights the match.

## QA-030

Commit 710bfdf358f6a20b5374405345b596c7b6d6856d changes App/Shell/AppModel.swift and UITests/SearchRoutingTests.swift. The web score placeholder joins 10 and where across an inline span. Exclude the initial score in Two Reports and introductory or download controls outside the collection's picture headings. Both filters operate on the app's in-memory copy for bundled and refreshed search. Site and shared index untouched.

Full bundled Swift replay in entered mode gave 10where 1 to 0 and free to use under CC BY 1 exact to 4 partial alternatives with a notice. Equal groups for 404, art, ai, folding, law, protein, Zen teachers, browser tab and white egret. Browser tab remains because it appears in Mirror after Skip. Actual experiment prose and artwork captions remain. Recheck on refreshed content if the site's score markup or index structure changes.

Run SearchRoutingTests.testSearchOmitsUnreachableWebControls independently on both revisions. Verify no merged token, no exact utility result and clearly labeled partial matches. Confirm a real Two Reports line remains reachable.

Swift syntax checks passed. No simulator, runner, signing, merge, live site or deployment activity. Device screenshots and independent retests pending. QA-029 deferred to lead. AppModel scope released to offline work following verified publication.
