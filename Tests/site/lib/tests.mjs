// The list of tests. A test says which pages it opens; the runner opens them at every width and in every browser.
//   test('site-name', { pages, covers, widths, also }, async (t) => { ... })
//   pages   file names, a pattern, or a function of the site
//   covers  a selector of the controls this test presses; a control on a page that no test covers is a fault
//   also    more rows of the register that the same visit answers for
export const tests = [];
export function test(id, options, run) { tests.push({ id, widths: [375, 768, 1280], covers: [], also: [], engines: null, ...options, run }); }
export function pagesOf(t, site) {
  const p = typeof t.pages === 'function' ? t.pages(site) : t.pages instanceof RegExp ? site.pages.filter((x) => t.pages.test(x)) : t.pages;
  return p;
}
