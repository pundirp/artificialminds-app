// Every page of the bundle at six window sizes, at its own text size and at the largest one Settings offers: nothing
// wider than the window, no word cut, none printed over another, none broken inside a figure, table or button.
import { layout } from './lib/layout.mjs';

// The six windows of tools/reader-fit.cjs: the part of the screen left for a page. top and bottom: what the app's bar
// and the home indicator cover of an essay.
const windows = [
  { name: 'iPhone SE, zoomed display', width: 320, height: 460, top: 74, bottom: 16 },
  { name: 'iPhone SE', width: 375, height: 560, top: 68, bottom: 16 },
  { name: 'iPhone Pro Max', width: 440, height: 820, top: 116, bottom: 50 },
  { name: 'iPhone on its side', width: 740, height: 340, top: 44, bottom: 37 },
  { name: 'iPad 11-inch upright', width: 834, height: 1050, top: 86, bottom: 36 },
  { name: 'iPad 11-inch on its side', width: 1194, height: 740, top: 86, bottom: 36 },
];
export const run = (options) => layout('layout-widths', { windows, live: true }, options);
