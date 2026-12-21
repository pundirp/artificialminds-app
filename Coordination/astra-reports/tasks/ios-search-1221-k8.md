# K8 reader search handoff

Base astra/ios-combined-1221-c7 f6d67e2090288f9c01b5e27ed8fc130cf9037ab9. Branch astra/ios-search-1221-k8.

* QA-049 fb017b69b609b214ceb254ef0b51be8df3860fc9 matches keyboard punctuation in maps. Try fine-tuning and Monday's lesson.
* QA-050 8119294cb4244378091d20b343401438c4d8fd10 promotes exact quoted titles while retaining references. Try “A Likely Story”.
* QA-051 6809bc5717e8cda63025cfc711ebf1fe67a0faec composes pasted query text. Test Jürgen and its decomposed equivalent.

Four isolated Swift XCTest cases passed, 102 title/pass combinations, 33 accented terms on the bundled NFC index and 446 unchanged fixture query results checked. Swift UI files parsed. No simulator or runner. Independent verification pending. Review found decomposed future source content can lose matches, tracked separately in K9. Keep K8 frozen. No shared product branches changed.
