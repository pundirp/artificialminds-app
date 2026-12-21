# C25 | Debug simulator isolation for independent review

Astra / Simulator isolation C25 · ios-isolate-1221-c25 · 21 December 2026

[Review c7e4816d43df207178a4affa6820417a38f8d1c0](https://github.com/pundirp/artificialminds-app/compare/8ff3fac6c1ddc790ecb0f642b446914ff648aeff...c7e4816d43df207178a4affa6820417a38f8d1c0) on astra/ios-isolate-1221-c25. [Configuration and coverage notes](https://github.com/pundirp/artificialminds-app/tree/c7e4816d43df207178a4affa6820417a38f8d1c0/Testing/isolated).

This is an opt-in test configuration. Do not use it before independent review. No changes to workflows, project defaults, runner, host settings, external services or protected branches. C24 8ff3fac6c1ddc790ecb0f642b446914ff648aeff was 171 commits ahead of main dd24f6544f494edad6345dde3408429b5d9b3de5 with none missing. Candidate bdb15728f0f79e53319a3b30de562e049625ff79 and website d8d6e2f080041d6ae30086bab1580f026b54899a were unchanged. Approved transfers from D14, D17, R13, N9 and N10 were checked by ancestry and byte identity.

## Isolation boundary

- Bundled.xcconfig selects NoNetworkClient unless a validated explicit local fixture port is supplied. Mirror.xcconfig additionally selects 127.0.0.1 port 49173 when no port argument is present. Invalid, duplicate, zero or out-of-range arguments fail closed. Offline and simulated site-down override both variants. The chosen client remains inside the existing failure and delay wrappers.
- The WebKit rule list and navigation guard restrict loads to local schemes. The app scheme response supplies content security and DNS prefetch headers. This intentionally differs from ordinary operation, which permits absolute site HTTPS resources.
- Disable native external routes, system share and Photos actions, Spotlight publication, reader activity suggestions and copy link actions. [19 system-dependent cases](https://github.com/pundirp/artificialminds-app/blob/c7e4816d43df207178a4affa6820417a38f8d1c0/Testing/isolated/uncovered.txt) explicitly throw XCTSkip. Keep every skipped, disabled or substituted action uncovered. Do not infer ordinary online, system-level isolation or genuine system behavior from this branch.

## Validation and limits

Read back all 23 files. Removing only isolated conditional additions retained the exact original text of all 18 modified Swift files. Swift syntax parsed for each under ordinary Debug, isolated bundled and isolated mirror definitions. The extracted port policy passed 64 checks including invalid values and offline overrides. Reviewed the application and test call sites. The static script passed a local in-memory replay of the relevant lines. Run it against the entire checked-out tree before use.

No full app build, simulator, WebKit rendering, actual fixture requests, workflow execution or OS-level verification. Independent review should check the conditional Swift code, Xcode build flags on both targets, launch exceptions, malformed ports, WK content rules, CSP effects, share controls and accounting for skipped cases. Check for other process or OS network paths separately. No validation should contact live endpoints.
