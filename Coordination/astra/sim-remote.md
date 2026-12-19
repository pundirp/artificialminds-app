# Sim remote: the app in a simulator on the owner's Mac, used by hand through a local web page

Status: tool built and checked locally (fake simctl, a fake test loop, a real browser on the page). Run 1 (self-test, iPhone 17 Pro, run 50340154276, commit da25288) queued at 16:37 UTC behind another agent's Mac job (b9-mac run 50339846122, job "Mac all" on am-mac since 16:36 UTC). The Mac's runner is listening; it is busy.

Branch tool/sim-remote (from main dd24f65), worktree /home/claude/wt-sim-remote.

## Files on the branch
- UITests/SimRemote/SimRemoteTests.swift: one test, `testRemoteSession`. It skips itself without SIMREMOTE_PORT, so the whole UI test bundle in ci.yml passes over it.
- .github/sim-remote/server.py: the server (Python 3 standard library), 127.0.0.1 only, port 8765 (8766 if 8765 is taken; the log says which).
- .github/sim-remote/page.html: the page (plain HTML and vanilla JS, nothing from outside).
- .github/sim-remote/client.py: the self-test, which plays the browser from inside the job.
- .github/sim-remote/start.txt: the trigger file (a push of a change to it runs the workflow with its settings).
- .github/workflows/sim-remote.yml: the workflow.

## How to start a session
```
gh workflow run sim-remote.yml -R pundirp/artificialminds-app --ref tool/sim-remote \
  -f device="iPhone 17 Pro" -f minutes=180 -f args="-uiTestingTrace" -f ref=main -f selftest=false
```
- device: "iPhone 17 Pro" (default), "iPad Pro 13-inch (M5)", "iPhone SE (3rd generation)", "iPhone Duo".
- minutes: 1 to 260 (default 180). The test ends itself then; the job's limit is 300.
- args: launch arguments for the first launch. Empty is the app as a reader gets it on a fresh install (intro first). `-uiTestingTrace` adds the app's trace (needed for /trace) and changes nothing else a reader sees. `-flag.*` is refused.
- ref: the app to build: a branch name or a full commit id (default main). Only the tool's files are laid over it.
- Build takes several minutes after the job starts. The page works once the log of step "Start the page's server" prints `SIMREMOTE page: http://localhost:8765/ ...` and the page's status line says "test connected".
- Find the run: `gh run list -R pundirp/artificialminds-app --workflow sim-remote.yml --limit 3`. End early: the page's "quit session" button, or `gh run cancel <run id>` (the simulator is deleted either way).
- One session at a time (concurrency group sim-remote). The Mac runs one job at a time, so a session waits behind any other Mac job.

## Address in the browser pane (on the owner's Mac)
- http://localhost:8765/ or http://127.0.0.1:8765/ (8766 if the log says so).

## The page: controls and ids
- `#shot` the screen. Click = tap at that point. Drag = swipe (the drag's time is the swipe's duration, 0.1 to 2 s). Hold still over 0.7 s = long press. A red dot marks a tap.
- `#status` last command, OK or NOT OK, the round trip in ms and the test's own ms, and the answer text. `#conn` below the picture: test connected or not, device, orientation, app state and window size, keyboard shown, text size, minutes left.
- Type: `#text`, `#btn-type`, `#btn-type-return`, `#chk-tap-first` (tap the last clicked point, wait 0.8 s, then type), `#btn-return`, `#btn-delete`, `#btn-escape`, `#btn-kbd` (is a software keyboard shown, and which element has keyboard focus). Enter in `#text` types with a return.
- Move: `#btn-back` (swipe from the left edge), `#btn-scroll-up`, `#btn-scroll-down` (a screen, with a hold at the end so it does not fling), `#tap-x`, `#tap-y` (filled by each click; type an n= value from the dump), `#btn-tap-xy`, `#btn-doubletap-xy`, `#btn-longpress-xy`.
- Device: `#btn-rotate-portrait`, `#btn-rotate-left`, `#btn-rotate-right`, `#btn-flip` (turns the picture a half turn if a turned screen shows upside down), `#btn-home`, `#btn-background`, `#btn-foreground`, `#btn-terminate`, `#btn-light`, `#btn-dark` (the app is light only, so dark changes the system around it), `#btn-text-smaller`, `#btn-text-larger`, `#sel-text-size` (the twelve content size categories), `#alert` and `#btn-alert` (tap a system alert's button by its title).
- App: `#args`, `#btn-relaunch` (with `#args`), `#btn-relaunch-offline` (adds -uiTestingOffline), `#btn-relaunch-first` (adds -uiTestingFirstLaunch), `#url` and `#btn-open` (an https://artificial-minds.org/... address handed to the app as a universal link), `#wait-s` and `#btn-wait`, `#btn-refresh`, `#link-full` (full-size PNG).
- Look inside: `#btn-dump`, `#btn-dump-all` (every element, also unnamed groups), `#btn-dump-springboard` (the system: alerts, share sheet parts, home screen), `#btn-trace`, `#btn-log`, `#btn-quit`, `#dump` (the text area where the tree, trace or log shows).
- For scripts in the pane: `window.am.cmd({verb: "tap", x: 0.5, y: 0.5})` returns a promise of the answer.
- The picture refreshes after every command (twice) and every 2 s when no command is running.

## Commands (POST /cmd, JSON; the page builds them)
Points are 0 to 1 across and down the app's window, as the picture shows it.
- `tap {x,y}`, `doubletap {x,y}`, `longpress {x,y,seconds 0.2-10}`, `swipe {x1,y1,x2,y2,duration 0.05-5,hold 0-3}`
- `type {text, optional x,y to tap first}` (app.typeText into what has focus), `key {key: return|delete|escape|tab}`, `kbd`
- `rotate {to: portrait|landscapeLeft|landscapeRight|portraitUpsideDown}`, `home`, `background`, `foreground`, `terminate`
- `launch {args}` (terminates and launches again with these arguments), `open {url}` (https://artificial-minds.org/... only, by XCUIApplication.open, as F18AddressTests do)
- `alert {title}` (a button of a system alert through the springboard, or of an alert in the app; answers with the buttons it saw when none matches)
- `dump {target: app|springboard, all}`: one line per element: type, 'label', id=, value=, frame in points, n=x,y (its centre for a tap)
- `wait {seconds 0-120}`, `state`
- Run by the server itself with simctl on this job's simulator: `textsize {size: larger|smaller|<category>}` (simctl ui content_size), `appearance {mode: light|dark}` (simctl ui appearance), `flip`.
- Other routes: GET /shot.jpg, GET /shot-full.png, GET /log (last 200 commands and answers), GET /trace (last 200 lines of the app's trace, when launched with -uiTestingTrace), GET /status, POST /quit. The test uses GET /hello, GET /next (long poll, 20 s), POST /result.
- A command never fails the test: every XCTest issue is caught (`record(_:)` is overridden) and comes back as the answer's text with ok false; the session goes on.

## Safety of the tool
- Bound to 127.0.0.1 only. The Host header must be localhost or 127.0.0.1 with the port (no DNS rebinding); an Origin, if sent, must be the page's own; every request that acts needs a custom header (X-AM), which another site's page cannot send without a preflight that the server never grants.
- Fixed routes; no file serving, no directory listing. No request text reaches a shell: simctl and sips get argument lists; verbs are fixed; numbers are clamped; text has length limits; launch arguments are split like a shell would split them and never run by one.
- No traceback is ever printed (it would print a path). The server's log, the test lines and the self-test's summary pass through the workspace filter; every `head` sits before the filter; the artifact is checked for "/Users/" and the home folder before upload.

## Why no page comes from the network, and no visit reaches the live site
- Debug build for the simulator, as the UI tests build it. In every simulator build AMCore's BuildFlags keep visit counting off (countVisits false, dry run on) and the message form off (Settings > Send a message opens nothing and writes the address to the trace), so Safari is not opened by that row. The server refuses any `-flag.*` launch argument, so neither can be turned on from the page.
- Pages come from the app's bundle through the amsite:// scheme (SiteSchemeHandler); the scheme handler asks the network only for a file the bundle and the store lack. With -uiTestingTrace, each file served is traced as "served <file> <n> bytes from <app|store|network>"; the self-test counts the network ones (see below).
- What the app does fetch in a normal launch, as in ci.yml's UI tests: the index app.json and pictures, through its HTTP client. `#btn-relaunch-offline` (-uiTestingOffline) stops every request.
- `open` takes only https://artificial-minds.org/ addresses and hands them to the app (XCUIApplication.open), never to Safari. The simulator's own Safari is left alone.

## Limits
- Latency: see the self-test numbers below. Each command waits for XCTest's "app idle" check; after a turn of the device, XCTest has been seen to wait 60 s for idle (gate dd24f65 diagnostic). A command answers after at most 60 s (150 s for launch, open, terminate, dump); a command still queued then is taken back, never run late.
- The share sheet is a system view: reach it with taps on the picture and `dump system`; it can be slow.
- Permission alerts belong to the springboard: use `#alert` with the button's title ("Allow", "Don't Allow", "OK").
- Keyboard: the simulator is booted headless (simctl boot, no Simulator app window from this job), so no hardware keyboard is attached by this job and the software keyboard comes up as on a phone. `#btn-kbd` says whether it is shown and which element has focus. If the owner's Simulator app is open, it may show this simulator too and attach the Mac's keyboard; the switch for that ("Connect Hardware Keyboard") is a preference of the Simulator app on the Mac, outside this simulator, so the tool does not touch it. Neither simctl nor a defaults key inside the simulator turns it off. To see what a phone user sees on a field that takes no typing: tap the field, press `#btn-kbd` (keyboard shown? focus on the field?), then type; the answer says whether the software keyboard was shown and gives XCTest's own error if nothing had focus.
- One display only on the iPhone Duo (simctl's default display).
- A turned device: simctl gives the screen as the display is built (portrait); the server turns the picture by the device's orientation. If it shows upside down, press `#btn-flip`.

## Run ids
- Run 1: 50340154276, commit da25288, push of start.txt (self-test, iPhone 17 Pro, 25 min, -uiTestingTrace). Queued behind b9-mac.

## Self-test
(pending)
