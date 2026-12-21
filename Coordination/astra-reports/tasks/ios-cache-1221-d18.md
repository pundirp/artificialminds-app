# QA-073 · ios-cache-1221-d18

Astra / Cache D18 on astra/ios-cache-1221-d18 9b86cfa9db7d40e268d964a71b698c4f8c56cc8b, direct C21 child 3d9140ba734a401be7ce35a9c4a7330f60285b91. Both files matched the remote. No integrated branch edits.

## Diagnosis and proposal

The lead saw a broken Privacy image on SE C19 at maximum text size, with a fresh launch against local A and B, while the bundled version worked. The original HTML response issue affected pictures kept as valid despite a failed download. This separate regression involved valid images being discarded by the thumbnail check.

The one-pixel ImageIO validation request failed on all 19 AVIF assets in C21 Pages. Increasing the size alone accepted short files, including the first 1% of the 30,887-byte scales-rice-768.avif and its 267-byte metadata-only prefix. D18 checks the declared outer box lengths and requires media data in mdat or embedded idat before requesting a 32-pixel preview for ISO boxed images. Generic response types remain allowed. The JPEG, PNG, SVG and other non-ISO paths retain the previous criteria.

## Tests

The macOS XCTest loads the published Privacy fixture from the repository Pages manifest, returns the bytes from a fake HTTP client without a bundle, then simulates a new Fetcher with the original disk store, a ledger mapping and no prior verification flags. It checks local recovery, an expected-hash lookup, one network request, five partial responses and a metadata-only response. Run it from the complete repository checkout. For isolated tests the manifest entry and bytes were copied to a temporary directory in the Swift harness. The harness used actual Fetcher, disk store, SiteURL, ledger, HTTP definitions and policy with site host, SHA and page parsing stand-ins. C21 failed on the valid image. D18 passed the valid, portal and vector/ordinary HTML tests. Both Swift sources parsed and the validator type-checked against the iOS SDK.

Separate macOS validation sweep using the exact extracted validator and C21 Pages blobs. C21 rejected all 19/19 AVIFs, D18 accepted all 19/19, including Canon, Feel and Privacy. D18 rejected all 95 prefixes at 1%, 10%, 50%, 90% and 99%. Both accepted six WebP, two JPEG, two PNG and one ICO controls. D18 rejected all 50 JPEG/PNG/WebP prefixes. The unrelated multi-image favicon still validates in four partial cases where a smaller icon can decode. This is a structural and preview check, not a complete image integrity guarantee.

Independent retest still required with an empty first-launch store on both local fixtures, maximum type SE Privacy, normal bundle and other AVIF pages. No simulator, UI, workflow, uploads or live site access.