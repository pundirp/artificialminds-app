// node clipping-test.js path/to/a-talking-machine-of-your-own.html
// Local DOM fixture for the clipped-page viewer. No browser or network.
'use strict';
const page = require('node:fs').readFileSync(process.argv[2], 'utf8');
function check(ok, reason){ if (!ok) throw Error(reason); }
const start = page.indexOf('(function(){', page.indexOf('/* The whole page at full size.'));
const end = page.indexOf('</script>', start);
check(start >= 0 && end > start, 'viewer script missing');
const install = new Function('document','window','location','history',page.slice(start,end));
const words = page.match(/<figure class="clip-paper"[^>]*>[\s\S]*?<figcaption>(.*?)<\/figcaption>/)[1];
for(const width of [280, 650, 796, 1180]){
  for(const loaded of [true, false]){
    const el = (props={}) => {
      const events = {}, children = [];
      return Object.assign({
        children,
        classList:new Set(),
        focus(){ document.activeElement=this; },
        addEventListener(key, fn){ (events[key] ||= []).push(fn); },
        emit(key, event={}){ (events[key] || []).forEach(f => f({preventDefault(){}, ...event})); },
        appendChild(child){
          if(child.parent) child.parent.children.splice(child.parent.children.indexOf(child),1);
          children.push(child);
          child.parent=this;
          this.firstChild=children[0];
        }
      },props);
    };
    const link=el(), more=el({querySelector:()=>link}), pic=el({src:'scan',alt:'newspaper'});
    const fig=el({querySelector:key=>({'.clip-more':more,'.clip-pic img':pic,'figcaption':{innerHTML:words}})[key]});
    const sc=el({clientWidth:width}), cap=el(), inner=el({contains:x=>x===cap||x===sc}), close=el();
    const box=el({hidden:true,querySelector:key=>({'.clip-box-inner':inner,'.clip-box-cap':cap,'.clip-box-scroll':sc,'.clip-close':close})[key]});
    box.appendChild(close); box.appendChild(inner); inner.appendChild(cap); inner.appendChild(sc);
    const document=el({
      documentElement:el(),
      getElementById:key=>key==='clip-box'?box:fig,
      createElement:()=>el({complete:loaded})
    });
    document.documentElement.classList.remove=key=>document.documentElement.classList.delete(key);
    const win=el();
    install(document,win,{href:'essay'},null);
    for(const opener of [link,pic]){
      opener.emit('click');
      if(!loaded) sc.firstChild.emit('load');
      check(!box.hidden && document.activeElement===close,'Close focus');
      check(sc.children.length===2 && sc.children[1]===cap && cap.innerHTML===words,'caption must follow image');
      check(close.parent===box && sc.firstChild.src==='scan','Close or image misplaced');
      check(sc.scrollTop===0 && sc.scrollLeft===Math.max(0,501-width/2),'Navy column position');
      sc.scrollTop=1300; sc.scrollLeft=800;
      if(opener===link) close.emit('click'); else document.emit('keydown',{key:'Escape'});
      check(box.hidden && document.activeElement===link,'close and focus restoration');
    }
  }
}
check(page.includes('grid-template-columns:minmax(2396px,100%)') && page.includes('width:100cqi'),'caption width');
check(page.includes('position:static;align-self:flex-end;flex:none;min-height:44px'),'compact Close');
console.log('Eight viewer fixtures passed. Check actual rendering on device.');
