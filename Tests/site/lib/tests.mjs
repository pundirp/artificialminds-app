// The list of tests. What each is for stands in Tests/tree/site/; here a test says which pages it opens and where.
//   test('site-name', { pages, on, also, later, limit }, async (t) => { ... })
//   pages   file names, or a function of the site
//   on      the browsers and widths that can show its faults, never a grid: 'chromium 1280' is Chrome's engine as a computer,
//           'webkit 375' Safari's as a phone
//   also    more tests that the same visit answers for
//   must    the pages where a test of the visit must find something, for tests that rightly find nothing on others:
//           { 'site-cards': ['index.html', 'about/about.html at 375'] }. So a new page is no fault. A test that is not named here must find
//           something on every page
//   later   not before a publish: the run on GitHub makes it, within the hour after
export const tests = [];
export const PHONE = 'webkit 375', COMPUTER = 'chromium 1280';
export function test(id, options, run) { tests.push({ id, on: [COMPUTER], also: [], must: {}, ...options, run }); }
export const pagesOf = (t, site) => typeof t.pages === 'function' ? t.pages(site) : t.pages.filter((p) => site.pages.includes(p));
