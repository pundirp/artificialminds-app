// What the app adds to a page, read at run time from the app's own files:
//   Contract/reader.js and Contract/reader.css as they are, and the parts that live in App/Reader/SiteWebView.swift.
// Swift parts are found by the name they are declared under. A name that is gone, a value of another shape, or a new
// script in installScripts stops the run with a message: a page measured without the app's layer proves nothing.
import fs from 'node:fs';
import path from 'node:path';

const FILE = 'App/Reader/SiteWebView.swift';
const stop = (what, why) => {
  throw new Error(`${FILE}: ${what}: ${why}. The page tests read this part of the app at run time. `
    + 'If it moved or was renamed, bring Tests/pages/lib/app-layer.mjs into step with it.');
};

// One Swift string literal that starts at s[i] (after spaces): its value and where it ends.
function literal(s, i, what) {
  const hashes = /^#*/.exec(s.slice(i, i + 4))[0].length, raw = '#'.repeat(hashes);
  i += hashes;
  const unescape = (text) => text.replace(new RegExp('\\\\' + raw + '(u\\{[0-9a-fA-F]+\\}|[\\s\\S])', 'g'), (all, c) => {
    if (c[0] === 'u') return String.fromCodePoint(parseInt(c.slice(2, -1), 16));
    if (c === '(') stop(what, 'a value is worked into the text with \\( )');
    const known = { n: '\n', t: '\t', r: '\r', 0: '\0', '"': '"', "'": "'", '\\': '\\', '\n': '' };
    if (!(c in known)) stop(what, 'an unknown escape \\' + c);
    return known[c];
  });
  if (s.startsWith('"""', i)) {
    const from = s.indexOf('\n', i) + 1, close = '"""' + raw, to = s.indexOf(close, from);
    if (!from || to < 0) stop(what, 'its text has no end');
    const lineStart = s.lastIndexOf('\n', to) + 1, indent = s.slice(lineStart, to);
    if (indent.trim()) stop(what, 'its closing marks do not stand on a line of their own');
    const lines = s.slice(from, Math.max(from, lineStart - 1)).split('\n')
      .map((l) => (l.startsWith(indent) ? l.slice(indent.length) : l.trimStart()));
    return { value: unescape(lines.join('\n')), end: to + close.length };
  }
  if (s[i] !== '"') stop(what, 'a text was expected and something else stands there');
  let j = i + 1;
  while (s[j] !== '"' || !s.startsWith('"' + raw, j)) {
    if (j >= s.length || s[j] === '\n') stop(what, 'its text has no end');
    j += s[j] === '\\' ? 2 : 1;
  }
  return { value: unescape(s.slice(i + 1, j)), end: j + 1 + hashes };
}

// Spaces and comments between two parts of a sum.
function skipGap(s, i) {
  for (;;) {
    const m = /^(?:\s+|\/\/[^\n]*\n|\/\*[\s\S]*?\*\/)/.exec(s.slice(i, i + 4000));
    if (!m) return i;
    i += m[0].length;
  }
}

function only(s, marker, what) {
  const at = s.indexOf(marker);
  if (at < 0) stop(what, `"${marker}" is gone`);
  if (s.indexOf(marker, at + 1) >= 0) stop(what, `"${marker}" stands there twice`);
  return at + marker.length;
}

const named = (s, declaration) => literal(s, skipGap(s, only(s, declaration + ' =', declaration)), declaration).value;

function between(text, from, to, file) {
  const a = text.indexOf(from), b = text.indexOf(to);
  if (a < 0 || b < a) throw new Error(`${file}: the marks ${from} and ${to} are gone. The app itself reads tidyTop between them.`);
  return text.slice(a + from.length, b);
}

export function appLayer(root) {
  const read = (p) => fs.readFileSync(path.join(root, p), 'utf8');
  const swift = read(FILE), readerJS = read('Contract/reader.js'), readerCSS = read('Contract/reader.css');
  const install = swift.slice(only(swift, 'private func installScripts(', 'installScripts'), only(swift, 'func makeCoordinator()', 'installScripts'));
  const flat = install.replace(/\s+/g, '');
  const holds = (code, what) => { if (!flat.includes(code.replace(/\s+/g, ''))) stop('installScripts', `the app no longer puts ${what} together the way this test does (looked for: ${code})`); };
  // Every script the app adds is known here: two for an essay besides reader.js, two for an experiment, and the visit
  // counter's own, which changes nothing a reader sees.
  const added = (flat.match(/addUserScript\(/g) || []).length;
  if (added !== 6) stop('installScripts', `${added} scripts are added to a page and this test knows 6`);

  let essay, experiment;
  return {
    get essay() {
      if (essay) return essay;
      holds('Self.jsString(Self.chromeCSS + css)', "an essay's style");
      holds('WKUserScript(source: Self.chromeJS, injectionTime: .atDocumentEnd', "an essay's last script");
      return (essay = { start: readerJS, style: named(swift, 'static let chromeCSS') + readerCSS, end: named(swift, 'static let chromeJS') });
    },
    get experiment() {
      if (experiment) return experiment;
      holds('Self.jsString(css + " .am-belongs { margin-bottom: .9em !important; }")', "an experiment's style");
      holds('Self.experimentType + "(\\(min(textFactor, 1.35)));"', "an experiment's text size");
      holds('"(function(){" + fn + "\\ntidyTop();" + size + reveal + touchGrips + "})();"', "an experiment's script");
      // let css = Self.experimentLayout + "..." + "...": a sum of plain texts, with comments between them.
      let css = named(swift, 'private static let experimentLayout'), i = only(install, 'let css = Self.experimentLayout', "an experiment's style");
      for (i = skipGap(install, i); install[i] === '+'; i = skipGap(install, i)) {
        const part = literal(install, skipGap(install, i + 1), "an experiment's style");
        css += part.value;
        i = part.end;
      }
      if (!/^let\b/.test(install.slice(i, i + 4))) stop("an experiment's style", 'the sum of texts ends in something this test cannot read');
      const type = named(swift, 'private static let experimentType'), rest = named(install, 'let reveal') + named(install, 'let touchGrips');
      const tidy = between(readerJS, '/* am-top-begin */', '/* am-top-end */', 'Contract/reader.js');
      return (experiment = {
        style: css + ' .am-belongs { margin-bottom: .9em !important; }',
        end: (factor) => `(function(){${tidy}\ntidyTop();${type}(${Math.min(factor, 1.35)});${rest}})();`,
      });
    },
    // The rows at an essay's end: which two essays follow which (installEnding).
    get next() {
      const from = only(swift, 'let pairs: [String: [String]] = [', 'installEnding'), block = swift.slice(from, swift.indexOf('\n            ]', from));
      const rows = [...block.matchAll(/"([^"]+)":\s*\["([^"]+)",\s*"([^"]+)"\]/g)];
      if (rows.length < 2) stop('installEnding', 'the table of what to read next cannot be read');
      return Object.fromEntries(rows.map(([, a, b, c]) => [a, [b, c]]));
    },
    // The sizes Settings offers.
    get sizes() {
      const file = 'AMCore/Sources/AMCore/Place/ReadingSize.swift', m = /static let offered = \[([\d., ]+)\]/.exec(read(file));
      const list = m ? m[1].split(',').map(Number) : [];
      if (list.length < 2 || list.some((n) => !(n >= 1 && n <= 2))) throw new Error(`${file}: "static let offered = [...]" cannot be read. The text size check takes its sizes from it.`);
      return list;
    },
  };
}
