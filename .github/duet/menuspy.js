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
/* #find-N: the page stands at the N-th corrected place, and says how it lies there */
function find(w,n){var s='',M=[],k=document.createTreeWalker(document.body,4),x,sp=true;while(x=k.nextNode()){var p=x.parentNode;if(!p||/^(SCRIPT|STYLE|NOSCRIPT|TITLE|DESC)$/i.test(p.tagName))continue;for(var i=0;i<x.data.length;i++){var c=x.data[i];if(/\s/.test(c)){if(sp)continue;c=' ';sp=true}else sp=false;s+=c;M.push([x,i])}if(getComputedStyle(p).display!='inline'&&!sp){}}
 var sq=function(z){return z.replace(/\s+/g,'')},S='',L=[];for(var j=0;j<s.length;j++)if(s[j]!=' '){S+=s[j];L.push(M[j])}var q=sq(w),a=S.indexOf(q);if(a<0){put('FIND',[n,'NOT IN THE TEXT',w]);return}
 var r=document.createRange();r.setStart(L[a][0],L[a][1]);r.setEnd(L[a+q.length-1][0],L[a+q.length-1][1]+1);var e=r.startContainer.parentNode,o=[];for(var d=e;d&&d!==document.body;d=d.parentElement){if(d.tagName=='DETAILS'&&!d.open){d.open=true;o.push('opened details')}if(d.classList.contains('apx2-off')){d.classList.remove('apx2-off');o.push('unfolded')}if(d.hidden){d.hidden=false;o.push('was hidden '+nm(d))}}
 var go=function(){var b=r.getBoundingClientRect();window.scrollBy({top:b.top+b.height/2-innerHeight*.45,behavior:'instant'})};go();setTimeout(function(){go();setTimeout(function(){var b=r.getBoundingClientRect(),h=e.closest('p,li,figcaption,td,svg,h1,h2,h3,div')||e,c=h.getBoundingClientRect(),v=getComputedStyle(e),over=[];for(var d=e;d&&d!==document.documentElement;d=d.parentElement)if(d.scrollWidth>d.clientWidth+1&&d.clientWidth&&getComputedStyle(d).display!='inline')over.push(nm(d)+' '+d.clientWidth+'<'+d.scrollWidth);
  put('FIND',[n,b.width?'there':'NO PLACE',[R(b.left),R(b.top),R(b.width),R(b.height)].join(' '),'in '+nm(h)+' '+[R(c.left),R(c.top),R(c.width),R(c.height)].join(' '),v.fontSize+' '+v.fontFamily.slice(0,24),v.visibility+' '+v.opacity,c.left<-1||c.right>innerWidth+1?'WIDER THAN THE WINDOW':'fits',over.join(' | ')].concat(o));
  try{var m=document.createElement('style');m.textContent='::highlight(duet){text-decoration:underline 2px #0a7}';document.head.appendChild(m);CSS.highlights.set('duet',new Highlight(r))}catch(x){}},250)},500)}
addEventListener('load',function(){var m=/^#find-(\d+)$/.exec(location.hash);if(!m)return;fetch('/finds.json').then(function(r){return r.json()}).then(function(F){for(var f in F)F[f].forEach(function(x){if(x.n==m[1])setTimeout(function(){find(x.t,x.n)},400)})})});
var g=performance.now();setInterval(function(){var t=performance.now();if(t-g>260)put('BUSY',[Math.round(t-g-100)+' ms']);g=t},100);
})();
