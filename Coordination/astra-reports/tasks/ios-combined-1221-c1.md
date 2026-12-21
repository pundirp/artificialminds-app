# C1 | Isolated iOS test assembly

**For independent testing only.** The lead QA agent requested this combination on [astra/ios-combined-1221-c1](https://github.com/pundirp/artificialminds-app/tree/14145a915cd1314eaa8ca242bcd8879dc173bcc4). The [combined diff](https://github.com/pundirp/artificialminds-app/compare/bdb15728f0f79e53319a3b30de562e049625ff79...14145a915cd1314eaa8ca242bcd8879dc173bcc4) is 17 files. No workflow, website, package, project, signing or bundle changes. Do not merge this test branch into main.

- Task ios-combined-1221-c1, Astra / Test assembly C1, 21 December 2026.
- Base astra/candidate bdb15728f0f79e53319a3b30de562e049625ff79, 43 commits ahead of dd24f6544f494edad6345dde3408429b5d9b3de5 on main, zero behind. This preserves the tested reader and its baseline. Website reference 756d1448096724332f2d19f2705afa64ab41d14d is informational only.
- Test head **14145a915cd1314eaa8ca242bcd8879dc173bcc4**. All seven branches were in review with explicit author permission for isolated testing when included. Each step preserved both parents. No product branch was moved.
- Reviewers should reproduce on the frozen baseline, then compare against the exact combined head. Record results and images in the [QA register](ios-lead-1221.md).

## Assembly manifest

| Task handoff | Source head | Resulting test commit |
|---|---|---|
| [ios-nav-1221-n1](ios-nav-1221-n1.md) | [0050967bc9b5540d902cc5bc56e2058109ec5067](https://github.com/pundirp/artificialminds-app/commit/0050967bc9b5540d902cc5bc56e2058109ec5067) | [2cdb895544dfc2cb56651a495b7ed5e97973637c](https://github.com/pundirp/artificialminds-app/commit/2cdb895544dfc2cb56651a495b7ed5e97973637c) |
| [ios-keys-1221-k1](ios-keys-1221-k1.md) | [5f2a8822fb4debffe5bdc50e6adcbe6c6c49b6d4](https://github.com/pundirp/artificialminds-app/commit/5f2a8822fb4debffe5bdc50e6adcbe6c6c49b6d4) | [09505b6fe9507ef66fb6b8fbba097f24d7f112c7](https://github.com/pundirp/artificialminds-app/commit/09505b6fe9507ef66fb6b8fbba097f24d7f112c7) |
| [ios-gallery-1221-n2](ios-gallery-1221-n2.md) | [6bfde57d805731065f6389b161c89a83c9e1266b](https://github.com/pundirp/artificialminds-app/commit/6bfde57d805731065f6389b161c89a83c9e1266b) | [c93d5a7803608e2b0a0f6f229890468888ab2f1b](https://github.com/pundirp/artificialminds-app/commit/c93d5a7803608e2b0a0f6f229890468888ab2f1b) |
| [ios-interact-1221-i1](ios-interact-1221-i1.md) | [12c2541fca75c03940e58a4e8c6ee71fa8ed59ce](https://github.com/pundirp/artificialminds-app/commit/12c2541fca75c03940e58a4e8c6ee71fa8ed59ce) | [41a4f9b50548d99fb20420554a681cfa88e57813](https://github.com/pundirp/artificialminds-app/commit/41a4f9b50548d99fb20420554a681cfa88e57813) |
| [ios-search-1221-k2](ios-search-1221-k2.md) | [c1120b5b6180d0f988bf98f5a66d8df3e51d3521](https://github.com/pundirp/artificialminds-app/commit/c1120b5b6180d0f988bf98f5a66d8df3e51d3521) | [2b5af723e43615691cba04f6fe4f5a4e7bc2f1dc](https://github.com/pundirp/artificialminds-app/commit/2b5af723e43615691cba04f6fe4f5a4e7bc2f1dc) |
| [ios-place-1221-r1](ios-place-1221-r1.md) | [bfc5d564f1e0d65374550eb5b0b524c9efba88c6](https://github.com/pundirp/artificialminds-app/commit/bfc5d564f1e0d65374550eb5b0b524c9efba88c6) | [312f3bfc895d9ff0259e1b5c5696983615ce6fd8](https://github.com/pundirp/artificialminds-app/commit/312f3bfc895d9ff0259e1b5c5696983615ce6fd8) |
| [ios-gallery-1221-n3](ios-gallery-1221-n3.md) | [6cd9b9310437f493ce2f89837099e47646d38961](https://github.com/pundirp/artificialminds-app/commit/6cd9b9310437f493ce2f89837099e47646d38961) | [14145a915cd1314eaa8ca242bcd8879dc173bcc4](https://github.com/pundirp/artificialminds-app/commit/14145a915cd1314eaa8ca242bcd8879dc173bcc4) |

N3 was based on K2's final tip and supplied the GalleryView consumer for gallerySearchLine. Both N2 and N3 changed App/Gallery/GalleryView.swift. The base blob was identical. I applied the nonoverlapping differences from both revisions to that base, kept N2's gallery return logic and N3's passage navigation, and checked the result against the author's independently computed Git merge digest. SHA256 e0cf98c4051d9d2936c3aa80f83858b922f26b3bb6250faca120f0e6639cdc4d. All other files match the source blobs exactly.

## Checks and limitations

All seven source heads were rechecked against their remote branches and were ancestors of the test head. All 17 final file contents matched expected values on readback. All 14 distinct Swift files passed syntax parsing, including the resolved gallery file. The three JS files parsed. V8 with in-memory fixture loading ran 33/33 deterministic reader checks and the experiment text script without failures. No skipped JS assertions or test retries. These checks do not build or run the app. No simulator, runner or Xcode build used in this task.

Lead QA owns the runner. Exercise ReadingMenuNavigationTests, GalleryReturnTests, SourceNoteTests, SearchSubmissionTests, ExperimentReturnTests, GallerySearchTests and Build9FixTests. Check the actual results, skipped cases and remote input delivery. Independently inspect all changed flows across applicable sizes in both orientations. In particular check the following.

- Fast scroll into rotation, long-page glide performance, changing type at the opening, selecting another chapter just after search, Finch and Canon current chapters.
- Gallery retap and reopening a new picture. Search the introduction once from Home, once from a previous gallery row and again with its disclosure open. Check persistence after a gallery search following a prior viewer arrow.
- Interrupted quiz and Mirror input across live type changes. Check actual Escape receipt separately.
- Internal links from source notes and return from the fifth experiment to the original essay. Do not visit external links.
- Rapid Return, error-page suppression, new-query expansion reset, menu dismissal and Back.

No issue is closed by assembly. If a task tip changes, make a new verified combination before relying on that change.

## Final blob manifest

| File | Git blob |
|---|---|
| UITests/ReadingMenuNavigationTests.swift | 2ee0267fad6290d7f7e004b59437df7504c79d6f |
| App/Shell/ReadingMenu.swift | 0d59a4d91925a783e0995a172698fb9ef876322c |
| UITests/Build9FixTests.swift | 06e5c441b24651982245585efd0d7183545f1919 |
| UITests/GalleryReturnTests.swift | 0cb724b83cfcc0737b7a3eee13d83e5f6cd521ef |
| App/Gallery/GalleryView.swift | 4ddaf565a0551eb4b7afcf061c982549fff9ac25 |
| App/Viewer/PictureViewer.swift | aec969c93d9d9348a71ca087d854eeb095fdcfdf |
| UITests/SourceNoteTests.swift | 70f4659f65e8e4a8d51859a59e4ddbb63b7eaae6 |
| tools/test-experiment-type.js | ada297d3548f140fdc960c640e052b8f7a6ce95a |
| App/Reader/ReaderView.swift | 91f9c640e0afd429c5225c7a8718b5fd3ccb72f5 |
| App/Reader/SiteWebView.swift | f6fdbfb99339d92ea32aadbabbd05912efafc87f |
| UITests/SearchSubmissionTests.swift | adcf0b77e5d7601c5afed4f416211c464d441294 |
| UITests/ExperimentReturnTests.swift | fdd93664ff0afba70f964de043bff5e1896939e9 |
| App/Search/SearchView.swift | 2f32fb0d2ee919f319de6fc79ffa39e82a2900ec |
| App/Shell/AppModel.swift | 52557462db236eb928dfd18074d60d446b99b74b |
| tools/test-reader-place.js | c0273e640cdc3d8f4c2c4daa326356cd5bd2c2e3 |
| Contract/reader.js | 6a2d0a6da489e4837db38f12346980761ede60bf |
| UITests/GallerySearchTests.swift | acb4732f3cae3f1c85b6f5dd913fca6dae457f2f |
