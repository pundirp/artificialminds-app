# Artificial Minds — live website exploratory QA, 27 December 2026

Task `site-ux-1227-a7` · Astra / Lead QA / website a7 · Public website only · [Evidence index](https://github.com/pundirp/artificialminds-app/blob/88ecd56fbe94b92c874acdfe52c1431dac67627b/site-ux-1227-a7/index.md)

**Scope:** Pundir explicitly redirected UX testing to https://artificial-minds.org/index.html. I clicked the actual public website in the internal browser, 1363 × 936 CSS pixels, desktop viewport. No personal browser, Mac runner, native simulator, source editing, email submission, external sharing or publishing. Site repository main was observed at `04587669bd89511e40bc0e09ca0170aff4ec9c34` and at report time `04587669bd89511e40bc0e09ca0170aff4ec9c34`; deployment SHA could not be independently established. App main at report time `892a6d7675d6b65ea78d4da41c1913d310b5f1b8`, not tested in this session. Website coverage does not close any native iOS issue.

## Findings register — new desktop web observations

These are separate from the native QA numbers in ios-lead-1221. Website maintainer (Fable) is the suggested owner of web fixes, not an asserted assignment. No fix commit; no independent agent retest. Repeat reproduction by this tester is distinguished from independent retest.

### WQA-001 — Search field jumps down when a result arrives (Medium, reproduced three visits)
- Device/orientation: internal desktop browser, 1363 × 936, landscape. URL: https://artificial-minds.org/site-map/site-map.html#search.
- Steps: Open home; click top search icon (field appears focused under toolbar at top of viewport); enter `thermostat`; let the single result settle. On a separate run enter `thermostt` after the exact query.
- Expected: The search box stays in a stable position while editing; results appear under the box without bringing the large hero back into the viewport.
- Actual: Empty input top was 57 CSS px, scrollY 531. After first query, transitional top 136, then settled input top 474, scrollY 114. A **417 CSS px downward jump** without a deliberate user scroll. Typo correction and result were otherwise right. Reproduced exact query alone as well as exact→typo.
- Evidence: [before](https://github.com/pundirp/artificialminds-app/blob/88ecd56fbe94b92c874acdfe52c1431dac67627b/site-ux-1227-a7/AM-QA-search-before.jpg) · [after](https://github.com/pundirp/artificialminds-app/blob/88ecd56fbe94b92c874acdfe52c1431dac67627b/site-ux-1227-a7/AM-QA-search-after.jpg). Both were visually inspected; measured from live DOM after user actions.
- Proposed repair: Preserve focus and pin the search area to a stable top offset while filtering (or minimize header in search mode). Separately check one/no/many results, clear, close, Back and narrow viewport.
- Assigned agent: unassigned; suggest Fable/site search owner. Fix commit: none. Independent retest: pending.

### WQA-002 — Correct quiz answers have no explicit per-card success indicator (Low, accessibility/polish)
- Device/orientation: internal desktop browser, landscape. https://artificial-minds.org/can-artificial-minds-feel/c03-two-reports.html.
- Steps: Choose Human on card 1, Machine on card 2, then Reveal anyway. Both are correct. Observe the cards, not merely overall score.
- Expected: Direct non-color indication of each correct answer, just as unanswered cards explicitly say that no choice was made; assistive readers can distinguish individual feedback without relying on color or mentally comparing.
- Actual: Score 2 of 2; two green outlines, original attribution and author/source, but no explicit correct or selected-answer text on the correct cards. Wrong answers had “You said …” in an earlier partial-answer run. Accessible markup preserves disabled pressed buttons, so a user can infer correctness, but no direct success label. This does not establish a WCAG compliance failure.
- Evidence: [two correct answers and eight skipped cards](https://github.com/pundirp/artificialminds-app/blob/88ecd56fbe94b92c874acdfe52c1431dac67627b/site-ux-1227-a7/AM-QA-quiz-correct.jpg).
- Suggested improvement: a short visible checkmark coupled with accessible success label, keeping the site's restrained aesthetic. Reader-visible words require Pundir approval.
- Assigned agent: unassigned; suggest Fable/site experiment owner. Fix commit: none. Independent retest: pending.

### WQA-003 — Selected answer cannot be cleared before reveal (Low, owner decision; reproduced)
- Device/orientation: internal desktop browser, landscape. Same quiz.
- Steps: On a fresh visit select Human on first card; select Human again; observe footer count. Select Machine instead; observe count. Reveal partial answers.
- Expected (proposed): If “Reveal anyway” intentionally lets readers abstain, allow reverting an individual choice to unchosen without reloading. 
- Actual: Selecting Human twice left it pressed and 1 of 10 chosen; changing to Machine replaces choice but does not clear. Partial reveal works and correctly counts only chosen answers. Radio-like behavior may be intentional; this is a UX proposal, not a proven broken requirement.
- Evidence: [quiz correct/unchosen comparison](https://github.com/pundirp/artificialminds-app/blob/88ecd56fbe94b92c874acdfe52c1431dac67627b/site-ux-1227-a7/AM-QA-quiz-correct.jpg); live DOM recorded 1 of 10 chosen after repeat click. No screenshot of repeat-click state captured.
- Assigned agent: pending Pundir's design decision; Fable/site experiment owner suggested. Fix commit: none. Independent retest: pending.

### WQA-004 — Contact form opts readers into anonymous publication by default (Medium privacy UX recommendation; not a legal finding)
- Device/orientation: internal desktop browser, landscape. https://artificial-minds.org/about/about.html.
- Steps: From home, click About. Inspect checkbox under message before entering anything. Toggle off, then re-enter About from menu.
- Expected (proposed): Publication is a deliberate affirmative opt-in; default unchecked unless Pundir deliberately chooses otherwise.
- Actual: “My message may be published anonymously” is checked by default on both fresh visits. Can uncheck, country code changes, message entry and keyboard traversal worked. Temporary QA text cleared; **nothing submitted**.
- Evidence: [fresh untouched form](https://github.com/pundirp/artificialminds-app/blob/88ecd56fbe94b92c874acdfe52c1431dac67627b/site-ux-1227-a7/AM-QA-contact-default.jpg).
- Assigned agent: owner decision first, then Fable if approved. Fix commit: none. Independent retest: pending.

## Actual interactive coverage (not exhaustive, not automated)

| Project / journey | Action and observed outcome |
|---|---|
| Home, menu, sitemap | Opened cards 2 and 3, keyboard Tab expansion, menu Load more exposed 12, Tab reached last article and closed overlay, clicked different routes, home return. |
| Search | Opened from global icon, exact result, typo autocorrection, no result, clear/close, highlighted thermostat text fragment. WQA-001. |
| Still Point Gallery | Story artist disclosure, collection, first artwork, wrap 1→99, picture metadata, zoom, slider Home/End/ArrowLeft to 98, Escape closed and focused last-viewed artwork at its collection position. All 99 artworks not inspected individually. |
| Can Artificial Minds Feel? | All five experiment routes used. Returned from experiment to section, four initial cards + fifth later (intentional split), Sources expanded and collapsed. |
| 1 Mirror Search | Begin, early Advance, Continue, Skip remaining, keep report to myself, unsure, got result for nothing written plus second report and tailored follow-up. Other input/relaunch scenarios pending. |
| 2 Human or Machine? | Changed answers, repeated selected answer, partial reveal, 1/2 and 2/2 results, explanation. WQA-002/003. Full 10 selections and touch pending. |
| 3 Grammar Trap | Lifted all four subjects, viewed completed animation, Put them back returned original sentences and focus. |
| 4 Stitched Movie | Started, paused, resumed flicker, removed blank, saw bookshelf answer, restored blank, paused, closed time gaps, checked settled images, restored clock. Wrong-hit hotspot and background timing pending. |
| 5 Where the Light Begins | Dragged red threshold 6→3 and marker 0→5, observed responsive result, keyboard marker down to 4. Other values/touch pending. |
| Artificial Minds and the Law | Different categories New York and Idaho: selected state facts and toast updated, clicked toast to visible facts, visual map inspected. All 50 states not exercised. |
| Toddler or Chatbot | Both training word figures expanded to full digits (45,000,000 and 11,700,000,000,000) and visually fit desktop. |
| A Likely Story | Wrong+B/unsure and correct+A/sure, recorded Pangram A/B dials, zero-choice Twain reveal, mixed paragraph Pangram, both humanizer rewrites and dials, timeline next/all, replay, Sources, menu Contents→Watermarks. Tested demos only, not external services. |
| A Talking Machine of Your Own | Sampled hero and glossary open/close, visual reading. Three suggested external experiments not run on third-party models. |
| Who Killed Aldous Finch? | Hero loaded and inspected; followed companion from Continue reading. Full story illustration walk pending. |
| How Attention Works in a Transformer | Hero, glossary and Sources accordions, selecting one collapsed the former. Screens visually checked; deep visual diagrams pending. |
| The AI-Future Canon | Next 50, Fiction (4 titles), Galatea 2.2 modal, Escape restored focus and filtered list, Nonfiction filter, Full table visible. All 70 titles not inspected. |
| Your Order Is on the Truck | Gemma and DeepSeek model switches, chart value and text changed, Show/hide white text demo, RAG methods appendix opened and rendered. |
| Folding a Protein, Folding a Shirt | Contents→AlphaFold #8 and #11 shirt, both landed at correct headings and visually complete info cards. Remaining ten networks pending. |
| Same Camera, New Lens | Hero and Contents→five words/adapter comparison table; visual layout inspected. Other chapters and appendix pending. |
| Share | Opened homepage share popover, copy link gave “Link copied”, closed. No social or email action. |
| About / Privacy | Changed country +1→+91, toggled publication permission, typed temporary message and tabbed to consent, cleared, followed Privacy footer. No submission. |

## Blockers and next action

- Not a native iPhone/iPad walkthrough. Previous native task [ios-native-1227-a6](https://github.com/pundirp/artificialminds-app/blob/astra/reports/Coordination/astra-reports/tasks/ios-native-1227-a6.md) tested d7e202b, not current app main. No new native coverage, fixes or independent native retests from this session.
- Need narrow mobile viewport and physical touch, browser rotation/resizing and real keyboard, offline behavior, Back/relaunch interruptions, all chapters/illustrations and gallery/Canon boundaries, and a second blind exploratory round. No automated jobs invoked.
- Needs Fable triage of the confirmed search jump and the three design/accessibility observations. Test any fix independently on live staging/deployed revision and check bundled app separately. No product branch modified and no runner accessed. QA campaign is not done; no release, merge or submission authorized.
