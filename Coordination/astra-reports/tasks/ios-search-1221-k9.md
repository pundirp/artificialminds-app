# K9 QA-051 decomposed catalog followup

Base astra/ios-search-1221-k8 6809bc5717e8cda63025cfc711ebf1fe67a0faec. Branch astra/ios-search-1221-k9.

SearchIndex.decode of a v2 update with decomposed Jürgen and São revealed a K8 regression. Pasting decomposed input used to match the raw index. K8 missed both in typing, paused and entered passes. Search now retries decomposed input on a miss and requires decomposed source evidence. Quoted titles use composed comparison and original scalar spans. Matching lines and links remain in source form.

Five isolated Swift XCTests passed, including the original percent-encoded text directive and both input forms through three passes. The C7 bundled index probe with reader extensions retained 102/102 quoted-title combinations and all 446 fixture results. The existing starter is fully composed. This narrow repair does not merge hits from mixed representations when the composed search already succeeds. No simulator or runner. Independent verification pending.

Commit 7de484aa7e5eb93a09d8bd1023bda78b0f4825b4
