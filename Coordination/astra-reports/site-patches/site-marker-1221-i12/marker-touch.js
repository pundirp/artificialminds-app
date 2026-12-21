// node marker-touch.js path/to/c08-where-light-begins.html
// Dispatch to the real pointer and key handlers with a simulated hit test.
// The CSS cascade, touch-action negotiation and actual scrolling need WebKit.
'use strict';
const page = require('node:fs').readFileSync(process.argv[2], 'utf8');
const start = page.indexOf('var dragging = null;');
const end = page.indexOf('window.addEventListener("resize", measure)', start);
function check(ok, message) { if (!ok) throw Error(message); }
check(start >= 0 && end > start, 'Gesture handlers missing');
const narrow = page.includes('.dragzone.formark{pointer-events:none}');
const install = new Function('state', 'spectrum', 'line', 'amark', 'chip', [
  'var positions = Array.from({length:11}, (_, i) => 500 - 40*i), parkY = 540, laneLeft = 180;',
  'var markPlaced = state.placed, markAt = 5, current = 6, placed = true, PLACEMENTS = positions;',
  'function nearest(y){return Math.max(0,Math.min(10,Math.round((500-y)/40)));}',
  'function placeMark(i){markAt = state.mark = i; markPlaced = state.placed = true;}',
  'function place(i){current = state.line = i;}',
  'function render(){} function renderMark(){}',
  page.slice(start,end)
].join('\n'));

function fixture(placed = true, coarse = true) {
  const state = {mark:5,line:6,placed,focus:'',captures:0};
  function target(name) {
    const events = {};
    return {
      classList:{add(){},remove(){}},
      addEventListener(type, fn){ (events[type] ||= []).push(fn); },
      fire(type, e){ for (const fn of events[type] || []) fn(e); },
      focus(){state.focus = name;},
      setPointerCapture(){state.captures++;}, releasePointerCapture(){state.captures--;},
      getBoundingClientRect(){return {left:0,top:0,height:44};}
    };
  }
  const spectrum=target('plate'), line=target('line'), mark=target('mark');
  install(state,spectrum,line,mark,mark);
  function gesture(type,x,y,dx,dy,cancel=false,hint=false) {
    const onCard = Math.abs(y-(state.placed ? 500-40*state.mark : 540)) <= 30;
    let match = '';
    if (hint) match = '.lanehint';
    else if (x < 60) match = '.dragzone';
    else if (x >= 180) match = coarse && narrow ? (onCard ? '.amark' : '') : '.dragzone';
    let blocked = false;
    const event = {pointerId:1,pointerType:type,clientX:x,clientY:y,
      target:{closest:sel => sel.split(', ').includes(match)}, preventDefault(){blocked=true;}};
    spectrum.fire('pointerdown',event);
    event.clientX+=dx; event.clientY+=dy;
    spectrum.fire('pointermove',event);
    spectrum.fire(cancel?'pointercancel':'pointerup',event);
    check(state.captures===0,'Pointer capture leaked');
    return blocked;
  }
  return {state,gesture,key:key=>mark.fire('keydown',{key,preventDefault(){}})};
}
for (const cancel of [false,true]) {
  const f = fixture();
  const blocked=f.gesture('touch',300,410,1,-197,cancel);
  check(!blocked && f.state.mark===5 && !f.state.focus,'Blank swipe captured or changed the answer');
  check(!f.gesture('touch',300,170,-10,205,cancel) && f.state.mark===5,'Downward swipe changed marker');
  check(!f.gesture('touch',110,350,0,-140,cancel) && f.state.line===6,'Label scroll changed line');
  const waiting=fixture(false);
  check(!waiting.gesture('touch',300,410,1,-197,cancel) && !waiting.state.placed,'Blank swipe placed marker');
}
const tap=fixture();
tap.gesture('touch',300,420,0,0,true);
check(tap.state.mark===5,'Cancelled tap changed marker');
tap.gesture('touch',300,420,0,0);
check(tap.state.mark===2 && tap.state.focus==='mark','Tap-to-place lost');
const drag=fixture();
check(drag.gesture('touch',244,300,0,-120) && drag.state.mark===8,'Marker drag failed');
check(drag.gesture('touch',244,209,0,80) && drag.state.mark===6,'Padded grip lost grab offset');
check(drag.gesture('touch',20,260,0,120) && drag.state.line===3,'Line drag failed');
const waiting=fixture(false);
waiting.gesture('touch',150,540,0,-240,false,true);
check(waiting.state.mark===5 && waiting.state.placed && waiting.state.line===6,'Hint drag failed');
for(const type of ['mouse','pen']) for(const coarse of [true,false]){
  const f=fixture(true,coarse);
  check(f.gesture(type,300,410,1,-197) && f.state.mark===7,'Pointer rail drag failed');
}
const keyboard=fixture();
keyboard.key('ArrowUp'); check(keyboard.state.mark===6,'ArrowUp');
keyboard.key('End'); check(keyboard.state.mark===10,'End');
keyboard.key('Home'); check(keyboard.state.mark===0,'Home');
check(narrow && page.includes('@media (any-pointer:coarse)') &&
  page.includes('.amark{pointer-events:auto;touch-action:none;cursor:grab}') &&
  page.includes('position:absolute;inset:-8px 0'), 'Missing touch style');
console.log('Marker gesture fixture passed');
