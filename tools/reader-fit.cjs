// Run from the repository root with Playwright WebKit. Fulfil every page and asset
// from Pages. No live requests, app credentials or simulator required.
const { webkit } = require('playwright');
const fs = require('node:fs');
const read = path => fs.readFileSync(path, 'utf8');
const pages = JSON.parse(read('Pages/manifest.json')).pages;
const pieces = JSON.parse(read('Starter/app.json')).pieces;
const swift = read('App/Reader/SiteWebView.swift');
const reader = read('Contract/reader.js');
const extract = name => swift.split('static let '+name+' = """')[1].split('"""')[0];
const experimentCSS = extract('experimentLayout') + Array.from(swift.split('let css = Self.experimentLayout')[1].split('// The reader')[0].matchAll(/"([^"\n]*)"/g), m=>m[1]).join(' ') + ' .am-belongs {margin-bottom:.9em!important}';
const tidy = reader.split('/* am-top-begin */')[1].split('/* am-top-end */')[0];
const max = Number(process.argv[2] || 1.35);
const widths = [[320,460],[375,560],[440,820],[740,340],[834,1050],[1194,740]];
const errors = new Set();
let figures = 0, labels = 0, checks = 0;
async function check(browser, piece) {
  const exp = piece.kind === 'experiment';
  const page = await browser.newPage({ reducedMotion:'reduce', serviceWorkers:'block' });
  await page.route('**/*', route => {
    const url = new URL(route.request().url());
    const file = pages['https://artificial-minds.org'+url.pathname];
    if (!file || url.origin !== 'https://offline.invalid') return route.abort();
    if (route.request().isNavigationRequest()) {
      const html = read('Pages/'+file.name);
      return route.fulfill({contentType:'text/html; charset=utf-8',
        body:html.replace(/<head[^>]*>/i, head=>head+'<style data-am>'+css+'</style>')});
    }
    return route.fulfill({path:'Pages/'+file.name});
  });
  const css = exp ? experimentCSS : read('Contract/reader.css');
  if (!exp) await page.addInitScript(reader);

  for (const [width,height] of widths) {
    await page.setViewportSize({width,height});
    await page.goto(piece.url.replace('https://artificial-minds.org','https://offline.invalid'),{waitUntil:'load'});
    if (exp) await page.evaluate('(()=>{'+tidy+'\ntidyTop();'+extract('experimentType')+'(1);})()');
    const factors = max===1.35 ? [1.35] : [1.35,1.5,1.75,max];
    const base = await page.evaluate(()=>parseFloat(getComputedStyle(document.documentElement).fontSize));
    const baseline = await page.evaluate(()=>Array.from(document.querySelectorAll('svg text'),x=>parseFloat(getComputedStyle(x).fontSize)));
    for (const factor of factors) {
      await page.evaluate(({exp,factor})=>{
        if(exp) window.__amExperimentType(factor);
        else window.__amReceive({v:1,type:'env',text:factor,textMax:2,insets:{top:0,bottom:0,side:0}});
      },{exp,factor});
      await page.evaluate(()=>new Promise(r=>requestAnimationFrame(()=>requestAnimationFrame(()=>r(true)))));
      const actual = await page.evaluate(()=>parseFloat(getComputedStyle(document.documentElement).fontSize));
      if(Math.abs(actual-base*factor)>.1) errors.add([piece.id,width,factor,'scale',base,actual].join(' '));
      const result = await page.evaluate(({exp,baseline})=>{
        if (!document.querySelector('style[data-am]')) throw Error('style not installed');
        const bad = new Set(), rect = el=>el.getBoundingClientRect();
        const shown = el=>rect(el).width>0 && rect(el).height>0 && getComputedStyle(el).visibility!=='hidden';
        const identity = e=>e.id || e.getAttribute('class') || e.tagName;
        const all = [...document.querySelectorAll('svg text')];
        all.forEach((t,i)=>{
          if (!shown(t)) return;
          if(parseFloat(getComputedStyle(t).fontSize)>baseline[i]+.12) bad.add('label grew '+identity(t.closest('figure')||t));
        });
        const narrow = document.querySelector('#fig-vector-search .fig-narrow');
        if(narrow && shown(narrow)) {
          const words = [...narrow.querySelectorAll('text')];
          for(const t of words) {
            const box=t.getBBox();
            if(box.x < -1 || box.x+box.width>341) bad.add('B1 '+t.textContent.slice(0,16));
            if(box.y<450 && box.x>10 && box.x+box.width>332) bad.add('B1 box');
            if(box.y>500 && box.y<675 && box.x<10 && box.x+box.width>176) bad.add('B2 bar');
            if(box.y>824 && box.y<975 && box.x<10 && box.x+box.width>148) bad.add('B2 score');
            if(box.y>750 && box.y<780 && (box.x<0 || box.x+box.width>256 || (box.x<130 && box.x+box.width>127) || (box.x>130 && box.x<140))) bad.add('B2 words');
          }
        }
        const begin = document.querySelector('#p-intro.on #begin');
        if(begin) {
          const b=rect(begin);
          if(b.top<0 || b.bottom>innerHeight+1 || !begin.contains(document.elementFromPoint(b.x+b.width/2,b.y+b.height/2))) bad.add('B26 '+Math.round(b.bottom));
        }
        const selector=exp?'button, input, textarea, [role=slider], .choices, .panel, .stage, h1, .lede, .xc':'figure, figcaption, figure svg, figure table, figure button';
        for (const el of document.querySelectorAll(selector)) {
          if(!shown(el)||el.closest('nav,.menu-open,#site-menu,#site-menu-all,#share-panel,.am-wide,[hidden]')) continue;
          const r=rect(el);
          if (r.left < -2 || r.right>innerWidth+2) {
            const scroller=el.closest('.scroll,.scroller');
            if (!scroller || !['auto','scroll'].includes(getComputedStyle(scroller).overflowX) || rect(scroller).right>innerWidth+2)
              bad.add('edge '+identity(el)+' '+Math.round(r.left)+'..'+Math.round(r.right)+' parent '+identity(el.parentElement));
          }
          if (el.matches('button,figcaption,.lede,h1') && el.scrollWidth>el.clientWidth+3 && el.clientWidth>0) bad.add('width '+identity(el)+' '+el.scrollWidth+'/'+el.clientWidth);
        }
        return {bad:[...bad],figures:document.querySelectorAll('figure').length,labels:all.filter(shown).length};
      },{exp,baseline});
      checks++; figures+=result.figures; labels+=result.labels;
      if(result.bad.length) errors.add([piece.id,width,factor,result.bad.slice(0,10).join(',')].join(' '));
    }
    if (exp) {
      const click = selector=>page.locator(selector).first().click({timeout:3500});
      const check = (ok,action)=>{ if(!ok) errors.add([piece.id,width,max,action].join(' ')); };
      try {
        switch (piece.id) {
          case 'mirror-search':
            await click('#begin');
            check(await page.locator('.panel.on[data-step]').isVisible(),'begin');
            await click('.skipall');
            await click('#skipinput');
            check(await page.locator('#after').isVisible(),'skip');
            break;
          case 'human-or-machine':
            await click('.choice');
            check(await page.locator('.choice').first().getAttribute('aria-pressed')==='true','guess');
            await click('#revealBtn');
            check(await page.locator('body.revealed').count()===1,'reveal');
            break;
          case 'grammar-trap':
            for(let i=0;i<4;i++) await click('.tok.subj');
            await page.locator('#trayEmpty').waitFor({state:'detached',timeout:2500});
            await click('#restore');
            check(await page.locator('#trayEmpty').isVisible(),'restore');
            break;
          case 'stitched-movie':
            const label=await page.locator('#cBtn').innerText();
            await click('#cBtn');
            check(await page.locator('#cBtn').innerText()!==label,'close gaps');
            break;
          case 'where-the-light-begins':
            for(const id of ['#line','#amark']){
              const slider=page.locator(id);
              await slider.press('Home');
              const start=await slider.getAttribute('aria-valuenow');
              await slider.press('End');
              check(start!==await slider.getAttribute('aria-valuenow'),id);
            }
        }
      } catch(e) { check(false,e.message.split('\n').slice(0,3).join(' ')); }
    }
  }
  console.log('Checked',piece.id);
  await page.close();
}
(async()=>{
  const browser=await webkit.launch();
  try {
    for(const piece of pieces) await check(browser,piece);
    console.log({checks,figures,labels,failures:errors.size});
    errors.forEach(e=>console.log('FIT',e));
    if(errors.size) process.exitCode=1;
  } finally { await browser.close(); }
})().catch(e=>{ console.error(e);process.exitCode=1; });
