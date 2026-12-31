// The list of tests. What each is for stands in Tests/tree/site/; here a test says which pages it opens and where.
//   test('site-name', { pages, on, also, later, limit }, async (t) => { ... })
//   pages   file names, or a function of the site
//   on      the browsers and widths that can show its faults, never a grid: 'chromium 1280' is Chrome's engine as a computer,
//           'webkit 375' Safari's as a phone
//   also    more tests that the same visit answers for
//   none    pages where a test of the visit rightly finds nothing to look at: { 'site-cards': ['privacy/privacy.html'] }. On every other
//           page a visit that looked at nothing is a fault. Where it is so in one window alone, the name ends in ' at 375'
//   later   not before a publish: the run on GitHub makes it, within the hour after
export const tests = [];
export const PHONE = 'webkit 375', COMPUTER = 'chromium 1280';
export function test(id, options, run) { tests.push({ id, on: [COMPUTER], also: [], none: {}, ...options, run }); }
export const pagesOf = (t, site) => typeof t.pages === 'function' ? t.pages(site) : t.pages.filter((p) => site.pages.includes(p));
