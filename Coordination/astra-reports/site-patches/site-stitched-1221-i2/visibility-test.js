// node visibility-test.js path/to/c09-stitched-movie.html
// Offline fixtures for the two reviewed experiment sections only.
'use strict';
const source = require('node:fs').readFileSync(process.argv[2], 'utf8');
const start = source.indexOf('  var varA = document.getElementById("varA")');
const end = source.lastIndexOf('  /* -----', source.indexOf('3. Clock time collapsed'));
function check(ok, reason){ if (!ok) throw Error(reason); }
check(start > 0 && end > start, 'check script boundaries');
const setup = new Function('document', 'window', 'performance', 'Date', source.slice(start, end));

function fixture(hidden){
  let now = 0, serial = 0;
  const nodes = {}, timers = new Map(), frames = new Map();
  function target(){
    const events = {};
    return {
      style: {}, addEventListener(event, fn){ (events[event] ||= []).push(fn); },
      emit(event){ (events[event] || []).forEach(fn => fn()); },
      removeAttribute(){}, focus(){}
    };
  }
  const doc = Object.assign(target(), {
    hidden, querySelectorAll(){ return []; },
    getElementById(id){ return nodes[id] ||= target(); }
  });
  const win = Object.assign(target(), {
    setTimeout(){}, clearTimeout(){},
    requestAnimationFrame(fn){ frames.set(++serial, fn); return serial; },
    cancelAnimationFrame(id){ frames.delete(id); },
    setInterval(fn){ timers.set(++serial, fn); return serial; },
    clearInterval(id){ timers.delete(id); }
  });
  const clock = { now(){ return now; } };
  setup(doc, win, clock, clock);
  function advance(ms){
    now += ms;
    for(const [id, fn] of [...frames]){ frames.delete(id); fn(now); }
    for(const fn of timers.values()) fn();
  }
  function visibility(hidden){ doc.hidden = hidden; doc.emit('visibilitychange'); }
  function values(){
    return ['mTime', 'mBlinks', 'mSacc', 'mLost'].map(k => nodes[k].textContent).join('|');
  }
  return {nodes, timers, frames, win, advance, visibility, values};
}

const {nodes, timers, frames, win, advance, visibility, values} = fixture(false);
advance(42000);
const original = values();
check(original === '0:42|12|130|8 seconds', 'baseline ' + original);
visibility(true);
advance(21000);
visibility(false);
check(values() === original, 'hidden time counted ' + values());
advance(1000);
check(nodes.mTime.textContent === '0:43', 'meter did not resume');
nodes.fStart.emit('click');
advance(1400);
check(nodes.blank.style.visibility === 'visible', 'fixture should hide during a blank');
win.emit('pagehide');
visibility(true);
visibility(true);
check(timers.size === 0 && frames.size === 0, 'hidden callbacks remain');
advance(60000);
visibility(false);
check(timers.size === 0, 'page has not returned');
win.emit('pageshow');
win.emit('pageshow');
advance(1000);
check(timers.size === 1 && frames.size === 0, 'duplicate timer or flashing');
check(nodes.fPause.textContent === 'Resume' && nodes.blank.style.visibility !== 'visible', 'unsafe return');
check(nodes.fTimer.textContent === 'looking 0:01', 'hidden flicker time');
nodes.fPlain.emit('click');
nodes.fPause.emit('click');
advance(1000);
check(nodes.fTimer.textContent === 'looking 0:02', 'explicit resume');
nodes.fPause.emit('click');
visibility(true);
advance(100000);
visibility(false);
advance(1000);
check(nodes.fTimer.textContent === 'looking 0:02' && frames.size === 0, 'manual pause lost');
check(nodes.fPlain.textContent === 'Put the blank back', 'mode lost');
const background = fixture(true);
background.advance(35000);
background.visibility(false);
background.advance(2000);
check(background.nodes.mTime.textContent === '0:02', 'initial hidden load');
console.log('Visible time, estimates, flicker and lifecycle fixtures passed');
