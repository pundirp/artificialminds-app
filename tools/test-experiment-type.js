// Run with node tools/test-experiment-type.js. Uses the actual isolated script, no network.
'use strict';
const path = require('node:path');
const fs = require('node:fs');
const source = fs.readFileSync(path.join(__dirname, '../App/Reader/SiteWebView.swift'), 'utf8');
function check(value, reason) {
  if (!value) throw new Error(reason);
}
const script = source.match(/private static let experimentType = """\n([\s\S]*?)\n    """/);
check(script && source.includes('coordinator.resizeExperiment(in: web)'), 'missing live sizing');
check(source.includes('html[data-am-large] .choices'), 'choice wrapping must be reversible');
const install = new Function('document', 'window', 'getComputedStyle', 'Event', 'return ' + script[1]);
for (const initial of [1, 1.35, .85]) {
  const root = {
    // The app's script takes the size away with removeProperty, as a real page allows.
    style: {
      removeProperty(name) {
        check(name === 'font-size', 'unexpected property');
        this.fontSize = '';
      }
    },
    toggleAttribute(name, state) {
      check(name === 'data-am-large', 'unexpected attribute');
      this.large = state;
    }
  };
  let baseline = 17.5;
  const pixels = () => parseFloat(root.style.fontSize) || baseline;
  const listeners = [];
  let resized = 0;
  const win = {
    scrollY: 350, innerHeight: 640, innerWidth: 375,
    scrollBy(x, y) { this.scrollY += y; },
    addEventListener(type, fn) { if (type === 'resize') listeners.push(fn); },
    dispatchEvent(event) {
      check(event.type === 'resize', 'unexpected event');
      resized++;
      listeners.forEach(fn => fn());
    }
  };
  const field = {
    isConnected: true, value: 'unfinished answer',
    getBoundingClientRect() {
      const top = 24 * pixels() - win.scrollY;
      return {top, bottom: top + 60};
    }
  };
  const doc = {documentElement: root, activeElement: field, querySelectorAll() { return [field]; }};
  class MockEvent { constructor(type) { this.type = type; } }
  install(doc, win, () => ({fontSize: pixels() + 'px'}), MockEvent)(initial);
  check(pixels() === initial * baseline, 'initial size');
  const y = field.getBoundingClientRect().top;
  let previous = initial;
  for (const factor of [1.35, 1.35, 1.15, 1, .85, 1, 1.35]) {
    const before = resized;
    win.__amExperimentType(factor);
    check(Math.abs(pixels() - baseline * factor) < .001, 'compounded size');
    check(root.large === (factor > 1.05), 'stale wrapping');
    if (factor === 1) check(root.style.fontSize === '', 'default CSS not restored');
    check(resized === before + Number(factor !== previous), 'missing or duplicate resize');
    check(Math.abs(field.getBoundingClientRect().top - y) < .001, 'anchor moved');
    check(doc.activeElement === field && field.value === 'unfinished answer', 'field reset');
    previous = factor;
  }
  baseline = 18;
  win.innerWidth = 680;
  win.dispatchEvent(new MockEvent('resize'));
  check(pixels() === baseline * previous, 'old media query baseline after rotation');
}
console.log('Experiment type script passed');
