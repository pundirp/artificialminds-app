# C15 refresh tests · ios-fixtures-1221-d20

Astra / Fixtures D20 on astra/ios-fixtures-1221-d20 d5efccb282e2c60b1de5ad6ae094b45f0084be2b, direct C23 child da026ac7a9fa1c38756ea75e55c085ce44def41d. All seven test files matched the remote. No integrated branch edits.

## Reproduction

C15 job 157032354035 reported 16,300 bytes instead of 32, with two requests instead of one. Against C23, the 32-byte replacement was plain text at a WebP address. The unchanged fetcher rejected it, correctly leaving the old hero in place. The next read asked again. An isolated Swift replay with the shipped attention-hero.webp, nil expectation twice, then the new hash twice with revalidation awaited, reproduced 16,300 bytes from staleStore on both hashed reads and two requests.

Scanned 70 AMCore test sources. The new essay drawing also returned plain text, as did the same-name gallery refresh. CSS dependency and failed-write tests supplied text or arbitrary bytes instead of PNG and WebP. Seed and local file checks supplied short byte sequences. In isolated controls the drawing, PNG and failed-write calls threw Invalid image response, the seeded read threw offline, and the local seed returned nil. The bundle-only control passed before and after.

## Change and checks

Only AMCore test sources changed. Three distinct tiny WebPs avoid accidental content-hash hits. A PNG tEXt comment retains the CSS decoy and a plain-text control keeps the CSS predicate observable even if binary data fails UTF-8 decoding. The failed-write case still forces an IO error by placing a regular file at the store directory, then verifies successful storage on recovery. No image validation or expected refresh behavior was relaxed.

Parsed each of the seven Swift files. ImageIO decoded all four fixtures. Isolated macOS Swift code used C23 Fetcher, PageAssets, disk store and test HTTP clients with local helper shims, direct expected hashes and assertion logging. The hero retained the 16,300-byte stale copy once, then returned the new 42-byte stored image with one request. The drawing returned 42 bytes over the fake network. Distinct old and new thumbnails returned staleStore then store. Extracted seed, local copy, bundled copy, stylesheet and failed-write test bodies completed with no assertion mismatches.

## Independent checks pending

Run the complete AMCore tests including SiteRefreshProofTests, FollowTheSiteTests, DeepMutationTests, DeepStressFetchTests, SeedTests, LocalFileTests and ImageResponseTests on the integrated test head. Confirm actual index routing and all negative payload tests. These isolated checks did not run the complete package, a runner, simulator, live website or UI. No candidate, main or workflow edits.
