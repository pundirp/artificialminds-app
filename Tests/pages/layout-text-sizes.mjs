// Every page of the bundle opened afresh at every text size Settings offers (AMCore's ReadingSize), at two phone widths
// and one tablet width. The same measurements as layout-widths, and no label in a drawing may grow with the text.
import { layout } from './lib/layout.mjs';

const windows = [
  { name: 'iPhone SE', width: 375, height: 667, top: 68, bottom: 16 },
  { name: 'iPhone Pro', width: 402, height: 874, top: 110, bottom: 50 },
  { name: 'iPad 13-inch beside Contents', width: 725, height: 1376, top: 80, bottom: 36 },
];
export const run = (options) => layout('layout-text-sizes', { windows, live: false }, options);
