(function(){try{localStorage.setItem('skipgc','t')}catch(e){}
var id=Math.random().toString(36).slice(2,6),q=[],file=location.pathname.split('/').pop().slice(0,14);
function R(x){return Math.round(x*10)/10}
function put(k,v){q.push(JSON.stringify([id,Date.now(),k].concat(v||[])))}
function send(){if(!q.length)return;var b=q.join('\n');q=[];try{navigator.sendBeacon('/__spy',b)}catch(e){}}
setInterval(send,50);
function nm(e){if(!e||!e.tagName)return String(e&&e.nodeName||e);var b=e.closest&&e.closest('.am-burger,.am-band-btn,.am-band,#am-mini,#share-panel');return e.tagName.toLowerCase()+(e.id?'#'+e.id:'')+(b&&b!==e?' in '+(b.id?'#'+b.id:'.'+[].slice.call(b.classList,-1)):'')+(e.classList&&e.classList.length?'.'+[].slice.call(e.classList,0,2).join('.'):'')}
function bur(){var b=document.querySelector('.am-burger');if(!b)return null;var r=b.getBoundingClientRect();return [R(r.left),R(r.top),R(r.right),R(r.bottom)]}
function hid(){var b=document.querySelector('.am-band');return b&&b.classList.contains('am-hide')?'hidden':'shown'}
function open(){var m=document.getElementById('am-mini');try{return m&&m.matches(':popover-open')?'open':'closed'}catch(e){return '?'}}
function state(){var v=visualViewport,b=bur(),e=b&&document.elementFromPoint((b[0]+b[2])/2,(b[1]+b[3])/2);return ['y '+R(scrollY),'inner '+innerWidth+'x'+innerHeight,'vv '+R(v.height)+' off '+R(v.offsetTop)+' page '+R(v.pageTop)+' x'+R(v.scale),'burger '+(b||[]).join(' '),hid(),open(),'there: '+nm(e)]}
['touchstart','touchend','touchcancel','pointerdown','pointerup','pointercancel','click','dblclick','contextmenu'].forEach(function(n){window.addEventListener(n,function(e){
 var t=e.changedTouches?e.changedTouches[0]:e;put(n,[R(t.clientX),R(t.clientY),'on '+nm(e.target),'hit '+nm(document.elementFromPoint(t.clientX,t.clientY))].concat(n=='touchstart'||n=='click'?state():[]));
 if(n=='click')setTimeout(function(){put('after click',['prevented '+e.defaultPrevented,open()])},0)},{capture:true,passive:true})});
addEventListener('scroll',function(){if(!addEventListener.s){addEventListener.s=1;requestAnimationFrame(function(){addEventListener.s=0;put('s',[R(scrollY)])})}clearTimeout(state.t);state.t=setTimeout(function(){put('rest',state())},140)},{passive:true});
addEventListener('resize',function(){put('resize',state())});
document.addEventListener('DOMContentLoaded',function(){put('LOAD',[file,(performance.getEntriesByType('navigation')[0]||{}).type]);var m=document.getElementById('am-mini');m&&m.addEventListener('toggle',function(e){put('MENU '+e.newState,state())});
 var b=document.querySelector('.am-burger');b&&new MutationObserver(function(){put('label',[b.getAttribute('aria-label')])}).observe(b,{attributes:true,attributeFilter:['aria-label']})});
addEventListener('pageshow',function(e){put('PAGESHOW',[file,'kept '+e.persisted].concat(state()))});
var g=performance.now();setInterval(function(){var t=performance.now();if(t-g>260)put('BUSY',[Math.round(t-g-100)+' ms']);g=t},100);
})();
