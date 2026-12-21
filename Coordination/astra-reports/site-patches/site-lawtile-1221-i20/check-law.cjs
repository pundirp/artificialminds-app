// node check-law.cjs ORIGINAL_HTML PATCHED_HTML
function verify(original, patched) {
  let count=0;
  function ok(v,label){ if(!v) throw Error(label); count++; }
  const codes=[...original.matchAll(/class="fm-tile [^"]+" data-st="(\w+)"/g)].map(m=>m[1]);
  ok(codes.length===13, 'legend inventory');
  function parts(s) {
    const start=s.indexOf('/* Figure 1: the map of the fifty states');
    const end=s.indexOf('</script>',start);
    ok(start>0 && end>start, 'map script');
    new Function(s.slice(start,end));
    return [s.slice(0,start),s.slice(end)];
  }
  ok(JSON.stringify(parts(original))===JSON.stringify(parts(patched)),'no changes outside map script');
  function fixture(html, y=466, bottom=y-260, reduce=false, observer=true) {
    let hit, t=0, index=0, scroll=0, timers=new Map(), seen=[];
    function later(fn,delay){timers.set(++index,{fn,time:t+delay});return index;}
    function advance(dt) {
      const end=t+dt;
      for(;;) {
        let next=[...timers].sort((a,b)=>a[1].time-b[1].time)[0];
        if(!next||next[1].time>end) break;
        t=next[1].time; timers.delete(next[0]); next[1].fn();
      }
      t=end;
    }
    function el(st,type='tile',top=y-22,h=44) {
      const listeners={};
      return {st,type,top,h,isConnected:true,style:{},classList:{add(){},remove(){},toggle(){}},
        addEventListener(n,f){(listeners[n] ||= []).push(f)},
        fire(n,e){for(const f of listeners[n]||[]) f(e)},
        getAttribute(k){return k==='data-st'?st:null},setAttribute(){},removeAttribute(){},
        closest(k){return (type==='tile'&&k.startsWith('.fm-tile'))||
          (type==='map'&&k.startsWith('.fm-map'))?this:null},
        getBoundingClientRect(){return {height:h,bottom:this.top+h-scroll,top:this.top-scroll}},
        cloneNode(){return this}
      };
    }
    const fig=el(null,'figure'),map=el('MO','map',bottom-200,200),sheet=el(null,'sheet',240,381),
          lift=el('MO','map',bottom-110,42),sheetIn=el(),close=el(),document=el();
    const tiles=codes.map(c=>el(c)), boxes=Object.fromEntries(tiles.map(x=>[x.st,x]));
    const mapLabels=[map], groups=[];
    fig.querySelector=()=>map;fig.querySelectorAll=()=>groups;fig.contains=x=>x!==null;
    sheet.hidden=true;sheet.querySelector=()=>close;sheetIn.appendChild=x=>{sheetIn.value=x.st};
    lift.parentNode={querySelector:()=>null};
    document.elementFromPoint=()=>hit;
    class IO {
      constructor(cb){this.cb=cb;seen.push(this)}
      observe(node){this.node=node;this.update()}
      disconnect(){this.node=null}
      update(){if(!this.node)return;let r=this.node.getBoundingClientRect(),v=r.top<621&&r.bottom>0;
        if(v!==this.visible){this.visible=v;this.cb([{isIntersecting:v}])}}
    }
    function move(d){scroll+=d;seen.forEach(io=>io.update())}
    const window={innerHeight:621,IntersectionObserver:observer?IO:null,addEventListener(){},scrollBy(opts){move(opts.top)}};
    let scope={fig,document,window,tiles,boxes,mapLabels,sheet,sheetIn,lift,reduce,ring:null,
      data:boxes,phone:()=>true,DEF:'OH',IntersectionObserver:IO,pickAt:()=> 'MO',
      setTimeout:later,clearTimeout:id=>timers.delete(id)};
    const code=html.slice(html.indexOf('  // cur: the state lifted'),html.indexOf('  // the hatching on California'));
    const state=new Function(...Object.keys(scope),code+'\nreturn ()=>({pin,sheetSt,cur})')(...Object.values(scope));
    function tap(c,dy=0){
      hit=c==='map'?map:boxes[c];
      let touch={identifier:1,clientX:45,clientY:y-scroll};
      fig.fire('touchstart',{touches:[touch],changedTouches:[touch]});
      fig.fire('touchend',{changedTouches:[{...touch,clientY:touch.clientY+dy}]});
      fig.fire('click',{target:hit,pointerType:'touch'});
    }
    function shown(st){return !sheet.hidden&&sheetIn.value===st&&state().sheetSt===st&&state().pin===st}
    return {tap,state,sheet,shown,seen,advance,move,center:()=>y-scroll,
      close:()=>close.fire('click',{stopPropagation(){}}),
      escape:()=>document.fire('keydown',{key:'Escape'}),
      away:()=>document.fire('click',{target:null}),
      keyboard:()=>fig.fire('keydown',{target:map,key:'Enter',preventDefault(){}})};
  }
  for (const y of [394,466]){
    let old=fixture(original,y);
    old.tap('CA');ok(old.shown('CA'),'original open');old.advance(300);
    ok(old.sheet.hidden && old.center()===194,'original crossing');
    old.tap('CA');old.advance(300);ok(old.shown('CA'),'second tap retained');
  }
  for(const html of [original,patched]){
    const mo=fixture(html,567,-10);mo.tap('MO');mo.advance(300);
    ok(mo.shown('MO')&&mo.center()===194,'MO legend');
    const direct=fixture(html,240,360);direct.tap('map');direct.advance(300);
    ok(direct.shown('MO'),'direct MO');direct.move(400);ok(direct.sheet.hidden,'direct leaves');
  }
  for(const c of codes)for(const y of [394,466,567])for(const reduce of [true,false]){
    let p=fixture(patched,y,y-260,reduce);p.tap(c);p.advance(300);
    ok(p.shown(c)&&p.center()===194,'selected tile '+c);
    p.move(230);ok(p.sheet.hidden&&!p.state().pin,'tile left');
  }
  for(const exit of ['close','away','escape']){
    let p=fixture(patched);p.tap('CA');p.advance(10);p[exit]();p.advance(500);
    ok(p.sheet.hidden&&p.center()===466,'no late movement '+exit);
  }
  const p=fixture(patched);p.tap('CA');p.advance(10);p.tap('MO');
  p.seen[0].cb([{isIntersecting:false}]);p.advance(500);
  ok(p.shown('MO')&&p.center()===194,'stale callback ignored');
  p.move(-272);p.keyboard();ok(p.seen.at(-1).node.type==='map','keyboard map source');
  const no=fixture(patched,466,206,false,false);no.tap('CA');no.advance(300);
  ok(no.shown('CA')&&no.center()===194,'no observer');
  return count;
}
const fs = require('node:fs');
const read = i => fs.readFileSync(process.argv[i], 'utf8');
console.log(verify(read(2),read(3)), 'checks passed');
