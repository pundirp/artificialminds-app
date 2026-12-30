// node tools/test-experiment-landing.js from the repository root.
// Exercise the isolated-world function with measured text ranges, without a web view.
const fs = require('node:fs');
const source = fs.readFileSync('App/Reader/SiteWebView.swift', 'utf8');
const body = source.split('private static let experimentLanding = #"""')[1].split('"""#')[0];
const run = new Function('fragment', 'document', 'window', 'NodeFilter', 'getComputedStyle', 'innerHeight', body);
const movie = JSON.parse(fs.readFileSync('Starter/search-index.json', 'utf8')).pieces.find(p => p.id === 'c09-stitched-movie');
const line = movie.s.map(s => s[0]).sort((a, b) => b.length - a.length)[0], begins = line.split(' ').slice(0, 2).join(' ');

function test(fragment, expected, options = {}) {
    let y = 0;
    function box(top) { return {getClientRects: () => [{top}]}; }
    const section = box(900);
    const intro = box(100);
    function text(data, block, top, visibility = 'visible') {
        const parentElement = { ...box(top), visibility,
            closest: selector => selector.startsWith('script') ? null : block };
        return {data, parentElement, top};
    }
    const content = [
        text('Distant words.', intro, 110),
        text(line, section, 940, 'hidden'),
        text('Human eyes do not glide.\n   ' + line, section, 1100),
        text('A sentence with ', section, 1300),
        text('inline', section, 1310),
        text(' ', section, 1310),
        text('emphasis.', section, 1320),
        text('Eye’s motion.', section, 1400),
        text('Other motion. Eye’s motion.', section, 1500)
    ];
    const document = {
        body: {},
        getElementById: id => id === 'sec-3' ? section : null,
        createTreeWalker(root) {
            const rows = content.filter(n => root === document.body || n.parentElement.closest('p') === root);
            return {nextNode: () => rows.shift()};
        },
        createRange() {
            let node, offset;
            return {
                selectNodeContents(n) { node = n; },
                setStart(n, index) { node = n; offset = index; },
                getClientRects() {
                    if (offset !== undefined && options.start && !node.data.slice(offset).startsWith(options.start)) {
                        throw Error('Wrong start for ' + fragment + ': ' + node.data.slice(offset));
                    }
                    return [{top: node.top}];
                }
            };
        }
    };
    const window = {scrollBy: ({top}) => { y += top; }};
    run(fragment, document, window, {SHOW_TEXT: 4}, el => el, 800);
    if (y !== expected) throw Error(fragment + ' landed at ' + y + ', expected ' + expected);
}

test('sec-3:~:text=' + encodeURIComponent(line), 1020, {start: begins});
test('sec-3', 820);
test('sec-3:~:text=missing', 820);
test(':~:text=Distant%20words', 30);
test('missing:~:text=inline%20emphasis', 1230, {start: 'inline'});
test('sec-3:~:text=Eye%27s%20motion', 1320);
test('sec-3:~:text=Other%20motion.-,Eye%27s%20motion', 1420, {start: 'Eye’s'});
test('sec-3:~:text=%ZZ', 820);
test('missing', 0);
test('', 0);
console.log('10 experiment landing checks passed');
