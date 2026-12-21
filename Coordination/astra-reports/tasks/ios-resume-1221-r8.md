# QA-045 Continue Reading chapter selection

Astra / resume-r8. Branch astra/ios-resume-1221-r8 at b5799c8075d1492a5148b7d8c56fab7b5c0f7d77. C6 217491805848d49985c7ee95b86d460be9b12683 includes both prior reader changes and is 103 commits ahead of main, none behind. I1 released ReaderView, R6 and R7 transferred other reader paths. No conflicting source changes.

## Observation and cause

The lead twice confirmed this on bdb1572, iPad Pro portrait. Open Can Artificial Minds Feel?, chapter IV. Scroll to Can suffering exist without anyone to suffer? and check IV in Contents. Back, Continue Reading. The page returns to IV while the sidebar and accessibility tree select I until a small scroll. Also seen at Can they suffer? after the fifth experiment and two Back taps.

Automatic restoration moved the document and captured its block internally but deliberately did not post a place. The view only changed selectedChapter and progress when a place arrived. Its default was the first chapter.

## Repair and limits

Contract/reader.js reports restoredPosition for successful saved-place jumps. App/Reader/SiteWebView.swift identifies these jumps and forwards their resolved heading and progress. Its delayed retries respect subsequent input. App/Reader/ReaderView.swift updates its visible indicators without saving a new place or timestamp. Contract/bridge-v1.md records the optional fields and message. Explicit Contents, fragment and search routes remain separate.

## Checks

- Local JavaScriptCore, identical tools/test-reader-place.js on both revisions. C6 107 passes and 11 failures. R8 118 passes, no failures or skips. Includes both reported subheadings s4-5 and s4-6 under ch4, path, key, quote, heading and top fallback, delayed retries, manual scroll, a newer Contents jump, no synthetic place writes. Layout and event timing are simulated.
- Both changed Swift files passed frontend parse. An isolated Swift replay of the extracted native bridge and view cases showed IV, first chapter fallback and IV with progress 0.745. A non-finite update was ignored.
- No full app build, screenshots, simulator or runner by this writer. Lead to coordinate independent iPad replay including both routes before touch, pane expansion, phone Contents and manual scrolling during restoration.
