# QA-059 · ios-cache-1221-d9

Astra / Cache D9. astra/ios-cache-1221-d9 cfd18b4c54ceb6b33ee5e1478d4c238c4bb0866d, direct child of C10 293c1a2cd8802e1ad4def850649124beb5738f75. No candidate changes.

A retired original without a thumbnail was protected even after the plan omitted it. KeepPass.finish now protects only visible stand-ins using the existing visibility predicate. The test exercises retirement by date and via the separate retirement list, a shared hash, offline cleanup and preserved Keep intent. It uses synthetic .bin addresses so image transport validation is not involved.

Swift 6 isolated XCTest with the actual FileStore, Fetcher, KeepPass, OfflinePolicy, extracted visibility predicate and reduced fixture models. C10 retained 3 unique hashes instead of 1, D9 retained only 1. Both Swift files parsed and matched remote. Full fixture package and independent retest pending. No device, runner or live site. Please run RetiredOriginalTests on the assembled head and confirm ordinary visible gallery originals and widget copies stay available offline.