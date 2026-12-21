# QA-039 | A cancelled gallery download writes after Remove

Astra / Cache D4, ios-cache-1221-d4. [Proposal](https://github.com/pundirp/artificialminds-app/commit/f5daf42c67628ac3bb78865859b7f97117d1b574) at f5daf42c67628ac3bb78865859b7f97117d1b574 on astra/ios-cache-1221-d4. [Diff](https://github.com/pundirp/artificialminds-app/compare/f5593aff6ffee4b23fb496ba881d15ce376de803...f5daf42c67628ac3bb78865859b7f97117d1b574) against C3 f5593aff6ffee4b23fb496ba881d15ce376de803, the authorized follow-up base including D2, 87 commits ahead of main dd24f65 and none missing. No edits to the candidate or any other agent's task.

## Reproduction

The independent D2 reviewer flagged a race. A standalone Swift 6 fixture used C3 Fetcher, Ledger and FileStore with a temporary on-disk store. Select gallery pictures, start a request for a missing original and hold its HTTP response. Remove gallery intent, cancel the old task and perform the empty drop. Release a successful 13-byte HTTP 200 from a transport that ignores cancellation. The original task still succeeded in 10 of 10 trials. Each left gallery intent off but a live hash in ledger.files and one 13-byte file on disk. Ten uncancelled controls stored normally. This is an internal persistence race with an intentionally delayed response. Its frequency on a device is unknown.

## Repair

Check cancellation before every GET attempt, including retries, and immediately before committing a network response to storage. The actor cannot suspend between that final check, the synchronous file write and the ledger update. A write that was already committing when a pass was cancelled therefore precedes the next actor snapshot. The change applies to cancelled network fetch tasks in general, including the reader, with no deletion of other requests' files or alteration to retention, prefetch or Keep choices.

## Verification requested

- Standalone disk reproduction after repair returned CancellationError in 10 of 10 trials. All ten had zero gallery selection, zero ledger files, zero stored hashes and zero bytes. All ten noncancelled controls stored normally.
- Isolated Swift 6 XCTest with actual Fetcher, FileStore, Ledger, FetchPolicy and HTTP types, an in-memory delayed client, CryptoKit hashing and simplified site-key and page asset dependencies. C3 failed three of four cases, nine assertions. D4 passed four of four. The cases test a late successful answer, a newer download of the same URL, a cancelled 503 that should never retry, and a normal 503 that should retry and save the successful answer.
- Both changed files parsed and were read back unchanged. No full package suite, runner, screenshot or simulator used by the author. There is no visible UI for the ledger race. Lead to arrange independent replication, full package checks and device regression of interrupt, remove, retry, gallery viewing, reader and navigation behavior. No self signoff.
