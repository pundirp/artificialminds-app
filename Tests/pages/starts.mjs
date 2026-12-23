// Starts WebKit once and lets it lay out one word. install.py asks this before any test: a library that is missing shows here.
import { launch } from './lib/harness.mjs';

const browser = await launch();
const page = await browser.newPage();
await page.setContent('<p style="display:inline-block">word</p>');
const wide = await page.evaluate(() => document.querySelector('p').getBoundingClientRect().width);
await browser.close();
if (!(wide > 0)) { console.log('WebKit started and laid out nothing'); process.exit(1); }
console.log(`WebKit ${browser.version()} starts`);
