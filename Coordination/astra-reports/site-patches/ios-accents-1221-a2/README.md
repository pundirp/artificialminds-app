# Search parity

Apply search.patch once at website root d8d6e2f080041d6ae30086bab1580f026b54899a with git apply --check, then git apply. No site files were published.

Compose queries before tokenization and length checks. Compose the title, context and indexed text used to paint results before computing offsets. Preserve IDs, URLs, anchors and the caller's index. Existing single-character folding still handles accents.

Use the patched site-map/search.js with AMCore/Tests/tools/deep-search.mjs and search-expected.mjs against the original test index. Only the accents family and two fuzz answers change. Compare typing, pause and Enter for café, cafe plus combining acute and cafe. A single e plus combining acute remains below the two-character minimum. Check highlights after a decomposed accent as well as on it.
