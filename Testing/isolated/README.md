# Isolated Debug simulator regression

What runs today is `python3 Testing/isolated/check.py`, the row `isolated-build` of the quick check. No workflow builds with the two
configurations below. How the app is tested stands in `Tests/README.md`.

Review this configuration before use. It is a separate test build. It cannot certify coverage of the ordinary build or guarantee isolation of iOS system processes. No workflow is provided.

## Selecting the configuration

Use the full reviewed checkout and the existing ArtificialMinds Debug scheme. Generate the project with the pinned XcodeGen. Run `python3 Testing/isolated/check.py` from the checkout. This is a static diagnostic only.

For a future authorized simulator test job, add exactly one of these arguments to the Debug build-for-testing invocation.

- `-xcconfig Testing/isolated/Bundled.xcconfig` selects only bundled and cached bytes unless an explicit fixture port is supplied.
- `-xcconfig Testing/isolated/Mirror.xcconfig` selects the existing mirror protocol on numeric loopback port 49173. This is suitable only when a trusted read-only fixture server is already bound there in the isolated job. Fail the job before launch if the bind or fixture check fails.

Use clean, distinct job-local derived data for each variant. Verify the app and UI test Swift compiler invocations both include AM_ISOLATED_REGRESSION, and AM_ISOLATED_MIRROR only for Mirror. Do not run a binary whose build identity cannot be established. Never pair ordinary UI tests with the isolated app or isolated tests with the ordinary app. Opting in outside a Debug simulator produces a compile error. No project or scheme defaults change.

## Requests and restrictions

Offline and simulated site-down launches always use NoNetworkClient. FollowTheSiteTests forwards TEST_RUNNER_AM_SITE_PORT as an explicit -uiTestingSiteAt argument to the app. Use its own disposable server and fixture directory from Testing/follow-site. A single canonical decimal port in 1024 through 65535 is accepted. Invalid or duplicate arguments disable transport. Missing launch arguments use only the compiled default. LocalSiteClient accepts the site host and sends one request to 127.0.0.1. No retry path selects the ordinary URLSession transport.

WebKit uses a scheme allowlist, an HTTP response content security policy on the app scheme and a navigation guard. Direct HTTPS resources including site assets are blocked. A missing compiled WebKit rule list prevents page load. Core Spotlight indexing, reader activity suggestions, native share presentations, copy-link actions, Photos writes and external URL actions are disabled. Some interactions, system prompts and available assets will differ. No host, OS, network, signing or workflow changes are part of this branch.

## Coverage accounting

Keep all selectors in the test inventory. The cases in uncovered.txt, none today, explicitly throw XCTSkip under isolation. Record them separately from platform skips and failures, including the two diagnostic Before cases and any class-level filters. Recheck those cases on an independently safe setup before claiming full coverage. A skipped or mocked system action is never evidence of a successful handoff. Also treat ordinary network transport, authentication, system share targets, link previews, predictions, external navigation and online-only page behavior as unverified.

Independently check both variants with offline, no arguments, malformed ports, relaunch, forced site-down and the controlled follow-site server. Check WebKit rule compilation, bundled links and rendering. Never probe isolation by visiting a live address. A separate assessment of the simulator environment is required for any system-level network guarantee.
