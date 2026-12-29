import SwiftUI
import WebKit
import AMCore

/// What the page's reader script tells the app (bridge version 1, technical design, section 4).
enum BridgeEvent {
    case ready(headings: [(id: String, text: String, level: Int)])
    case place(ReadingPlace)
    case restoredPosition(headingID: String?, progress: Double)
    case book(Bool)
    /// A part of the appendix stands open, or none does.
    case part(Bool)
    case bars(up: Bool)
    /// The page, or the Canon's open book, went more than one screen down, or came back from there.
    case far(Bool)
    /// The clock was tapped: to the top of the page.
    case clock
    case note(SourceNote)
    case picture(src: URL)
    case selection(quote: String, fragment: String)
    case navigate(Route)
    case loaded
    /// The page's first bytes are in (WebKit committed the load): the load is alive (step 4, F2).
    case arrived
    case failed(Error)
    /// WebKit's page process died three times in a row: start the screen again.
    case processGone
    /// The system ended the page's process, and the page is asked for again: until it is back its view is white.
    case processEnded
    /// The web view was made before the rule list was ready: make it again (the screen bumps its id).
    case needsNewView
    /// Where the page set its title and lead picture, in page points (reader.js, on load).
    case head(title: CGRect?, picture: CGRect?)
    /// The kept place has been put back for the last time on load, and WebKit was nudged to draw it (step 7,
    /// S7-firstrun-05: the cover lifted on the page's top, a blank page showed, then the page jumped to the place).
    case restored
    /// An experiment's page has text and has been through two of its frames: it is drawn (step 7, S7-firstrun-02).
    case painted
    /// WebKit did not start this web view's load, asked twice (step 7e, S7-firstrun-03e): the screen gives the page
    /// another web view (it bumps its id). Sent only when the screen allowed it (`changeView`).
    case notStarted
}

/// Use only the links the bridge extracted, in source order. Keep the note's
/// exact wording, including plain text if a label is missing or truncated.
struct SourceNote: Identifiable {
    let id = UUID()
    let text: AttributedString

    init(items: [String], links: [[String: String]]) {
        var remaining = items.joined(separator: "\n\n").prefix(4000)
        var result = AttributedString()
        for link in links.prefix(64) {
            guard let raw = link["text"], let href = link["href"] else { continue }
            let label = raw.split(whereSeparator: { $0.isWhitespace }).joined(separator: " ")
            guard !label.isEmpty, let range = remaining.range(of: label) else { continue }
            result.append(AttributedString(String(remaining[..<range.lowerBound])))
            var span = AttributedString(String(remaining[range]))
            if let url = URL(string: href), let host = url.host, !host.isEmpty,
               url.user == nil, url.password == nil,
               SiteURL.isOwn(url) || ["https", "http"].contains(url.scheme?.lowercased() ?? "") {
                span[AttributeScopes.FoundationAttributes.LinkAttribute.self] = SiteURL.toWeb(url) ?? url
            }
            result.append(span)
            remaining = remaining[range.upperBound...]
        }
        result.append(AttributedString(String(remaining)))
        text = result
    }
}

/// A key's scroll: a screen or a line, down or up; the token changes with every press.
struct KeyScroll: Equatable {
    var page: Bool
    var down: Bool
    var token: Int
}

/// A request to go to a chapter of the open page.
struct ReaderJump: Equatable {
    var id: String
    var token: Int
}

/// One WKWebView for an essay or an experiment, loading from the app's scheme. Essays get the
/// reader script in its own content world; experiments get nothing (mock round 9, item 4).
struct SiteWebView: UIViewRepresentable {
    /// Passed in, not read from the environment: the coordinator uses it after the view is built.
    let model: AppModel
    var url: URL
    var piece: Piece?
    var bridge: Bool
    var fragment: String? = nil
    /// Opened from another page's link: no kept place is put back (R2-a-07).
    var atTop = false
    var textFactor: Double = 1
    var insets: EdgeInsets = EdgeInsets()
    /// A chapter to go to: its element id and a number that changes with every request (the Contents sheet).
    var dismissBook = 0
    /// Escape was pressed while a part of the appendix stood open: the page is asked first; the number changes each time.
    var pageEscape = 0
    var jump: ReaderJump? = nil
    /// The page goes to its top (ReaderTop, a tap on the clock); the number changes each time.
    var toTop = 0
    /// How much of the bar's height the page has got back: 0 while the bar shows.
    var barAway: CGFloat = 0
    /// While the bar is away in a small window: how far the window's own buttons reach in over the page.
    var corner: CGFloat = 0
    /// A key asked the page to scroll (B-19).
    var keyScroll = KeyScroll(page: false, down: true, token: 0)
    /// The reader asks WebKit to draw: a loaded page has not said it is drawn (step 7c); the number changes each time.
    var drawKick = 0
    /// A load WebKit has not started 4 s after it was asked for is asked for again once on this web view (step 7e).
    var askAgain = true
    /// ... and 4 s after that the screen is told (`.notStarted`) to give the page another web view (step 7e).
    var changeView = false
    /// Keys while the page holds them (a tap on the page makes WebKit's view the first responder, and the screen's own
    /// key catcher is then out of the chain): "escape", "pageDown", "pageUp", "lineDown", "lineUp" (tester B retest B-19).
    var onKey: ((String) -> Void)? = nil
    var onEvent: (BridgeEvent) -> Void

    static let world = WKContentWorld.world(name: "am")
    /// The site's #fceeeb.
    static let pastTheEnd = UIColor(red: 252 / 255, green: 238 / 255, blue: 235 / 255, alpha: 1)
    /// One private (nothing written to disk) data store for every page.
    @MainActor static let dataStore = WKWebsiteDataStore.nonPersistent()
    #if DEBUG
    @MainActor static var killed = false
    #endif

    // MARK: Warm web views (sitting 14)
    //
    // What the first open waited on was WebKit starting a page process for the site: about 6 s on CI's simulators
    // (run 48914440217, iPad: the page was served from the app in 7 ms, 4 to 7 s after the load was asked for; a
    // killed process took 6.5 s to come back). So one web view for essays and one for experiments are made at launch,
    // fully set up, with a blank page of the site's own origin loaded, so their process is running; an open takes one
    // and loads its page in the same process, and a closed page's web view goes back to be taken again.

    @MainActor private static var spare: [Bool: WKWebView] = [:]
    /// Test switches only: web views whose load is never started (`-uiTestingForce NOSTART`).
    @MainActor private static let forcedNoStart = NSHashTable<WKWebView>.weakObjects()
    @MainActor private static weak var warmModel: AppModel?

    /// Makes the spare web views (after the index is in, so the scheme handler knows the pages' hashes).
    @MainActor static func prewarm(model: AppModel) {
        warmModel = model
        if AppModel.tracing { checkRuleLists(model: model) }
        withBlockList { _ in
            for bridge in [true, false] where spare[bridge] == nil { setSpare(makeWarm(model: model), bridge) }
        }
    }

    // MARK: The spares wait in the window (step 7c, S7-firstrun-03d)
    //
    // WebKit draws every page through its GPU process, and that process quits when no page is connected to it: on Back
    // the reader's web view was thrown away (a new spare was already made), its page process ended, and the GPU process,
    // left with no page, quit at once under memory pressure ("GPUProcess::tryExitIfUnused: ... no longer useful",
    // reason IdleExit). The spares were never on screen, so they never connected. The next page then waited for a cold
    // start of the GPU process before it could draw anything: 1 to 8 s on CI in run 1 of step 7c, 20 to 35 s in the
    // tester's runs, a white page under the bars. So the spares wait inside the window, behind the app's own view, where
    // the user never sees them: WebKit counts them as on screen, their blank page draws once and stays connected, the GPU
    // process stays, and a page is never loaded into a web view outside the window. `-uiTestingOld PARK` keeps the old
    // way (spares off the window).

    /// A view at the back of the window that holds the spares: no touches, nothing for VoiceOver, white like their pages.
    @MainActor private static var park: UIView?

    @MainActor private static func parkView() -> UIView? {
        if let p = park, p.window != nil { return p }
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        guard let scene = scenes.first(where: { $0.activationState == .foregroundActive }) ?? scenes.first,
              let window = scene.keyWindow ?? scene.windows.first else { return nil }
        let p = park ?? UIView()
        p.isUserInteractionEnabled = false
        p.isAccessibilityElement = false
        p.accessibilityElementsHidden = true
        p.backgroundColor = .white
        p.frame = window.bounds
        p.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        window.insertSubview(p, at: 0)
        park = p
        return p
    }

    // MARK: Has a spare's page process answered? (step 7e, S7-firstrun-03e)
    //
    // A load given to a web view whose page process has not yet run that view's first page waits for the process: in the
    // step 7b tester's 511 loads, 38 of the 46 that took more than 2 s to start (the two of 15.7 and 17.8 s among them)
    // were such views, the blank page decided a moment before the reader's page; twice a page never started at all (About
    // from Settings after an offline launch, and a new web view of the old reload). While a web view waits as a spare it
    // has a small delegate of its own that notes when its blank page has loaded; a spare whose blank page has not loaded
    // `spareSilentLimit` seconds after it was first asked for is not given to a page, which gets a new web view instead.

    /// Seconds after a spare first asked for its blank page with no blank page loaded, after which it is not used.
    static let spareSilentLimit: TimeInterval = 8
    /// Spares whose page process has loaded a page since it started.
    @MainActor private static let answered = NSHashTable<WKWebView>.weakObjects()
    /// When a spare that has not answered first asked for its blank page.
    @MainActor private static let silentSince = NSMapTable<WKWebView, NSDate>.weakToStrongObjects()

    /// The spares' delegate: notes a loaded blank page, and loads it again when the spare's page process ends.
    @MainActor private final class SpareWatch: NSObject, WKNavigationDelegate {
        static let shared = SpareWatch()
        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            // Test switches only (`-uiTestingForce SPARESILENT`): a spare's blank page never counts as loaded.
            if TestSwitch.force("SPARESILENT") { return }
            SiteWebView.answered.add(webView)
            SiteWebView.silentSince.removeObject(forKey: webView)
        }
        func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
            SiteWebView.answered.remove(webView)
            SiteWebView.warmModel?.trace("spare \(SiteWebView.kind(webView)) view: its page process ended; blank page again")
            SiteWebView.blank(webView)
        }
    }

    @MainActor private static func kind(_ web: WKWebView) -> String {
        spare[true] === web ? "essay" : spare[false] === web ? "experiment" : "taken"
    }

    @MainActor private static func setSpare(_ web: WKWebView?, _ bridge: Bool) {
        spare[bridge] = web
        if let web { parkSpare(web) }
    }

    /// Puts a spare in the window, at the window's size; tries again for 20 s while there is no window yet (launch).
    @MainActor private static func parkSpare(_ web: WKWebView, tries: Int = 0) {
        guard !TestSwitch.old("PARK"), spare.values.contains(where: { $0 === web }) else { return }
        guard let p = parkView() else {
            if tries < 40 { DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { parkSpare(web, tries: tries + 1) } }
            return
        }
        web.frame = p.bounds
        web.scrollView.scrollsToTop = false      // behind the app: a tap on the clock is for the page in front
        web.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        p.addSubview(web)
        warmModel?.trace("spare \(spare[true] === web ? "essay" : "experiment") view in the window")
    }

    @MainActor private static func makeWarm(model: AppModel) -> WKWebView? {
        guard let fetcher = model.fetcher, let rules = compiled else { return nil }
        let config = WKWebViewConfiguration()
        config.websiteDataStore = dataStore
        let handler = SiteSchemeHandler(fetcher: fetcher, index: { [weak model] in model?.index },
                                        counterMode: AppVisitCounter.mode, counterScript: AppVisitCounter.script)
        if AppModel.tracing {
            handler.log = { [weak model] in model?.trace($0) }
            handler.onCounterScript = { [weak model] in model?.noteCounterScriptServed() }
        }
        config.setURLSchemeHandler(handler, forURLScheme: SiteURL.scheme)
        config.allowsInlineMediaPlayback = true
        config.dataDetectorTypes = []
        config.preferences.isElementFullscreenEnabled = false
        config.defaultWebpagePreferences.preferredContentMode = .mobile
        config.userContentController.add(rules)
        let web = KeyedWebView(frame: CGRect(x: 0, y: 0, width: 320, height: 480), configuration: config)
        web.allowsBackForwardNavigationGestures = false      // native Back owns it
        web.allowsLinkPreview = false
        web.isFindInteractionEnabled = true
        web.isOpaque = false
        web.backgroundColor = .white
        // What the system draws over the page's words, a selection and its handles, in the site's red. WebKit on iOS does
        // not take the page's own colour for them.
        web.tintColor = UIColor(Theme.red)
        web.scrollView.contentInsetAdjustmentBehavior = .never
        #if DEBUG
        web.isInspectable = true
        #endif
        #if DEBUG
        DrawDiag.made[ObjectIdentifier(web)] = Date()
        #endif
        web.navigationDelegate = SpareWatch.shared
        blank(web)
        return web
    }

    /// A blank page of the site's own origin: the process stays the site's, so the next page needs no new one.
    @MainActor private static func blank(_ web: WKWebView) {
        #if DEBUG
        DrawDiag.blanked[ObjectIdentifier(web)] = Date()
        #endif
        if !answered.contains(web) && silentSince.object(forKey: web) == nil { silentSince.setObject(NSDate(), forKey: web) }
        // One near-white point: a parked spare draws a frame of its own (step 7c), which connects it to WebKit's GPU process.
        web.loadHTMLString("<!doctype html><html><head><meta name=viewport content=\"width=device-width\"></head><body style=\"margin:0;background:#fff\"><div style=\"width:1px;height:1px;background:#fefefe\"></div></body></html>",
                           baseURL: URL(string: "\(SiteURL.scheme)://artificial-minds.org/"))
    }

    /// When each spare last loaded its blank page.
    @MainActor private static var spareWoken: [Bool: Date] = [:]

    /// The other kind's spare, if it has stood idle for a while, loads its blank page again, so WebKit has its page
    /// process running again by the time a link in this page opens one (step 4, F19: the first essay opened from an
    /// experiment a minute or more after launch waited 1.4 s for WebKit to answer at all, and 4 to 6 s in all on the iPad
    /// mini, where later essays took 2 s).
    @MainActor private static func wakeSpare(_ bridge: Bool, model: AppModel) {
        guard let w = spare[bridge], Date().timeIntervalSince(spareWoken[bridge] ?? .distantPast) > 20 else { return }
        spareWoken[bridge] = Date()
        model.trace("spare \(bridge ? "essay" : "experiment") view woken")
        blank(w)
    }

    /// The next page gets a web view of its own, never a spare: its first one did not draw (ReaderView, step 7,
    /// S7-firstrun-03). Only under `-uiTestingOld RELOAD` since step 7b.
    @MainActor static var freshNext = false
    /// Test switches only: how many of the reader's next loads are never asked for (step 7e). `-uiTestingForce SWALLOW1`:
    /// the first (asking again starts it); SWALLOW2: both loads of the first web view (the second web view starts it);
    /// NOLOAD: all three loads of the first opening, so nothing starts and the reader's limit ends the wait (step 7b).
    @MainActor static var swallowLeft = TestSwitch.force("NOLOAD") ? 3 : TestSwitch.force("SWALLOW2") ? 2 : TestSwitch.force("SWALLOW1") ? 1 : 0

    /// A ready web view for an essay (bridge) or an experiment, taken from the spares when there is one.
    @MainActor private static func take(bridge: Bool, model: AppModel) -> (WKWebView, warm: Bool)? {
        if freshNext {
            freshNext = false
            guard let w = makeWarm(model: model) else { return nil }
            // `-uiTestingForce NOSTART`: the case the step 7b tester saw, a new web view that never loads.
            if TestSwitch.force("NOSTART") { forcedNoStart.add(w) }
            return (w, false)
        }
        // Started after this page's own load has been asked for (the caller loads at once), so it never comes first.
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { wakeSpare(!bridge, model: model) }
        if let w = spare[bridge] {
            spare[bridge] = nil
            // Another one for the next open (a second essay pushed over this one), once this page is under way.
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                if spare[bridge] == nil, let m = warmModel { setSpare(makeWarm(model: m), bridge) }
            }
            let name = bridge ? "essay" : "experiment"
            let silent = silentSince.object(forKey: w).map { Date().timeIntervalSince($0 as Date) }
            if !answered.contains(w), let silent, silent >= spareSilentLimit {
                // Its page process has not answered (step 7e): a page given to it may never start.
                model.trace(String(format: "spare %@ view: no blank page %.1f s after asking: a new web view", name, silent))
                w.removeFromSuperview()
                return makeWarm(model: model).map { ($0, false) }
            }
            // The trace file only (the on-screen trace keeps its length): whether this spare's process has answered.
            if AppModel.tracing {
                TraceFile.write(answered.contains(w) ? "spare \(name) view: its blank page loaded"
                                : String(format: "spare %@ view: blank page asked %.1f s ago, not loaded yet", name, silent ?? -1))
            }
            w.autoresizingMask = []      // the reader lays it out from here
            return (w, true)
        }
        return makeWarm(model: model).map { ($0, false) }
    }

    // Search links carry an element ID and/or an encoded text directive. Run once
    // between the experiment's paint frames, in isolation with no message handler.
    private static let experimentLanding = #"""
    (function() {
      function decode(s) { try { return decodeURIComponent(s); } catch (_) { return s; } }
      const [id, directive = ''] = fragment.split(':~:text=');
      const anchor = id && document.getElementById(decode(id));
      const parts = directive.split('&')[0].split(',');
      const prefix = parts[0].endsWith('-') ? decode(parts.shift().slice(0, -1)) : '';
      const phrase = decode(parts[0] || '');
      function fold(s) { return s.normalize('NFC').toLowerCase().replace(/[’‘]/g, "'").replace(/\s+/g, ' ').trim(); }
      function find(root, words) {
        const nodes = document.createTreeWalker(root, NodeFilter.SHOW_TEXT);
        const spans = [];
        let text = '', node, block, space = false;
        while ((node = nodes.nextNode())) {
          const el = node.parentElement;
          if (!node.data.trim()) { space = true; continue; }
          if (!el || el.closest('script, style, nav, [hidden], [aria-hidden="true"]')) continue;
          if (!el.getClientRects().length || getComputedStyle(el).visibility !== 'visible') continue;
          const range = document.createRange();
          range.selectNodeContents(node);
          if (!range.getClientRects().length) continue;
          const next = el.closest('p, li, h2, h3, figcaption, blockquote');
          if (text && (space || /^\s/.test(node.data) || block !== next)) text += ' ';
          spans.push({at: text.length, node});
          text += fold(node.data);
          block = next;
          space = /\s$/.test(node.data);
        }
        const i = text.indexOf(words);
        if (i < 0) return null;
        const at = i + words.length - fold(phrase).length;
        const span = spans.reverse().find(s => s.at <= at);
        if (!span) return null;
        const range = document.createRange();
        range.selectNodeContents(span.node);
        // Offsets in folded text omit leading and repeated whitespace.
        let offset = 0, end = -1;
        for (const token of span.node.data.matchAll(/\S+/g)) {
          end += 1 + fold(token[0]).length;
          if (end > at - span.at) {
            offset = token.index;
            break;
          }
        }
        range.setStart(span.node, offset);
        return range.getClientRects()[0];
      }
      let rect;
      if (fold(phrase)) {
        const words = fold(prefix + ' ' + phrase);
        rect = (anchor && find(anchor, words)) || find(document.body, words);
      }
      if (!rect && anchor) rect = anchor.getClientRects()[0];
      if (rect) window.scrollBy({top: rect.top - Math.min(80, innerHeight * 0.15), behavior: 'instant'});
    })();
    """#

    // Experiments have no reader bridge. This function stays in the isolated world and changes
    // only layout, keeping the live page, answers and input focus across type changes.
    // The experiment world has no reader bridge. Keep the same accessible
    // Begin control in flow, pinned only until its natural position is visible.
    private static let experimentLayout = """
    html[data-am-large] :is(main, article, header, .panel, .field, .stage, .choices, .fieldrow, .xc) {
      min-inline-size: 0;
      overflow-wrap: anywhere;
    }
    html[data-am-large] :is(button, input, textarea) {
      max-inline-size: 100%;
      box-sizing: border-box;
      overflow-wrap: anywhere;
    }
    html[data-am-large] :is(.fieldrow, .choices, .foot:has(.skipall)) { flex-wrap: wrap; }
    html[data-am-large] .grid:has(.choices) {
      grid-template-columns: repeat(auto-fit, minmax(min(100%, 13rem), 1fr)) !important;
    }
    html[data-am-large] .face.front .choices { grid-column: 1 / -1; grid-row: 3; }
    html[data-am-large] .choice { min-width: 0; white-space: normal; }
    html[data-am-large] #stage:has(#p-intro.on) { padding-block: 12px; }
    html[data-am-large] #p-intro .glyph { max-height: 48px; margin-block: 0 8px; }
    html[data-am-large] #p-intro h1 { margin-block: .35em; }
    html[data-am-large] #p-intro .lede { margin-bottom: .6em; }
    /* On the shortest screens it is below the edge at the site's own size too. */
    /* While it is pinned, a band of the page's paper runs beside and under it, so no line of words shows in part. */
    #p-intro #begin {
      position: sticky; bottom: calc(12px + var(--am-bottom, 0px)); z-index: 1;
      box-shadow: 0px 0px 0 6px var(--paper, white), 90px 0px 0 6px var(--paper, white), 180px 0px 0 6px var(--paper, white), 270px 0px 0 6px var(--paper, white), 360px 0px 0 6px var(--paper, white), 450px 0px 0 6px var(--paper, white), 540px 0px 0 6px var(--paper, white), 630px 0px 0 6px var(--paper, white), 0px 14px 0 6px var(--paper, white), 90px 14px 0 6px var(--paper, white), 180px 14px 0 6px var(--paper, white), 270px 14px 0 6px var(--paper, white), 360px 14px 0 6px var(--paper, white), 450px 14px 0 6px var(--paper, white), 540px 14px 0 6px var(--paper, white), 630px 14px 0 6px var(--paper, white);
    }
    html[data-am-large] #p-intro #begin {
      position: sticky;
      bottom: calc(12px + var(--am-bottom, 0px));
      z-index: 1;
      display: block;
      margin: 0;
      min-height: 44px;
    }
    body { padding-bottom: var(--am-bottom, 0px) !important; }
    .bar:has(#revealBtn) { padding-bottom: calc(.55rem + var(--am-bottom, 0px)) !important; }
    /* Where the Light Begins under a finger: the two bands a finger could drag in cover the column from top to bottom,
       so a swipe to read on placed the marker. Under a finger only the red handle and the marker themselves are held
       (touchGrips); a swipe anywhere else scrolls, and a tap still places. */
    @media (pointer: coarse) {
      #spectrum > .dragzone { pointer-events: none; }
      #spectrum .am-grip { position: absolute; inset: 0; width: auto; height: auto; touch-action: none; pointer-events: auto; }
      #spectrum .handle .am-grip { inset: -8px -11px; }
      #spectrum .lanehint { touch-action: pan-y; }
    }
    .field[data-am-short] { display: flex; flex-direction: column; }
    .field[data-am-short] .fieldnote { order: 1; }
    /* The Mirror Search holds the second report and the text back for five seconds after the line is filed. The held
       text kept its room, so a swipe led to an empty screen (B3). It takes its room when it shows. */
    #after:has(> #body[style*="hidden"]) > :not(#reports), #after:has(> #body[style*="hidden"]) ~ .expwrap { display: none !important; }
    /* The Stitched Movie: the film strips stand on the same margin as their labels and captions (B21). */
    .tb-sheet .tb-track { width: auto; margin-inline: var(--tb-pad, 12px); }
    /* Where the Light Begins: "From the essay" and the row of experiments in the title's column (B22). */
    .wrap:has(> .stage) > :is(.am-belongs, .expnav) { grid-column: 2 !important; }
    @media (max-width: 1000px) { .wrap:has(> .stage) > :is(.am-belongs, .expnav) { grid-column: 1 !important; } }
    /* Human or Machine?: once revealed, the text runs in a narrow column. The row of experiments stands on it (B23). */
    body.revealed .wrap > .expnav { max-width: var(--measure); margin-inline: auto; }
    """

    private static let experimentType = """
    (function(initial) {
      const root = document.documentElement;
      let factor, width, base, pass = 0;
      // Where the Light Begins sizes its boxes from each other and comes to rest after a few passes. One pass left the
      // rail and "Drag up to place" at the old height, over the names. Asked again until several passes agree.
      function remeasure() {
        const mine = ++pass;
        let last = '', calm = 0, tries = 0;
        (function again() {
          if (mine !== pass) return;
          window.dispatchEvent(new Event('resize'));
          const now = Array.from(document.querySelectorAll('#spectrum, #row, #baseline')).map(function(el) {
            const box = el.getBoundingClientRect();
            return Math.round(box.top + window.scrollY) + ',' + Math.round(box.height);
          }).join('|');
          calm = now === last ? calm + 1 : 0;
          last = now;
          if (calm < 3 && ++tries < 25) setTimeout(again, 100);
        })();
      }
      function apply(next) {
        if (next === factor && width === window.innerWidth) return;
        const first = factor === undefined;
        const live = !first && next !== factor;
        const anchor = live && window.scrollY > 0
          ? Array.from(document.querySelectorAll('p, li, h2, h3, figure, input')).find(function(el) {
              const rect = el.getBoundingClientRect();
              return rect.bottom > 0 && rect.top < window.innerHeight;
            }) : null;
        const top = anchor && anchor.getBoundingClientRect().top;
        // Re-measure only when a breakpoint can change. Reading the root on
        // successive size changes can pick up the previous scaled size in WebKit.
        if (first || width !== window.innerWidth) {
          root.style.removeProperty('font-size');
          base = parseFloat(getComputedStyle(root).fontSize);
          width = window.innerWidth;
        }
        factor = next;
        root.toggleAttribute('data-am-large', factor > 1.05);
        root.style.fontSize = factor === 1 ? '' : base * factor + 'px';
        // Let the experiment remeasure diagrams just as it does after rotation.
        if (live || (first && factor !== 1)) {
          remeasure();
        }
        if (anchor && anchor.isConnected) window.scrollBy(0, anchor.getBoundingClientRect().top - top);
      }
      apply(initial);
      window.__amExperimentType = apply;
      window.addEventListener('resize', function() { apply(factor); });
      const late = function() { if (factor !== 1) remeasure(); };
      window.addEventListener('load', late);
      if (document.fonts && document.fonts.ready) document.fonts.ready.then(late);
    })
    """

    /// The scripts for this page: reader.js, its style sheet and the site's chrome rules for an essay; for an
    /// experiment only the top of the page tidied and its text size. Set again on every take.
    @MainActor private func installScripts(_ controller: WKUserContentController, coordinator: Coordinator) {
        controller.removeAllUserScripts()
        controller.removeAllScriptMessageHandlers()
        // Every page, essay or experiment: the app's name as the visit's source for the page's counter, in the page's own
        // world (the owner's task of 14 December 2026; AppVisitLabel), and in a dry run the hook that drops the count
        // (AppVisitCounter).
        for script in AppVisitCounter.userScripts { controller.addUserScript(script) }
        if AppVisitCounter.mode == .dryRun {
            controller.add(coordinator, contentWorld: .page, name: VisitCounter.dryRunHandlerName)
        }
        if bridge {
            if let js = Bundle.main.url(forResource: "reader", withExtension: "js", subdirectory: "Contract")
                .flatMap({ try? String(contentsOf: $0, encoding: .utf8) }) {
                controller.addUserScript(WKUserScript(source: js, injectionTime: .atDocumentStart, forMainFrameOnly: true, in: Self.world))
            }
            if let css = Bundle.main.url(forResource: "reader", withExtension: "css", subdirectory: "Contract")
                .flatMap({ try? String(contentsOf: $0, encoding: .utf8) }) {
                // At document start, before the page draws: the site's own bar and menu never show, not even for a
                // moment (sitting 3; was added at document end, so the bar flashed).
                let inject = "(function(){var s=document.createElement('style');s.setAttribute('data-am','');s.textContent=\(Self.jsString(Self.chromeCSS + css));(document.head||document.documentElement).appendChild(s);})();"
                controller.addUserScript(WKUserScript(source: inject, injectionTime: .atDocumentStart, forMainFrameOnly: true, in: Self.world))
            }
            controller.addUserScript(WKUserScript(source: Self.chromeJS, injectionTime: .atDocumentEnd, forMainFrameOnly: true, in: Self.world))
            controller.add(coordinator, contentWorld: Self.world, name: "am")
        } else {
            // An experiment gets no bridge (no handler, nothing posted), only the top of the page tidied as in the
            // reader: reader.js's tidyTop, the one copy, and its few style rules (sitting 8).
            if let js = Bundle.main.url(forResource: "reader", withExtension: "js", subdirectory: "Contract")
                .flatMap({ try? String(contentsOf: $0, encoding: .utf8) }),
               let a = js.range(of: "/* am-top-begin */"), let b = js.range(of: "/* am-top-end */"), a.upperBound < b.lowerBound {
                var fn = String(js[a.upperBound..<b.lowerBound])
                // No row stays marked after a finger has scrolled over it, as in the reader.
                if let c = js.range(of: "/* am-mouse-begin */"), let d = js.range(of: "/* am-mouse-end */"), c.upperBound < d.lowerBound {
                    fn += String(js[c.upperBound..<d.lowerBound]) + "\ntry { stylesForAMouseAlone(); } catch (e) {}"
                }
                let css = Self.experimentLayout + ".runhead, nav.topnav, p.backnav, .am-band, #am-mini { display: none !important; } "   // from the first frame (tester B-31)
                    + "html, body { overflow-x: clip !important; } "   // the page never pans sideways (sweep D4)
                    // Mirror Search on phones. Keep the actions above the keyboard and let the meter yield to the dots.
                    + "@media(max-width: 540px) { .field:has(#rep) .fieldnote { margin-top: .5rem; line-height: 1.35; } "
                    + ".field:has(#rep) .fieldrow { margin-top: .5rem; gap: .7rem; } "
                    + ".foot:has(.skipall) { gap: 10px; flex-wrap: wrap; row-gap: 16px; } "
                    + ".foot:has(.skipall) .meter { flex: 1 1 32px; max-width: 88px; } } "
                    + "html[data-am-large] .choices { flex-wrap: wrap !important; } "   // c03's buttons at a larger text (D2-12)
                    + ".am-belongs { margin: .7em 0 0 !important; padding: 0 !important; font-size: .82rem; line-height: 1.35; font-variant-caps: small-caps; letter-spacing: .06em; color: #666666; } "
                    // 44 points (sweep N3-05). This note stays outside the string: inside it, the CSS parser dropped
                    // the rule after it, the line's space below (step 4, S4-webkit-01).
                    + ".am-belongs a { color: inherit; text-decoration: none; display: inline-block; padding: 12px 0; margin: -12px 0; } "
                // The reader's text size, as the reader sets it: the root font size times the factor (sweep D-F11).
                let size = Self.experimentType + "(\(min(textFactor, 1.35)));"
                // The style at document start, so the page's own top line never shows, not even for a frame (B-31).
                let style = "(function(){var s=document.createElement('style');s.textContent=\(Self.jsString(css + " .am-belongs { margin-bottom: .9em !important; }"));(document.head||document.documentElement).appendChild(s);})();"
                controller.addUserScript(WKUserScript(source: style, injectionTime: .atDocumentStart, forMainFrameOnly: true, in: Self.world))
                // WebKit centres the input without accounting for its two actions. Once the keyboard settles, scroll just
                // far enough to reveal them. The keyboard can come later than a fixed wait (the folded Duo: "File it" was
                // out of reach in two tries of four), so every change of the visible room asks again. Where the note
                // between the field and its actions leaves no room for both, the actions go above the note.
                let reveal = """
                const field = document.getElementById('rep');
                if (field && window.visualViewport) {
                    const v = window.visualViewport, box = field.closest('.field'), actions = field.parentElement.querySelector('.fieldrow');
                    let timer = 0;
                    const fit = function() {
                        if (!actions || document.activeElement !== field) return;
                        const need = function() { return actions.getBoundingClientRect().bottom - v.offsetTop - v.height + 16; };
                        const room = function() { return field.getBoundingClientRect().top - v.offsetTop - 12; };
                        if (need() > room() && box) box.setAttribute('data-am-short', '');
                        const delta = need();
                        if (delta > 0) window.scrollBy(0, Math.min(Math.max(room(), 0), delta));
                    };
                    const soon = function() { clearTimeout(timer); timer = setTimeout(fit, 120); };
                    field.addEventListener('focus', function() { [600, 1200, 2000].forEach(function(ms) { setTimeout(fit, ms); }); });
                    field.addEventListener('input', soon);
                    v.addEventListener('resize', soon);
                }
                """
                // The page itself knows a held control by the class of its drag bands: each control gets one of its own size.
                // The words "Drag up to place" scroll under a finger; a tap on them still places the marker, by its key.
                let touchGrips = """
                const column = document.getElementById('spectrum');
                if (column && matchMedia('(pointer: coarse)').matches) {
                    column.querySelectorAll('#handle, #amark .chip').forEach(function(control) {
                        const grip = document.createElement('span');
                        grip.className = 'dragzone am-grip';
                        grip.setAttribute('aria-hidden', 'true');
                        if (getComputedStyle(control).position === 'static') control.style.position = 'relative';
                        control.append(grip);
                    });
                    const hint = document.getElementById('lanehint'), mark = document.getElementById('amark');
                    if (hint && mark) {
                        addEventListener('pointerdown', function(e) {
                            if (e.pointerType === 'touch' && e.target === hint) e.stopPropagation();
                        }, true);
                        hint.addEventListener('click', function() {
                            mark.dispatchEvent(new KeyboardEvent('keydown', { key: 'Home', bubbles: true, cancelable: true }));
                        });
                    }
                }
                """
                let src = "(function(){" + fn + "\ntidyTop();" + size + reveal + touchGrips + "})();"
                controller.addUserScript(WKUserScript(source: src, injectionTime: .atDocumentEnd, forMainFrameOnly: true, in: Self.world))
            }
        }
    }

    func makeCoordinator() -> Coordinator { Coordinator(parent: self) }

    func makeUIView(context: Context) -> WKWebView {
        let model = self.model
        let coordinator = context.coordinator
        var request: URLRequest?
        if let target = SiteURL.toScheme(url) {
            var c = URLComponents(url: target, resolvingAgainstBaseURL: true)
            // Experiment results land after layout. The initial request must not scroll separately.
            if bridge, let f = fragment, !f.contains(":~:") { c?.fragment = f }
            request = URLRequest(url: c?.url ?? target)
        }
        // The rule list goes in before the first load, so the page never reaches another host. No rule list, no page:
        // without it an outside script could run in the app (review R-15).
        func open(_ web: WKWebView, warm: Bool) {
            installScripts(web.configuration.userContentController, coordinator: coordinator)
            web.navigationDelegate = coordinator
            web.uiDelegate = coordinator
            web.scrollView.scrollsToTop = true
            if bridge { web.scrollView.delegate = coordinator }
            coordinator.web = web
            #if DEBUG
            TryKill.all.add(web)
            #endif
            // Past the page's start and end the site's pink paper shows (23 December 2026). The page can colour only itself, and
            // this web view is not opaque. White again on the page, so no pink shows where WebKit is late to draw.
            coordinator.paper = web.scrollView.observe(\.contentOffset) { [weak web] list, _ in
                MainActor.assumeIsolated {
                    let y = list.contentOffset.y, foot = max(0, list.contentSize.height + list.contentInset.bottom - list.bounds.height)
                    let colour = y < -1 || y > foot + 1 ? Self.pastTheEnd : UIColor.white
                    if web?.backgroundColor != colour { web?.backgroundColor = colour }
                }
            }
            // Each file of this page the app serves is a sign the load is alive (step 6, F2): under a slow connection
            // WebKit's commit came 32 s after the app had served the page (run 49787082719), and the wait's timer must
            // not count that time as "nothing came".
            (web.configuration.urlSchemeHandler(forURLScheme: SiteURL.scheme) as? SiteSchemeHandler)?.onServed = { [weak coordinator] in
                coordinator?.loadStarted()
                coordinator?.parent.onEvent(.arrived)
            }
            model.trace("web view \(warm ? "warm" : "new"); load \(request?.url?.absoluteString ?? "nothing")")
            #if DEBUG
            if DrawDiag.on && bridge {
                DrawDiag.current = coordinator
                model.trace("draw: at load (\(warm ? "spare" : "new"), \(DrawDiag.ages(web))): " + DrawDiag.ui(web))
            }
            #endif
            // Test switches only: the load is never asked for (step 7b, S7-firstrun-03).
            // NOSTART also stops the blank page makeWarm asked for, so nothing at all loads (run 1 of step 7b: the blank
            // page went on, and the old way showed it).
            if Self.forcedNoStart.contains(web) { web.stopLoading(); model.trace("forced: this load never starts (NOSTART)"); return }
            coordinator.request = request
            coordinator.issueLoad()
            // WebKit may not start it (step 7e): watched until it does.
            coordinator.watchStart(askAgain: askAgain, changeView: changeView)
        }
        if Self.compiled != nil, let (web, warm) = Self.take(bridge: bridge, model: model) {
            open(web, warm: warm)
            return web
        }
        // The rule list is not compiled yet (the first seconds after launch): a web view without a page until it is.
        let holder = WKWebView(frame: .zero)
        holder.backgroundColor = .white
        holder.isOpaque = false
        Self.withBlockList { list in
            guard list != nil else { coordinator.parent.onEvent(.failed(URLError(.cannotLoadFromNetwork))); return }
            model.trace("rules compiled late")
            coordinator.parent.onEvent(.needsNewView)
        }
        return holder
    }

    func updateUIView(_ web: WKWebView, context: Context) {
        context.coordinator.parent = self
        // Escape asks the page first: a pop-up of the page that is open (7's book card) takes it and closes, and the
        // reader stays (step 4, S4-webkit-02). Without one, the reader goes back as before.
        let coordinator = context.coordinator
        (web as? KeyedWebView)?.onKey = onKey.map { pass in
            { [weak web] key in
                if key == "escape", let web, KeyCatcher.KeyView.closesWhatStandsOver(web) { return }
                guard key == "escape", self.bridge else { pass(key); return }
                coordinator.escape { used in if !used { pass(key) } }
            }
        }
        guard bridge else {
            coordinator.resizeExperiment(in: web)
            return
        }
        if context.coordinator.sentFactor != textFactor {
            context.coordinator.sentFactor = textFactor
            context.coordinator.send(["type": "text", "factor": textFactor])
        }
        if context.coordinator.sentTop != insets.top {
            context.coordinator.sentTop = insets.top
            context.coordinator.send(["type": "insets", "top": insets.top, "bottom": insets.bottom, "side": 0])
        }
        if barAway != context.coordinator.barAway || corner != context.coordinator.corner {
            context.coordinator.barAway = barAway
            context.coordinator.corner = corner
            context.coordinator.send(["type": "bar", "up": barAway == 0, "height": barAway, "corner": corner])
        }
        if toTop != context.coordinator.topToken {
            context.coordinator.topToken = toTop
            context.coordinator.send(["type": "top"])
            context.coordinator.nudgeIfBlank(after: [0.6, 1.4], jump: true)
        }
        if drawKick != context.coordinator.drawKick {
            context.coordinator.drawKick = drawKick
            context.coordinator.nudge(after: [0])
        }
        if dismissBook != context.coordinator.bookToken {
            context.coordinator.bookToken = dismissBook
            context.coordinator.send(["type": "dismissBook"])
        }
        if pageEscape != coordinator.escapeToken {
            coordinator.escapeToken = pageEscape
            coordinator.escape { used in if !used { coordinator.parent.onKey?("escape") } }
        }
        if keyScroll.token != context.coordinator.keyToken {
            context.coordinator.keyToken = keyScroll.token
            context.coordinator.send(["type": "scroll", "page": keyScroll.page, "down": keyScroll.down])
        }
        // A Contents tap before the page is ready waits for it (review R-18).
        if let jump, jump.token != context.coordinator.jumpToken, context.coordinator.isReady {
            context.coordinator.jumpToken = jump.token
            context.coordinator.send(["type": "goto", "steps": [["kind": "heading", "id": jump.id]], "tint": true])
            // A long jump on a large screen could leave the reading area unpainted for seconds (tester B-03, iPad
            // Pro 13): nudge WebKit to draw where the page now is.
            context.coordinator.nudgeIfBlank(after: [0.15, 0.6], jump: true)
            #if DEBUG
            context.coordinator.watchSteady(landing: true)
            #endif
        }
    }

    /// The website's own top bar and menu, hidden from the app side: the selectors the site uses today (its
    /// `.runhead` home link, the site menu and its dots, the menu's fallback link) and the `data-site-chrome` mark the
    /// website will add (w6 contract), so it keeps working when that is live. reader.js filters obsolete project labels.
    static let chromeCSS = """
    #site-menu, #site-menu-all, .site-menu, .menu-open, .menu-fallback, .runhead > a.home, [data-site-chrome], .am-hide, #share-panel { display: none !important; }
    section.write, #write-h, form#msg, #e-form, #done { display: none !important; }
    main:has(> section.about + section.write) {
        display: block !important;
        max-width: 38rem;
        margin-inline: auto !important;
    }
    /* Folding: enlarged type also enlarges the rem-based picture. Reserve
       room for the title and let each phrase wrap if it still needs to. */
    @media (min-width: 1001px) {
        .hero.hero-d { grid-template-columns: minmax(0, 1fr) min(25rem, 45%); }
        .hero.hero-d h1 span { white-space: normal; }
    }
    html { scroll-padding-top: 70px; }
    body { margin-top: 0 !important; }

    """

    /// Links that only lead to the site's home, in its header, running head, top navigation, footer or navigation, hidden
    /// as the mock hides them (app.js injectReader): the app's own bar goes home. The words at the page's foot stay.
    static let chromeJS = """
    (function () {
      var home = /^\\/(index\\.html)?$/;
      var list = document.querySelectorAll('a[href]');
      for (var i = 0; i < list.length; i++) {
        var a = list[i], u;
        try { u = new URL(a.href); } catch (e) { continue; }
        if (u.host !== 'artificial-minds.org' || !home.test(u.pathname) || u.hash) continue;
        // The page's last line: the words "Artificial Minds", beside "Share this article" and set the same, go home as
        // on the website (the owner, 23 December 2026).
        if (a.matches('.endlink > .am-logo') && a.parentElement.querySelector('.sp-endbtn')) continue;
        var par = a.parentElement, alone = par && par !== document.body && par.textContent.trim() === a.textContent.trim();
        var host = alone ? par : a;   // only the home link, not its whole line (sweep D-P03)
        if (alone || a.closest('.runhead, header, .topnav, .endlink, footer, nav, .masthead')) host.classList.add('am-hide');
      }
      // A page's end that held only the home link and the share button: its rule and space go too (sweep D2-13).
      // Only what is drawn counts: the share button's icon is hidden with its button by the style, not by a class,
      // and kept the empty footer and its rule (step 6, D2-13).
      var drawn = function (e) {
        if ((e.innerText || '').trim()) return true;
        var m = e.querySelectorAll('img, svg, input, button, video, canvas');
        for (var k = 0; k < m.length; k++) if (m[k].getClientRects().length) return true;
        return false;
      };
      var ends = document.querySelectorAll('footer, .endlink');
      for (var j = 0; j < ends.length; j++) {
        if (!drawn(ends[j])) ends[j].classList.add('am-hide');
      }
    })();
    """

    static func dismantleUIView(_ web: WKWebView, coordinator: Coordinator) {
        // A late answer of this page (its "painted") must not reach the reader's next attempt (step 7b).
        coordinator.gone = true
        web.configuration.userContentController.removeAllScriptMessageHandlers()
        web.stopLoading()
        web.navigationDelegate = nil
        web.uiDelegate = nil
        web.scrollView.delegate = nil
        web.scrollView.scrollsToTop = false
        coordinator.paper = nil
        web.backgroundColor = .white
        // A web view whose load WebKit never started is not kept as a spare (step 7e): its page process may never answer.
        if coordinator.stalled { answered.remove(web); return }
        // Back to the spares when there is room, with a blank page of the site, so its process stays warm.
        let bridge = coordinator.parent.bridge
        guard web.configuration.urlSchemeHandler(forURLScheme: SiteURL.scheme) != nil else { return }
        // A spare whose page process has not answered gives its place to this web view, whose process has just run a page
        // (step 7e: run 50126848082, iPhone SE, the spare made 16 s earlier had not loaded its blank page, while the
        // closing About view, alive, was let go; no new web view's process answered for the next 22 s).
        if let held = spare[bridge], held !== web, coordinator.everStarted, !answered.contains(held) {
            coordinator.parent.model.trace("spare \(bridge ? "essay" : "experiment") view has not answered: the closing view takes its place")
            spare[bridge] = nil
            held.removeFromSuperview()
        }
        guard spare[bridge] == nil else { return }
        web.configuration.userContentController.removeAllUserScripts()
        // Its page process has answered if this page's load started.
        if coordinator.everStarted { answered.add(web); silentSince.removeObject(forKey: web) } else { answered.remove(web) }
        web.navigationDelegate = SpareWatch.shared
        blank(web)
        spare[bridge] = web
        // Parked on the next turn, once SwiftUI has taken the view out of the reader.
        DispatchQueue.main.async { parkSpare(web) }
    }

    /// Every host but the site is blocked, so no outside script runs in the app (technical design, sections 3 and 14).
    /// https on the site stays allowed for absolute addresses a page may hold (they load from the network, not the
    /// store; see NOTES, O1). The visit counter adds at most two exact addresses, by mode (AMCore's VisitCounter): the
    /// script `amsite://gc.zgo.at/count.js`, which the scheme handler serves from the app's copy, and in mode on the
    /// count `https://artificialminds.goatcounter.com/count?...`. Version 1 is in mode off everywhere, so it adds neither.
    #if AM_ISOLATED_REGRESSION
    // Keep the allowlist independent of analytics flags. A failed compilation
    // leaves the existing empty holder in place and never loads a page.
    @MainActor static var blockRules: String {
        #"[{"trigger":{"url-filter":".*"},"action":{"type":"block"}},{"trigger":{"url-filter":"^amsite:"},"action":{"type":"ignore-previous-rules"}},{"trigger":{"url-filter":"^about:"},"action":{"type":"ignore-previous-rules"}},{"trigger":{"url-filter":"^data:"},"action":{"type":"ignore-previous-rules"}},{"trigger":{"url-filter":"^blob:"},"action":{"type":"ignore-previous-rules"}}]"#
    }
    #else
    @MainActor static var blockRules: String { VisitCounter.contentRules(AppVisitCounter.mode) }
    #endif
    @MainActor static var compiled: WKContentRuleList?

    @MainActor static func withBlockList(_ then: @escaping @MainActor (WKContentRuleList?) -> Void) {
        if let compiled { then(compiled); return }
        WKContentRuleListStore.default().compileContentRuleList(forIdentifier: VisitCounter.ruleListIdentifier(AppVisitCounter.mode), encodedContentRuleList: blockRules) { list, error in
            // UNCHECKED: the completion runs on the main thread (WebKit documents it so); asserted here.
            MainActor.assumeIsolated {
                compiled = list
                then(list)
            }
        }
    }

    /// Traced runs only: WebKit compiles the rule list of every mode, so a simulator run proves that the list a real
    /// device compiles (mode "on") is valid, though the simulator itself uses another. Each under its own name.
    @MainActor static func checkRuleLists(model: AppModel) {
        for mode in [VisitCounter.Mode.off, .dryRun, .on] {
            WKContentRuleListStore.default().compileContentRuleList(forIdentifier: "am-check-" + mode.rawValue,
                                                                    encodedContentRuleList: VisitCounter.contentRules(mode)) { list, error in
                MainActor.assumeIsolated {
                    model.noteRuleCheck(mode.rawValue + (list != nil ? " ok" : " failed: \(error.map { "\($0)" } ?? "?")"))
                }
            }
        }
    }

    static func jsString(_ s: String) -> String {
        let data = try? JSONSerialization.data(withJSONObject: [s])
        let arr = data.flatMap { String(data: $0, encoding: .utf8) } ?? "[\"\"]"
        return String(arr.dropFirst().dropLast())
    }

    @MainActor
    final class Coordinator: NSObject, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler, UIScrollViewDelegate {
        var parent: SiteWebView
        weak var web: WKWebView?
        var sentFactor: Double = 0

        // A late change during navigation must also reach the new document even when
        // its atDocumentEnd script was created with the previous setting.
        private var experimentReady = false
        func resizeExperiment(in web: WKWebView, ready: Bool = false) {
            guard !parent.bridge, !gone else { return }
            if ready { experimentReady = true }
            // The page keeps clear of the home indicator by itself once its view reaches the screen's edge (B20).
            (web as? KeyedWebView)?.onSafeArea = { [weak self, weak web] in
                if let self, let web { self.sendBottom(web) }
            }
            if ready { sendBottom(web) }
            guard experimentReady, sentFactor != parent.textFactor else { return }
            sentFactor = parent.textFactor
            let js = "window.__amExperimentType && window.__amExperimentType(\(min(sentFactor, 1.35)))"
            web.evaluateJavaScript(js, in: nil, in: SiteWebView.world) { _ in }
        }

        private func sendBottom(_ web: WKWebView) {
            guard !parent.bridge, !gone, experimentReady else { return }
            let js = "document.documentElement.style.setProperty('--am-bottom', '\(Double(web.safeAreaInsets.bottom))px')"
            web.evaluateJavaScript(js, in: nil, in: SiteWebView.world) { _ in }
        }

        var bookToken = 0
        var escapeToken = 0
        var topToken = 0
        var barAway: CGFloat = 0
        var corner: CGFloat = 0
        var jumpToken = 0
        var sentTop: CGFloat = -1
        var reloads = 0
        var keyToken = 0
        var drawKick = 0
        /// The page's process has ended in this view, and the last place that the page told before.
        private var ended = false
        private var lastPlace: ReadingPlace?
        /// reader.js said "ready": a jump can be sent.
        var isReady = false
        /// A head whose top did not match the bar: the insets are sent again once, then the head is taken (review R-13).
        var insetsResent = false
        /// This load's page has said it is drawn (`.painted` sent once per load).
        var paintAsked = false
        /// The web view has left the screen (dismantled): its late answers are dropped.
        var gone = false
        /// This page's request, for asking again (step 7e).
        var request: URLRequest?
        /// WebKit's start of this page's load is watched (step 7e).
        private var startWatch: LoadStartWatch?
        private var startToken = 0
        private var askedAt = Date()
        /// WebKit started this page's load at least once in this web view.
        var everStarted = false
        /// WebKit never started the load here and the page moved to another web view: this one is let go.
        var stalled = false

        /// Asks WebKit to load the page, unless a test switch swallows the load (`-uiTestingForce SWALLOW1` and others).
        func issueLoad() {
            guard let web, let request else { return }
            if parent.bridge && SiteWebView.swallowLeft > 0 {
                SiteWebView.swallowLeft -= 1
                parent.model.trace("forced: this load never starts (\(SiteWebView.swallowLeft) more)")
                return
            }
            web.load(request)
        }

        /// Watches the load just asked for until WebKit starts it (step 7e, LoadStartWatch): asks again, then asks the
        /// screen for another web view.
        func watchStart(askAgain: Bool, changeView: Bool) {
            guard request != nil else { return }
            askedAt = Date()
            startWatch = LoadStartWatch(askedAt: askedAt, askAgain: askAgain, changeView: changeView)
            startToken += 1
            tickStart(startToken)
        }

        private func tickStart(_ token: Int) {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
                guard let self, token == self.startToken, !self.gone, var w = self.startWatch, !w.finished else { return }
                let step = w.check(now: Date(), active: UIApplication.shared.applicationState == .active)
                self.startWatch = w
                let after = Date().timeIntervalSince(self.askedAt)
                switch step {
                case .askAgain?:
                    self.parent.model.trace(String(format: "load not started after %.1f s: asked again", after))
                    self.issueLoad()
                case .otherView?:
                    self.parent.model.trace(String(format: "load not started after %.1f s: a second web view", after))
                    self.stalled = true
                    self.parent.onEvent(.notStarted)
                    return
                case .leave?:
                    self.parent.model.trace(String(format: "load not started after %.1f s: the limit ends the wait", after))
                    return
                case nil:
                    break
                }
                self.tickStart(token)
            }
        }

        /// WebKit asked to decide on this page, or asked the app for one of its files: the load has started.
        func loadStarted() {
            everStarted = true
            guard var w = startWatch, !w.started else { return }
            let late = w.asked > 1
            w.start()
            startWatch = w
            // Traced only when it came after asking again, so the trace keeps its usual length.
            if late { parent.model.trace(String(format: "load started %.1f s after the first ask", Date().timeIntervalSince(askedAt))) }
        }

        /// The page's fonts are in and it has been through two of its frames: it is drawn, and the reader's cover may go
        /// (step 7, S7-firstrun-02: on the first essay of a fresh install the cover lifted on a white page for 1.2 to 2 s,
        /// and the page then drew in its own fonts). Asked once per load, after the page is parsed.
        func askPainted() {
            guard !paintAsked, let web else { return }
            paintAsked = true
            // Test switches only: the page never answers (step 7b, S7-firstrun-03).
            if TestSwitch.force("NOPAINT") { parent.model.trace("forced: no painted answer (NOPAINT)"); return }
            let started = Date()
            #if DEBUG
            watchStuck(asked: started)
            #endif
            web.callAsyncJavaScript("try { await document.fonts.ready; } catch (e) {} await new Promise(function (r) { requestAnimationFrame(function () { requestAnimationFrame(r); }); }); return true;",
                                    arguments: [:], in: nil, in: .defaultClient) { [weak self] _ in
                MainActor.assumeIsolated {
                    guard let self, !self.gone else { return }
                    self.parent.model.trace(String(format: "painted (%.0f ms after asking)", Date().timeIntervalSince(started) * 1000))
                    #if DEBUG
                    self.drawEnded()
                    self.steady?.painted()
                    #endif
                    self.parent.onEvent(.painted)
                }
            }
        }

        init(parent: SiteWebView) { self.parent = parent }

        /// Watches the scroll for the colour past the page's ends.
        var paper: NSKeyValueObservation?

        #if DEBUG
        private func killOnce() {
            guard !SiteWebView.killed else { return }
            SiteWebView.killed = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 6) { [weak self] in
                guard let self, let web = self.web else { return }
                self.parent.model.trace("killing the page process")
                let sel = NSSelectorFromString("_killWebContentProcess")
                if web.responds(to: sel) { _ = web.perform(sel) }
            }
        }

        /// Tests of a still page (SteadyWatch): on only with AM_STEADY.
        private var steady: SteadyWatch?
        func watchSteady(landing: Bool = false) {
            guard SteadyWatch.seconds > 0, let web else { return }
            steady = SteadyWatch(web) { [weak self] in self?.parent.model.trace($0) }
            guard landing else { return }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in self?.steady?.settled() }
        }

        // MARK: Step 7c diagnostics (DrawDiag.on only)
        private var drawToken = 0
        private var stuck = false

        /// While the page has not said it is drawn: its state 3 s after asking and every 3 s up to 27 s.
        func watchStuck(asked: Date) {
            guard DrawDiag.on, parent.bridge else { return }
            drawToken += 1
            stuck = false
            let token = drawToken
            for s in [3.0, 6, 9, 12, 15, 18, 21, 24, 27] {
                DispatchQueue.main.asyncAfter(deadline: .now() + s) { [weak self] in
                    guard let self, token == self.drawToken else { return }
                    self.stuckTick(s)
                }
            }
        }

        func drawEnded() {
            drawToken += 1
            guard stuck else { return }
            stuck = false
            parent.model.trace("draw: UNSTUCK, painted came")
        }

        private func stuckTick(_ s: Double) {
            guard !gone, let web else { return }
            let model = parent.model
            if !stuck {
                stuck = true
                DrawDiag.stuckCount += 1
                model.trace("draw: STUCK, no painted \(Int(s)) s after asking (number \(DrawDiag.stuckCount) of this launch)")
            }
            model.trace("draw: stuck +\(Int(s)) s: " + DrawDiag.ui(web))
            DrawDiag.probe(web, "stuck +\(Int(s)) s", model: model)
        }
        #endif

        private func installEnding() {
            guard let page = parent.piece, page.kind == .essay || page.kind == .gallery else { return }
            send(["type": "ending",
                  "chapters": page.chapters.flatMap(\.withSections).map(\.id),
                  "sections": page.appendix.map { ["id": $0.id, "title": $0.title] }])
        }

        /// "Share this article" at the page's end was tapped: the same panel as Share in the bar, placed by those words.
        private func sharePage(_ words: CGRect) {
            guard let web, let page = parent.piece else { return }
            SharePanel.present(SharedPage(parent.model, piece: page, url: page.url), model: parent.model,
                               anchor: web.convert(words, to: nil), atEnd: true)
        }

        /// A tap on the clock goes to the top the way the menu's row does, so the reader's place goes there with it.
        func scrollViewShouldScrollToTop(_ scrollView: UIScrollView) -> Bool {
            parent.model.trace("clock tapped")
            parent.onEvent(.clock)
            return false
        }

        #if DEBUG
        /// Asks the test's script every half second and traces each new answer; an empty answer means it is still at work.
        private func measure(_ web: WKWebView, with probe: String, last: String = "") {
            guard !gone else { return }
            web.evaluateJavaScript(probe, in: nil, in: SiteWebView.world) { [weak self, weak web] result in
                MainActor.assumeIsolated {
                    guard let self, let web else { return }
                    var answer = last
                    switch result {
                    case .success(let v): if let s = v as? String, !s.isEmpty { answer = s }
                    case .failure(let e): answer = "{\"error\":\"\((e as NSError).code)\"}"
                    }
                    if answer != last { self.parent.model.trace("PROBE " + answer) }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { self.measure(web, with: probe, last: answer) }
                }
            }
        }
        #endif

        func send(_ message: [String: Any]) {
            var m = message
            m["v"] = 1
            guard let web, let data = try? JSONSerialization.data(withJSONObject: m),
                  let json = String(data: data, encoding: .utf8) else { return }
            web.evaluateJavaScript("window.__amReceive && window.__amReceive(\(json))", in: nil, in: SiteWebView.world) { _ in }
        }

        /// Escape from the app's key command or the web view's press: the page closes its open pop-up with it, if it
        /// has one (reader.js `__amEscape`); `done(true)` when the page used the key.
        func escape(_ done: @escaping (Bool) -> Void) {
            guard let web else { done(false); return }
            let model = parent.model
            web.evaluateJavaScript("window.__amEscape ? window.__amEscape() : false", in: nil, in: SiteWebView.world) { result in
                // WebKit calls back on the main thread.
                MainActor.assumeIsolated {
                    var used = false
                    if case .success(let v) = result { used = (v as? Bool) == true }
                    if used { model.trace("key escape closed the page's pop-up") }
                    done(used)
                }
            }
        }

        // MARK: Messages from reader.js; anything unknown or malformed is ignored.
        func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
            // A dry run's count, handed over by the page's hook and dropped: one line in the app's count trace.
            if message.name == VisitCounter.dryRunHandlerName {
                guard AppVisitCounter.mode == .dryRun, message.frameInfo.isMainFrame, let s = message.body as? String else { return }
                let page = message.frameInfo.request.url.map { SiteURL.relativePath($0) } ?? "?"
                let line = URL(string: s).flatMap(VisitCounter.count(from:))?.line ?? "not a count request: \(s.prefix(200))"
                parent.model.noteCount("count dropped (dry run) from /\(page): \(line)")
                return
            }
            guard message.frameInfo.isMainFrame, let body = message.body as? [String: Any],
                  body["v"] as? Int == 1, let type = body["type"] as? String else { return }
            if type != "place" && type != "restoredPosition" && type != "passing" && type != "layout" { parent.model.trace("bridge \(type)") }
            switch type {
            case "book":
                parent.onEvent(.book(body["open"] as? Bool == true))
            case "part":
                parent.onEvent(.part(body["open"] as? Bool == true))
            case "far":
                if let far = body["far"] as? Bool {
                    parent.onEvent(.far(far))
                    #if DEBUG
                    if far, TestSwitch.killWebOnce, TestSwitch.force("KILLFARDOWN") { killOnce() }
                    #endif
                }
            case "shareArticle":
                if let r = body["rect"] as? [Double], r.count == 4 { sharePage(CGRect(x: r[0], y: r[1], width: r[2], height: r[3])) }
            case "ready":
                isReady = true
                paintAsked = false
                #if DEBUG
                if DrawDiag.on, let web {
                    parent.model.trace("draw: at ready: " + DrawDiag.ui(web))
                    DrawDiag.probe(web, "ready", model: parent.model)
                }
                #endif
                // Asked at once (step 7c: the 0.3 s wait was for web fonts, and the bundled pages use none; the two frames
                // asked for come after this moment, so the answer still means the page as parsed has been drawn).
                // `-uiTestingOld DRAW` keeps the 0.3 s.
                DispatchQueue.main.asyncAfter(deadline: .now() + (TestSwitch.old("DRAW") ? 0.3 : 0)) { [weak self] in self?.askPainted() }
                let heads = (body["headings"] as? [[String: Any]] ?? []).compactMap { h -> (String, String, Int)? in
                    guard let id = h["id"] as? String, let t = h["text"] as? String else { return nil }
                    return (id, t, h["level"] as? Int ?? 2)
                }
                parent.onEvent(.ready(headings: heads.map { (id: $0.0, text: $0.1, level: $0.2) }))
                parent.model.trace(String(format: "text factor %.2f", parent.textFactor))
                send(["type": "env", "text": parent.textFactor, "textMax": parent.piece?.textCeiling ?? 1.35,
                      "insets": ["top": parent.insets.top, "bottom": parent.insets.bottom, "side": 0],
                      "reduceMotion": UIAccessibility.isReduceMotionEnabled,
                      "assistive": UIAccessibility.isVoiceOverRunning || UIAccessibility.isSwitchControlRunning,
                      "platform": "ios", "oldPlace": TestSwitch.old("S704")])
                installEnding()
                restore()
                #if DEBUG
                watchSteady()
                #endif
                // The page is shown 0.8 s after "ready" when its last picture is still on its way, before WebKit's
                // didFinish and its nudges: the essay could then stay white under the bars until a scroll (testers C-19
                // and A retest R2-a-09, "Can Artificial Minds Feel?" on the SE). Nudged as the cover lifts and after.
                seenDrawn = false
                nudgeIfBlank(after: [0.9, 1.4, 2.2, 3.5])
                // A jump asked for while the page was loading (review R-18).
                if let jump = parent.jump, jump.token != jumpToken {
                    jumpToken = jump.token
                    send(["type": "goto", "steps": [["kind": "heading", "id": jump.id]], "tint": true])
                }
                #if DEBUG
                // UI tests only: WebKit's page process killed once, 6 s after the page is ready, as iOS does to an app
                // in the background (review R-01). At 2 s the page went while the test still looked whether it had come.
                if TestSwitch.killWebOnce && !TestSwitch.force("KILLFARDOWN") { killOnce() }
                #endif
            case "restoredPosition", "passing":   // "passing": the chapter going by while the page moves
                guard let progress = body["progress"] as? Double, progress.isFinite else { return }
                if type == "passing" { parent.model.trace("contents passing \(body["headingId"] as? String ?? "none") at \(Date().timeIntervalSince1970)") }
                parent.onEvent(.restoredPosition(headingID: body["headingId"] as? String,
                                                 progress: min(1, max(0, progress))))
            case "place":
                guard let piece = parent.piece, let key = body["key"] as? String else { return }
                var place = ReadingPlace(url: SiteURL.key(piece.url), pageHash: piece.hash, key: key,
                                         path: body["path"] as? [Int] ?? [], quote: body["quote"] as? String ?? "",
                                         headingID: body["headingId"] as? String,
                                         fraction: body["fraction"] as? Double ?? 0, progress: body["progress"] as? Double ?? 0,
                                         inBack: body["inBack"] as? Bool ?? false, savedAt: Date(),
                                         canonFilter: body["canonFilter"] as? String)
                place.atEnd = body["atEnd"] as? Bool
                place.anchorID = body["anchor"] as? String
                place.anchorFraction = body["anchorFraction"] as? Double
                if let b = body["canonBook"] as? [String: Any],
                   let id = b["id"] as? String, let title = b["title"] as? String,
                   let block = b["block"] as? String, let fraction = b["fraction"] as? Double,
                   let progress = b["progress"] as? Double {
                    place.canonBook = CanonBookPlace(id: id, title: title, block: block,
                                                    fraction: fraction, progress: progress)
                }
                lastPlace = place
                parent.onEvent(.place(place))
            case "bars":
                // Bars never hide while VoiceOver, Voice Control or Switch Control runs.
                if UIAccessibility.isVoiceOverRunning || UIAccessibility.isSwitchControlRunning { return }
                // The page's own rule (reader.js moveBar); a pop-up that opens on the page also asks for the bar, since it
                // stops the page from scrolling (tester C-23).
                if let up = body["up"] as? Bool { parent.onEvent(.bars(up: up)) }
            case "note":
                let note = SourceNote(items: body["items"] as? [String] ?? [],
                                      links: body["links"] as? [[String: String]] ?? [])
                parent.onEvent(.note(note))
            case "head":
                func rect(_ v: Any?) -> CGRect? {
                    guard let a = v as? [Double], a.count == 4 else { return nil }
                    return CGRect(x: a[0], y: a[1], width: a[2], height: a[3])
                }
                if let lines = body["lines"] as? [Double], !lines.isEmpty {
                    parent.model.trace("page title lines: " + lines.map { String(format: "%.1f", $0) }.joined(separator: ", "))
                }
                if let t = body["top"] as? Double {
                    let y = web?.convert(CGPoint.zero, to: nil).y ?? -1
                    parent.model.trace("head: page top \(Int(t)), scroll \(Int(body["sy"] as? Double ?? 0)), web view at \(Int(y))")
                }
                // A head measured before the bars' inset reached the page (the Duo: top 0, then 24) is not the page's
                // final place: wait for the one reader.js sends once the inset is in (sitting 10).
                if let t = body["top"] as? Double, abs(t - Double(parent.insets.top)) > 0.5, !insetsResent {
                    insetsResent = true
                    parent.model.trace("head skipped: page top \(Int(t)), bar \(Int(parent.insets.top))")
                    if sentTop != parent.insets.top || abs(Double(sentTop) - t) > 0.5 {
                        sentTop = parent.insets.top
                        send(["type": "insets", "top": parent.insets.top, "bottom": parent.insets.bottom, "side": 0])
                    }
                    return
                }
                parent.onEvent(.head(title: rect(body["title"]), picture: rect(body["picture"])))
            case "picture":
                if let s = body["src"] as? String, let u = URL(string: s) { parent.onEvent(.picture(src: u)) }
            case "selection":
                if let q = body["quote"] as? String { parent.onEvent(.selection(quote: String(q.prefix(300)), fragment: body["fragment"] as? String ?? "")) }
            case "key":
                // Escape or Command-[ the page received while it held the keys (B-19): the app's key commands missed it.
                if body["key"] as? String == "escape", let web, !KeyCatcher.KeyView.closesWhatStandsOver(web) { parent.onKey?("escape") }
            default:
                break
            }
        }

        func restore() {
            if ended {
                // Back where the reader was, also when the page had been opened at a line or a chapter, or at its top.
                if let piece = parent.piece, let place = lastPlace { return putBack(place, of: piece) }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { [weak self] in self?.parent.onEvent(.restored) }
            }
            // About and Privacy have no piece, but a search landing on them is found as on any page (review R-11).
            if let f = parent.fragment, let r = f.range(of: ":~:text=") {
                // The website's text link: "[prefix-,]start[,end][,-suffix]", each part percent-encoded (search.js
                // rule 11). The words to find are the start; an element id before ":~:" is not needed.
                // The prefix stays: it is what tells "On that measure the toddler" from the first "toddler" on the page
                // (run 48716814620 landed on the first one).
                // Only the first directive: "A&text=B" holds two (6a's headings, sweep D-F03).
                let first = f[r.upperBound...].split(separator: "&", maxSplits: 1).first.map(String.init) ?? ""
                let parts = first.split(separator: ",").map(String.init)
                let prefix = parts.first { $0.hasSuffix("-") }.map { String($0.dropLast()) } ?? ""
                let start = parts.first { !$0.hasSuffix("-") && !$0.hasPrefix("-") } ?? ""
                // Decoded until it stops changing (at most twice): a link may arrive encoded once or twice.
                func decoded(_ x: String) -> String {
                    var v = x
                    for _ in 0..<2 { guard let d = v.removingPercentEncoding, d != v else { break }; v = d }
                    return v
                }
                let text = [prefix, start].filter { !$0.isEmpty }.map(decoded).joined(separator: " ")
                let words = text.split(separator: " ").map(String.init)
                let prefixCount = prefix.isEmpty ? 0 : decoded(prefix).split(separator: " ").count
                // An element id before ":~:" is the block the words are in, and where to land without them.
                let within = String(f[..<r.lowerBound]).trimmingCharacters(in: CharacterSet(charactersIn: "#"))
                parent.model.trace("find \(words.count) words\(within.isEmpty ? "" : " in #" + within)")
                send(["type": "find", "words": words, "prefix": prefixCount, "within": within])
                return
            }
            if let f = parent.fragment, !f.isEmpty {
                // A chapter's address (…#ch2): the reader lands at that heading as Contents does, and again as the page
                // settles (pictures arriving above it move it down), unless the reader has moved the page. WebKit's own
                // jump to the anchor came before the page's layout settled and was lost (blind C retest R2-C-10: the
                // top of the essay, or the end of chapter 1).
                let id = f.removingPercentEncoding ?? f
                parent.model.trace("chapter \(id)")
                let steps: [[String: Any]] = [["kind": "heading", "id": id]]
                // The reader asked for this chapter: where it lands is a place to keep (reader.js keeps only the reader's own).
                send(["type": "goto", "steps": steps, "chosen": true])
                for ms in [60, 200, 500, 1000, 1800, 3000] {
                    DispatchQueue.main.asyncAfter(deadline: .now() + .milliseconds(ms)) { [weak self] in
                        self?.send(["type": "goto", "steps": steps, "unlessMoved": true])
                    }
                }
                return
            }
            guard let piece = parent.piece, parent.fragment == nil, !parent.atTop, let place = parent.model.places.place(for: piece.url) else {
                parent.model.trace("restore: none (\(parent.piece == nil ? "no piece" : parent.atTop ? "at top" : "no place kept"))")
                return
            }
            putBack(place, of: piece)
        }

        private func putBack(_ place: ReadingPlace, of piece: Piece) {
            parent.model.trace(String(format: "restore: place %.3f '%@'", place.progress, String(place.quote.prefix(24))))
            let steps: [[String: Any]] = RestoreStep.messages(for: place, currentPageHash: piece.hash)
            // Only a saved place restores its filter. Layout retries must respect newer choices.
            var initial: [String: Any] = ["type": "goto", "steps": steps, "restore": true]
            if let filter = place.canonFilter { initial["canonFilter"] = filter }
            if let book = place.canonBook {
                initial["canonBook"] = ["id": book.id, "title": book.title, "block": book.block,
                                        "fraction": book.fraction, "progress": book.progress] as [String: Any]
            }
            send(initial)
            for ms in RestoreStep.reapplyAfterMilliseconds {
                DispatchQueue.main.asyncAfter(deadline: .now() + .milliseconds(ms)) { [weak self] in
                    self?.send(["type": "goto", "steps": steps, "restore": true, "unlessMoved": true])
                }
            }
            // After the last time it is put back: WebKit drawn where the place is, then the reader may lift its cover
            // (step 7, S7-firstrun-05).
            let last = RestoreStep.reapplyAfterMilliseconds.max() ?? 0
            DispatchQueue.main.asyncAfter(deadline: .now() + .milliseconds(last + 60)) { [weak self] in self?.nudge(after: [0]) }
            DispatchQueue.main.asyncAfter(deadline: .now() + .milliseconds(last + 200)) { [weak self] in
                guard let self else { return }
                self.parent.model.trace("restore settled")
                #if DEBUG
                self.steady?.settled()
                #endif
                self.parent.onEvent(.restored)
            }
        }

        // MARK: Links: one table for every navigation, new windows included (technical design, section 5).
        func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction) async -> WKNavigationActionPolicy {
            #if AM_ISOLATED_REGRESSION
            guard let scheme = action.request.url?.scheme?.lowercased(),
                  [SiteURL.scheme, "about", "data", "blob"].contains(scheme) else { return .cancel }
            #endif
            guard let url = action.request.url else { return .cancel }
            if action.targetFrame?.isMainFrame == true, let asked = request?.url, url.host == asked.host, url.path == asked.path {
                loadStarted()
            }
            parent.model.trace("decide \(action.navigationType.rawValue) main=\(action.targetFrame?.isMainFrame ?? false) \(url.absoluteString.prefix(120))")
            // The first load, the page's own sub-frames, and a reload of the page (after WebKit's process died: review
            // R-01; was routed as a link, cancelled, and a second copy of the page pushed) load normally.
            if action.navigationType == .other || action.navigationType == .reload || action.navigationType == .backForward
                || action.targetFrame?.isMainFrame == false {
                return SiteURL.isOwn(url) || url.scheme == "about" ? .allow : .cancel
            }
            guard let router = parent.model.router else { return .cancel }
            let route = router.route(url, current: parent.piece)
            if case .samePage(let f) = route {
                // The page itself with no place in it: nothing to do, not a reload (review R-16).
                return f.isEmpty && !url.absoluteString.contains("#") ? .cancel : .allow
            }
            // A page for the reader: its spare web view wakes now, while the screen that asked goes away (F19).
            switch route {
            case .reader, .sitePage: SiteWebView.wakeSpare(true, model: parent.model)
            default: break
            }
            parent.onEvent(.navigate(route))
            return .cancel
        }

        func webView(_ webView: WKWebView, createWebViewWith configuration: WKWebViewConfiguration,
                     for action: WKNavigationAction, windowFeatures: WKWindowFeatures) -> WKWebView? {
            if let url = action.request.url, let router = parent.model.router {
                parent.onEvent(.navigate(router.route(url, current: parent.piece)))
            }
            return nil
        }

        /// An experiment has no bridge, so no "ready": once the page is parsed and has text, it counts as loaded, rather
        /// than waiting for its last picture (testers A14, B-23, C-02).
        func webView(_ webView: WKWebView, didCommit navigation: WKNavigation!) {
            parent.model.trace("commit")
            parent.onEvent(.arrived)
            guard !parent.bridge else { return }
            experimentReady = false
            sentFactor = 0
            func poll(_ n: Int) {
                webView.evaluateJavaScript("document.readyState !== 'loading' && !!document.body && document.body.innerText.length > 40") { [weak self] r, _ in
                    guard let self else { return }
                    if (r as? Bool) == true {
                        self.resizeExperiment(in: webView, ready: true)
                        self.parent.model.trace("text there"); self.parent.onEvent(.loaded)
                        // Two of the page's frames later it is drawn: the experiment's cover can go (S7-firstrun-02).
                        let fragment = self.parent.fragment ?? ""
                        let landing = fragment.isEmpty ? "" : SiteWebView.experimentLanding
                        let frames = "await new Promise(r => requestAnimationFrame(r));"
                        webView.callAsyncJavaScript(frames + landing + frames + "return true;",
                                                    arguments: ["fragment": fragment], in: nil, in: .defaultClient) { [weak self] _ in
                            MainActor.assumeIsolated {
                                guard let self, !self.gone else { return }
                                self.parent.model.trace("painted")
                                self.parent.onEvent(.painted)
                            }
                        }
                    }
                    else if n < 160 { DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { poll(n + 1) } }
                }
            }
            poll(0)
        }

        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            parent.model.trace("didFinish")
            resizeExperiment(in: webView, ready: true)
            reloads = 0   // counted per crash in a row, not for the web view's whole life (review R-01)
            if AppModel.tracing {
                let model = parent.model
                let probe = "[location.href, document.readyState, document.body ? document.body.innerText.length : -1, document.documentElement.outerHTML.length, document.body ? getComputedStyle(document.body).opacity + '/' + getComputedStyle(document.body).visibility : '-', innerWidth + 'x' + innerHeight, 'no_onload: ' + !!(window.goatcounter && window.goatcounter.no_onload), 'counter: ' + typeof (window.goatcounter && window.goatcounter.count), 'referrer: ' + ((window.goatcounter && window.goatcounter.referrer) || '-')].join(' | ')"
                webView.evaluateJavaScript(probe, in: nil, in: .page) { result in
                    let line: String
                    switch result {
                    case .success(let v): line = "finished: \(v)"
                    case .failure(let e): line = "finished, probe failed: \(e)"
                    }
                    // WebKit calls back on the main thread.
                    MainActor.assumeIsolated { model.trace(line) }
                }
            }
            #if DEBUG
            if DrawDiag.on && parent.bridge { parent.model.trace("draw: at didFinish: " + DrawDiag.ui(webView)) }
            // UI tests only: a test hands in a script that measures the page, and reads its answer in the trace.
            if !parent.bridge { watchSteady() }
            if !parent.bridge, TestSwitch.killWebOnce, TestSwitch.force("KILLEXPERIMENT") { killOnce() }
            if TestSwitch.uiTesting, let probe = ProcessInfo.processInfo.environment["AM_PROBE"] { measure(webView, with: probe) }
            #endif
            parent.onEvent(.loaded)
            // A page loaded while its view was barely visible can stay unpainted until it scrolls (testers A14, C-19:
            // a blank page, its buttons in place): nudge WebKit to draw, twice.
            nudgeIfBlank(after: [0.3, 1.2])
        }

        /// Set once this load's page was seen drawn: the checks after a load end there.
        private var seenDrawn = false

        /// WebKit asked to draw, at these times, a page that is on the screen and blank (testers A14, C-19, R2-a-09, B-03).
        /// A page that is drawn is never touched: the one-point push of nudge(after:) ran six times in the first four
        /// seconds of every page, and the owner saw About move up and down as it opened (build 11, 22 December 2026).
        /// After a jump each half of the page is looked at, since the part that comes in late can be one of them.
        /// `-uiTestingOld NUDGE` pushes every time, as before.
        func nudgeIfBlank(after delays: [Double], jump: Bool = false) {
            for delay in delays {
                DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                    guard let self, !self.gone, let web = self.web, web.window != nil, jump || !self.seenDrawn else { return }
                    if !TestSwitch.old("NUDGE") {
                        guard self.looksBlank(web, halves: jump) else {
                            if !jump { self.seenDrawn = true }
                            return
                        }
                        self.parent.model.trace("nudge: the page is blank")
                    }
                    self.nudge(after: [0])
                }
            }
        }

        /// The page's part of the screen, under the bar, is one flat colour: nothing of it is drawn. Read from what is on
        /// the screen now, at a quarter of its size. The right edge, where the scroll bar stands, is left out.
        private func looksBlank(_ web: WKWebView, halves: Bool) -> Bool {
            let small = CGSize(width: (web.bounds.width / 4).rounded(), height: (web.bounds.height / 4).rounded())
            let top = Int((parent.insets.top / 4).rounded(.up)) + 2, right = Int(small.width) - 4
            guard right > 8, Int(small.height) - top > 16 else { return false }
            let format = UIGraphicsImageRendererFormat()
            format.scale = 1
            format.opaque = true
            let image = UIGraphicsImageRenderer(size: small, format: format).image { context in
                UIColor.white.setFill()
                context.fill(CGRect(origin: .zero, size: small))
                web.drawHierarchy(in: CGRect(origin: .zero, size: small), afterScreenUpdates: false)
            }
            guard let cg = image.cgImage, let space = CGColorSpace(name: CGColorSpace.sRGB) else { return true }
            let w = cg.width, h = cg.height
            var pixels = [UInt8](repeating: 0, count: w * h * 4)
            let read = pixels.withUnsafeMutableBytes { p -> Bool in
                guard let c = CGContext(data: p.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                                        space: space, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return false }
                c.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
                return true
            }
            guard read else { return true }
            func flat(_ rows: Range<Int>) -> Bool {
                let first = rows.lowerBound * w * 4
                for y in rows {
                    for x in 0..<min(right, w) {
                        let i = (y * w + x) * 4
                        for c in 0..<3 where abs(Int(pixels[i + c]) - Int(pixels[first + c])) > 6 { return false }
                    }
                }
                return true
            }
            let middle = (top + h) / 2
            return halves ? flat(top..<middle) || flat(middle..<h) : flat(top..<h)
        }

        /// Moves the page by one point, and back on the next frame, which makes WebKit work out what is in view and
        /// draw it: a move and its undo in the same turn of the run loop could cancel out before WebKit saw either
        /// (R2-a-09: a white page until the reader scrolled). A scroll the reader is making is left alone. A reader sees
        /// the move, so it is only for a page behind the reader's cover, or a blank one (nudgeIfBlank).
        func nudge(after delays: [Double]) {
            for delay in delays {
                DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak web = self.web, weak self] in
                    #if DEBUG
                    if DrawDiag.on, let web, web.window == nil { self?.parent.model.trace("draw: nudge skipped, no window") }
                    #endif
                    guard let web, web.window != nil else { return }
                    let sv = web.scrollView
                    guard !sv.isDragging, !sv.isDecelerating, !sv.isTracking else { return }
                    let o = sv.contentOffset
                    let maxY = max(0, sv.contentSize.height - sv.bounds.height + sv.adjustedContentInset.bottom)
                    let dy: CGFloat = o.y + 1 <= maxY ? 1 : -1
                    sv.setContentOffset(CGPoint(x: o.x, y: o.y + dy), animated: false)
                    web.setNeedsLayout()
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { [weak web] in
                        guard let sv = web?.scrollView, !sv.isDragging, !sv.isDecelerating, !sv.isTracking else { return }
                        if abs(sv.contentOffset.y - (o.y + dy)) < 0.5 { sv.setContentOffset(o, animated: false) }
                    }
                }
            }
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            parent.model.trace("didFail: \(error)")
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            parent.model.trace("didFailProvisional: \(error)")
            parent.onEvent(.failed(error))
        }

        /// WebKit's page process died: reload and restore the place, twice at most.
        func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
            parent.model.trace("page process ended; reload \(reloads + 1)")
            isReady = false
            insetsResent = false
            seenDrawn = false      // the page loaded again gets the blank check too
            // Three in a row: the screen starts again with its cover (the reader) or "This did not load." (an
            // experiment), never a white page (review R-01).
            guard reloads < 2 else { parent.onEvent(.processGone); return }
            reloads += 1
            ended = true
            parent.onEvent(.processEnded)
            webView.reload()
        }
    }
}


/// A web view that answers Escape, Command-[ and Page Down/Up itself, so they work after a tap on the page has made
/// WebKit's own view the first responder (B-19). Space and the arrows are WebKit's own scrolling there.
final class KeyedWebView: WKWebView {
    var onKey: ((String) -> Void)?
    var onSafeArea: (() -> Void)?

    override func safeAreaInsetsDidChange() {
        super.safeAreaInsetsDidChange()
        onSafeArea?()
    }

    override var keyCommands: [UIKeyCommand]? {
        guard onKey != nil else { return super.keyCommands }
        func c(_ input: String, _ name: String, _ flags: UIKeyModifierFlags = []) -> UIKeyCommand {
            let k = UIKeyCommand(title: "", action: #selector(keyPressed(_:)), input: input, modifierFlags: flags, propertyList: name)
            k.wantsPriorityOverSystemBehavior = true
            return k
        }
        return (super.keyCommands ?? []) + [
            c(UIKeyCommand.inputEscape, "escape"),
            c("[", "escape", .command),
            c(UIKeyCommand.inputPageDown, "pageDown"),
            c(UIKeyCommand.inputPageUp, "pageUp"),
        ]
    }

    @objc private func keyPressed(_ k: UIKeyCommand) {
        #if DEBUG
        KeyCatcher.KeyView.report?("key \(k.propertyList as? String ?? "?") handled by the web view's key command")
        #endif
        if let name = k.propertyList as? String { onKey?(name) }
    }

    /// An Escape press that WebKit's own view passed on unanswered (a key the simulator synthesizes matches no key
    /// command, as KeyCatcher found): the same as the key command. The page's own "key" message may also come for it;
    /// the reader takes one Escape per 0.4 s.
    override func pressesBegan(_ presses: Set<UIPress>, with event: UIPressesEvent?) {
        #if DEBUG
        for p in presses { if let k = p.key { KeyCatcher.KeyView.report?("key arrived at the web view: code \(k.keyCode.rawValue) modifiers \(k.modifierFlags.rawValue)") } }
        #endif
        if onKey != nil, let key = presses.first?.key {
            let mods = key.modifierFlags.intersection([.command, .alternate, .control])
            if (key.keyCode == .keyboardEscape && mods.isEmpty) || (key.keyCode == .keyboardOpenBracket && mods == .command) {
                #if DEBUG
                KeyCatcher.KeyView.report?("key escape handled from the web view's press")
                #endif
                onKey?("escape")
                return
            }
        }
        super.pressesBegan(presses, with: event)
    }
}
