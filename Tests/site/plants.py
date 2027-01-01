"""Planted faults: each is made alone in a scratch copy of the website, and the named test must see it.

    python3 Tests/site/plants.py --site FOLDER [--part 1/6] [--done FILE] [words of a plant's name ...]

FOLDER is read and never changed. The short test's own run looks for each plant, against FOLDER as the site was; a test that the short
test leaves to the run after a publish is asked by name. A plant that no longer fits says so: the site moved, so move the plant with it. Every
test of Tests/tree/site/ has one at least. Those with a letter and a number began as the 39 wrong results of the second verifier, of which 32 passed the older tests.
FAIL is a broken rule, READ a line that a person must read, MISSED nothing. A fault that another test alone sees is not seen, unless the plant names
that test. A line for a person counts on the planted page alone, since a walk has noise of its own on others. A test that says of itself that it looked at nothing has seen no plant. Exit status 0: every plant was seen.
"""
import argparse
import glob
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time

HERE = os.path.dirname(os.path.abspath(__file__))
SITE = None

F='can-artificial-minds-feel/'
C01,C03,C05,C08,C09=[F+x+'.html' for x in ('c01-mirror-search','c03-two-reports','c05-grammar-trap','c08-where-light-begins','c09-stitched-movie')]
ESSAY=F+'can-artificial-minds-feel.html';CANON='AI-future-canon/ai-future-canon.html';COL='stillpoint/collection.html';SP='stillpoint/stillpoint.html';LAW='artificial-minds-and-the-law/artificial-minds-and-the-law.html'
TRUCK='feeding-an-ai-agent-the-facts/your-order-is-on-the-truck.html';STORY='did-ai-write-this/a-likely-story.html';STATS='stats/stats.html';MIND='artificial-mind-of-your-own/a-talking-machine-of-your-own.html'
FOLD='folding-a-protein-folding-a-shirt/folding-a-protein-folding-a-shirt.html';LORA='lora-fine-tuning/same-camera-new-lens.html';TOD='why-so-much-data/who-learns-faster-a-toddler-or-a-chatbot.html'
ATT='A-Salon-of-Witnesses/how-attention-works-in-a-transformer.html';FINCH='A-Salon-of-Witnesses/who-killed-aldous-finch.html';PRIV='privacy/privacy.html';APP='app/app-support.html';ABOUT='about/about.html';HOME='index.html';SM='site-map/site-map.html'
class S:
    def __init__(s,name):
        s.d = tempfile.mkdtemp(prefix='site-plant-')
        shutil.copytree(SITE, s.d, ignore=shutil.ignore_patterns('.git'), dirs_exist_ok=True)
    def read(s,f): return open(s.d+'/'+f,encoding='utf-8').read()
    def write(s,f,t):
        p=s.d+'/'+f
        if os.path.exists(p): os.unlink(p)
        open(p,'w',encoding='utf-8').write(t)
    def sub(s,f,a,b,n=1,all=False):
        t=s.read(f); c=t.count(a)
        assert c>=1 and (all or c==n),(f,a[:60],c)
        s.write(f,t.replace(a,b))
    def add(s,f,html):
        t=s.read(f); i=t.rfind('</body>'); assert i>0,f; s.write(f,t[:i]+html+t[i:])
    def head(s,f,html):
        t=s.read(f); i=t.find('</head>'); assert i>0,f; s.write(f,t[:i]+html+t[i:])
    def para(s,f,k,attr):
        t=s.read(f); ms=[m for m in re.finditer(r'<p(?: class="(?:r-)?[\w -]*")?>(?=[A-Z][^<]{60})',t)]; m=ms[k]; c=re.search('class="([^"]*)"',m[0]); c=c[1] if c else ''; a=attr
        if 'class="' in a and c: a=a.replace('class="','class="'+c+' ')
        elif c: a+=' class="'+c+'"'
        s.write(f,t[:m.start()]+'<p '+a+'>'+t[m.end():])

    def after(s,f,html):
        t=s.read(f); m=re.search(r'<p data-q="1"[^>]*>',t); s.write(f,t[:m.end()]+html+t[m.end():])
    def swap(s,f,a,b):
        t=s.read(f); assert a in t and b in t,(f,a[:50],b[:50]); s.write(f,t.replace(a,'@@@@').replace(b,a).replace('@@@@',b))


P=[]
# other: the test that sees the fault where its own test rightly does not. Any other one alone does not count.
def p(name,test,page='',engine='chromium',other=''):
    def keep(f): P.append((name,test,page,engine,other,f)); return f
    return keep

# 31 December. Each mutation removes one protection on the reader's path.
@p('Dec31: Arrow guesses through a panel','site-experiments',C03)
def _(s): s.sub(C03,'if(covered()||game.hidden','if(game.hidden')

@p('Dec31: Arrow moves the aim behind a panel','site-experiments',C09)
def _(s): s.sub(C09,'if(covered()||state!==','if(state!==')

@p('Dec31: A second strip loses its press','site-experiments',C09)
def _(s): s.sub(C09,'if(lastStrip<0||lastStrip===i){if(tooSoon())return;}else movedAt=performance.now();','if(tooSoon())return;')

@p('Dec31: The top of the name is cut off','site-experiments',C03,'webkit')
def _(s): s.sub(C03,'if(Math.min(y,end)>h.top&&Math.min(y,end)<h.bottom){','if(false){')

@p('Dec31: The keyboard covers the end of the button at zoom','site-experiments',C01,'webkit')
def _(s): s.sub(C01,'h=vv?vv.height:innerHeight,full=', 'h=vv?vv.height*vv.scale:innerHeight,full=')

@p('Dec31: The absent button crowds the time estimate','site-experiments',C05,'webkit')
def _(s): s.sub(C05,'.ways:has(>#time:not([hidden]))>#on[aria-disabled=true]{display:none}', '')

@p('Dec31: The turn loses the book','site-turn-and-repeat',CANON)
def _(s): s.sub(CANON,'if (!kept || Date.now() >= busyTill) return;', 'if (true) return;')

@p('Dec31: The turn loses the picture','site-turn-and-repeat',COL)
def _(s): s.sub(COL,"if(!kept || Date.now() >= busyTill || box.classList.contains('open')) return;",'return;')

@p('Dec31: Another tap after a jump opens the book beneath it','site-turn-and-repeat',CANON)
def _(s): s.sub(CANON,"root.classList.add('just-jumped')","void 0")

@p('Dec31: A second tap unfolds the humanized text','site-turn-and-repeat',STORY)
def _(s): s.sub(STORY,'if(e.detail && fresh){','if(false){')

@p('Dec31: The context menu interrupts the marker','site-gallery-finger',COL)
def _(s): s.sub(COL,'if(scrubbing) e.preventDefault();','')

@p('Dec31: The picture share card loses its source','site-gallery-finger',COL)
def _(s): s.sub(COL,'<span>Still Point Gallery<i>,</i></span> <span>artificial-minds.org</span>','<span>Artist</span>')

@p('Dec31: The pin waits for a third of the card','site-moving-drawings',FINCH)
def _(s): s.sub(FINCH,'if(place(r))start(c);else rest(c,part(r));','if(r.top+r.height*.33<=innerHeight)start(c);else rest(c,part(r));')

@p('Dec31: Text pulls the pin out of shape','site-moving-drawings',FINCH)
def _(s):
    # The new page prints the pin on a strip. Stretch the printed art with
    # the type, retaining the original plant for the bundled reference site.
    if '.placard::before{top:0;height:var(--strip);' in s.read(FINCH):
        css(s,FINCH,'@media(max-width:400px){.col .placard::before{height:4rem!important;background-size:100% 20rem!important}}')
    else:
        s.sub(FINCH,'border-width:calc(var(--w)*.11) 0 calc(var(--w)*.083333);','border-width:4rem 0 3rem;')

@p('Dec31: The hidden band still paints','site-bar',LORA)
def _(s): s.sub(LORA,'var(--am-top, 0px)));opacity:0;pointer-events:none}', 'var(--am-top, 0px)))}')

@p('Dec31: The bar is too wide at double text','site-bar',HOME)
def _(s):
    for w in (279,229):
        s.sub(HOME,'@media (max-width:%dpx){.am-band-' % w, '@media (max-width:1px){.am-band-')

@p('Dec31: The address no longer fits the share card','site-bar',HOME)
def _(s): s.sub(HOME,'#share-panel .sp-what{display:flex;flex-wrap:wrap;gap:.4rem .9rem}', '')

# ---- the second verifier's 39 wrong results
@p('A1: Canon: the open book shows the praise written for the next book','site-outcomes',CANON)
def _(s): s.sub(CANON,"(b.reviews || []).forEach","((BOOKS[Object.keys(BOOKS)[(Object.keys(BOOKS).indexOf(id)+1)%70]]).reviews || []).forEach")
@p('A2: Canon: the predictions in the open book are those of the book before','site-outcomes',CANON)
def _(s): s.sub(CANON,"(b.preds || []).forEach","((BOOKS[Object.keys(BOOKS)[(Object.keys(BOOKS).indexOf(id)+69)%70]]).preds || []).forEach")
@p('A3: Canon: the card of a book says 91% and 2006, its open book 83% and 2016','site-outcomes',CANON)
def _(s):
    t=s.read(CANON); i=t.index('data-id="r3" data-kind'); j=t.index('</article>',i); c=t[i:j]; s.write(CANON,t[:i]+c.replace('>2016<','>2006<').replace('>83<small>','>91<small>',1)+t[j:])
@p('A4: Canon: the bars and numbers of the two scores are exchanged in the open book','site-outcomes',CANON)
def _(s): s.sub(CANON,"document.getElementById('mPPv').textContent = b.pp + '%';\n    document.getElementById('mPrepv').textContent = b.prep + '%';","document.getElementById('mPPv').textContent = b.prep + '%';\n    document.getElementById('mPrepv').textContent = b.pp + '%';")
@p('B1: Gallery: the number a reader sees under the picture is one too low','site-outcomes',COL)
def _(s): s.sub(COL,"tickN.textContent = String(n);","tickN.textContent = String(n - 1);",2)
@p('B2: Gallery: pointing at the ruler names the picture beside the one it opens','site-outcomes',COL)
def _(s): s.sub(COL,"w = G[n-1] || {}, x = placeOf(clientX);","w = G[n] || {}, x = placeOf(clientX);")
@p('B3: Gallery: the large picture carries the name of the wrong artist (of the first picture)','site-outcomes',COL)
def _(s): s.sub(COL,"bclip.setAttribute('data-artist', label(w.artist));","bclip.setAttribute('data-artist', label(G[0].artist));"); s.sub(COL,"bf.setAttribute('data-artist', label(w.artist));","bf.setAttribute('data-artist', label(G[0].artist));")
@p('B4: Gallery: the back button shows the same picture again (steps of nought) from the second step on','site-outcomes',COL)
def _(s): s.sub(COL,"function step(d){ cur = at(cur + d);","var lastD = 0;\n    function step(d){ cur = at(cur + (d === -1 && lastD === -1 ? 0 : d)); lastD = d;")
@p('C1: Law map: the state raised on the map is the one pressed before','site-outcomes',LAW)
def _(s): s.sub(LAW,"if (st === cur) return;\n    cur = st;","if (st === cur) return;\n    var st1 = st; st = cur || st; cur = st1;")
@p('C2: Law map: the group swatch and name follow the state pointed at, the two stories stay those of Ohio for states without a chatbot law','site-outcomes',LAW)
def _(s): s.sub(LAW,"rows.appendChild(part('Chatbots', d.c));","rows.appendChild(part('Chatbots', all.length && document.querySelector('#fm-all li[data-st=\"' + st0 + '\"]').getAttribute('data-cb') === '1' ? d.c : data.OH.c));")
@p('D1: Where the Light Begins: a red line above the black one is told as one below it','site-cross',C08)
def _(s): s.sub(C08,'k.r<k.b?"above":"below"','k.r<k.b?"below":"above"')
@p('D2: Where the Light Begins: the last screen draws the black line one place too low','site-cross',C08)
def _(s): s.sub(C08,'moved[n]&&k[n]===j','moved[n]&&k[n]+(n==="b"?1:0)===j')
@p('D3: Where the Light Begins: a dragged line settles one place below where it is let go','site-experiments',C08)
def _(s): s.sub(C08,'put(n,Math.round(v))','put(n,Math.min(N,Math.round(v)+1))')
@p('E1: Stitched Movie: the clock starts again from nought after Pause and Go on','site-cross',C09)
def _(s): s.sub(C09,'spent+=performance.now()-since;','spent=0;')
@p('E4: Stitched Movie: on a low phone Show me comes up under the finger that has just pressed Next picture','site-experiments',C09,'webkit')
def _(s): s.sub(C09,'settle();aside(acts.children,0);','settle();')
@p('E5: Stitched Movie: on a low phone Next picture comes up under the finger that has just pressed Show me','site-experiments',C09,'webkit')
def _(s): s.sub(C09,'if(!aside([next],reach(),true))focus(next);','focus(next);reach();')
@p('E2: Stitched Movie: a press far beside the change is taken for the right spot','site-experiments',C09)
def _(s): s.sub(C09,'slack=22*V.w','slack=9000*V.w')
@p('E3: Stitched Movie: the third strip closes its gaps and keeps the words for open gaps','site-cross',C09)
def _(s): s.sub(C09,'s[i]?p.dataset.shut:p.dataset.open','s[i]&&i<2?p.dataset.shut:p.dataset.open')
@p('F2: A Likely Story: at each move the wrong animal jumps to the date','site-outcomes',STORY)
def _(s): s.sub(STORY,"place(side, landing(side, step), true);","place(side === 'up' ? 'down' : 'up', landing(side, step), true);")
@p('F3: A Likely Story: the guess kept over a reload is the opposite of the one given','site-outcomes',STORY)
def _(s): s.sub(STORY,"pick=parts[0];sure=parts[1];","pick=parts[0];sure=parts[1]==='sure'?'unsure':'sure';")
@p('G1: Stats: the line for visits on the chart is drawn from the page views','site-outcomes',STATS)
def _(s): s.sub(STATS,"py(visitsOf(rows[i])).toFixed(2);","py(num(rows[i].views)).toFixed(2);")
@p('G2: Stats: the sentence about countries gives the share of the second country','site-outcomes',STATS)
def _(s): s.sub(STATS,"num(rows[0].visitors) / total * 100","num(rows[1].visitors) / total * 100")
@p('G3: Stats: each outside source carries the count of the row above it','site-outcomes',STATS)
def _(s): s.sub(STATS,"bars(host, rows.slice(0, 10).map(function(r){\n      return { label: r.name, value: count(r) };","bars(host, rows.slice(0, 10).map(function(r, i){\n      return { label: r.name, value: count(rows[Math.max(0, i - 1)]) };")
@p('H1: Form: a message is cut after 300 letters and the page says thank you','site-outcomes',ABOUT)
def _(s): s.sub(ABOUT,"message: message.value,","message: message.value.slice(0, 300),")
@p('H2: Form: Germany stands in the list with the code of Poland','site-cross',ABOUT)
def _(s): s.sub(ABOUT,'<option value="49" data-cc="DE">Germany (+49)','<option value="48" data-cc="DE">Germany (+49)')
@p('H3: Form: the country code is lost from the number that is sent','site-outcomes',ABOUT)
def _(s): s.sub(ABOUT,"phone.dataset.e164 = '+' + cc + d;","phone.dataset.e164 = '+' + d;")
@p('I1: Front page: each closed card shows the title of the card after it','site-outcomes',HOME)
def _(s): s.sub(HOME,"a.textContent = tt.getAttribute('data-closed') || tt.textContent;","var nx = cols[(cols.indexOf(c) + 1) % cols.length].querySelector('.entry .tt'); a.textContent = nx.getAttribute('data-closed') || nx.textContent;")
@p('J1: Search: the count of results is twice the number of results','site-cross',HOME)
def _(s): s.sub('site-map/search.js',"WORDS.many(total)","WORDS.many(total * 2)")
@p('J2: Search: the title over a group of results opens the front page of another article','site-cross',HOME)
def _(s): s.sub('site-map/search.js',"    a.href = g.p.url;\n","    a.href = PAGE_OF(g.p.url);\n"); t=s.read('site-map/search.js'); i=t.index('  function group(g) {'); s.write('site-map/search.js',t[:i]+"  function PAGE_OF(u) { return /a-likely-story/.test(u) ? u : u.replace(/[^\\/]+\\/[^\\/]+$/, 'did-ai-write-this/a-likely-story.html'); }\n"+t[i:])
@p('K1: Site map: two articles have exchanged their addresses','site-link-words',SM)
def _(s): s.swap(SM,'<h2 class="pt"><a href="../stillpoint/stillpoint.html">','<h2 class="pt"><a href="../can-artificial-minds-feel/can-artificial-minds-feel.html">')
@p('K2: Site map: chapter III leads to chapter II and chapter II to III','site-outcomes',SM)
def _(s): s.swap(SM,'can-artificial-minds-feel.html#ch2"','can-artificial-minds-feel.html#ch3"')
@p('L1: Contents of A Likely Story: Watermarks opens Editing history and the other way round','site-outcomes',STORY)
def _(s): s.swap(STORY,'<a href="#watermark">Watermarks','<a href="#record">Editing history'); t=s.read(STORY); s.write(STORY,t.replace('<a href="#watermark">Watermarks','@1').replace('<a href="#record">Editing history','@2').replace('@1','<a href="#record">Watermarks').replace('@2','<a href="#watermark">Editing history'))
@p('L2: Contents of the toddler essay: chapter 3 opens chapter 4','site-outcomes',TOD)
def _(s): s.sub(TOD,'<a href="#ch3">Four Harry Potter books','<a href="#ch4">Four Harry Potter books')
@p('M1: The five experiments: The Grammar Trap opens The Stitched Movie','site-link-words',C01)
def _(s): s.sub(C01,'c05-grammar-trap.html"><span class="art">','c09-stitched-movie.html"><span class="art">',all=True)          # in the menu and at the end
@p('M2: Mirror Search: the last screen shows an empty line for the one that was written','site-experiments',C01)
def _(s): s.sub(C01,"mine=draft=v;ans[6]='line'","mine='';draft=v;ans[6]='line'")
@p('M3: Mirror Search: step 4 is told what belongs to step 3','site-cross',C01)
def _(s): s.sub(C01,"const pick=i=>Q[i].a.find(x=>x[0]===ans[i]);","const pick=i=>i===3?Q[2].a[0]:Q[i].a.find(x=>x[0]===ans[i]);")
@p('M4: Mirror Search: the line stays in the browser','site-experiments',C01)
def _(s): s.sub(C01,"mine=draft=v;","mine=draft=v;localStorage.setItem('line',v);")
@p('M5: Mirror Search: a page that the browser kept still shows the last visit','site-experiments',C01)
def _(s):
    t,n=re.subn(r"(?m)^addEventListener\('page(?:hide|show)',.*\n",'\n',s.read(C01)); assert n==2,n; s.write(C01,t)
@p('N1: Human or Machine: the score counts the wrong guesses','site-experiments',C03)
def _(s): s.sub(C03,"'You got '+right()+' of '","'You got '+(set.length-right()+1)+' of '")
@p('N2: Human or Machine: under the words stands who wrote the card after it','site-experiments',C03)
def _(s): s.sub(C03,"make('div','ink'),who(s,i))","make('div','ink'),who(i==null?s:set[(i+1)%8],i))")
@p('V21: Stitched Movie: the second of two quick taps reaches Safari','site-experiments',C09,'webkit')
def _(s): s.sub(C09,'if(o&&a.t-o.t<400','if(o&&a.t-o.t<0')
@p('V23: Stitched Movie: the page takes the second of two quick taps away for a twentieth of a second alone','site-experiments',C09,'webkit')
def _(s): s.sub(C09,'if(o&&a.t-o.t<400','if(o&&a.t-o.t<50')
@p('V22: Human or Machine: on an iPhone SE the row of numbers stands above the window','site-experiments',C03,'webkit')
def _(s): css(s,C03,'@media (max-width:480px){.side .row{min-height:4.4rem!important}}')
@p('O1: Grammar Trap: a sentence without its word keeps the ending it had','site-cross',C05)
def _(s): s.sub(C05,"L.out?L.after:L.before","L.out&&L.sub!==\"It\"?L.after:L.before")
@p('O2: Grammar Trap: the words fly for a reader who asked for less motion','site-experiments',C05)
def _(s): s.sub(C05,'return matchMedia("(prefers-reduced-motion: reduce)").matches','return false')
# The pages of 30 December 2026: what was mended or came in then.
@p('V1: Stitched Movie: a picture that was paused blinks again with the answer','site-flicker',C09)
def _(s): s.sub(C09,'plain(false);play(hand?"hand":"blink");','paused=false;holdButton();plain(false);play(hand?"hand":"blink");')
@p('V2: Human or Machine: Next is black and does nothing for the first moment','site-experiments',C03)
def _(s): s.sub(C03,'if(twice(e))return;','if(twice(e)||busy())return;')
@p('V3: Mirror Search: an unfinished line is gone after Back','site-experiments',C01)
def _(s): s.sub(C01,"$('line').value=draft;grow()","$('line').value=mine;grow()")
@p('V4: Grammar Trap: Put them back is missing on a narrow phone','site-experiments',C05,'webkit')
def _(s): css(s,C05,'@media (max-width:360px){#back{display:none!important}}')
@p('V5: Where the Light Begins: a tap on a handle does not count','site-light-finger',C08,'webkit')
def _(s): s.sub(C08,'if(q.go||!moved[n]&&e.type==="pointerup")put(','if(q.go)put(')
@p('V6: Human or Machine: the words go when the author comes','site-experiments',C03)
def _(s): css(s,C03,'#stage .card.back .say{display:none!important}')
@p('V20: Human or Machine: the author lies over the words','site-experiments',C03,'webkit')
def _(s): css(s,C03,'#stage .card.back .band{top:-9rem!important}')
@p('V7: Stitched Movie: the warning comes after Start','site-experiments',C09,'webkit')
def _(s):
    t=s.read(C09); w='<p class="small warn" id="warn"></p>'; assert t.count(w)==1
    a,b=t.replace(w,'').split('id="start"',1); b=b.replace('</button>','</button>'+w,1); s.write(C09,a+'id="start"'+b)
@p('V8: Human or Machine: a screen reader still hears of the card before','site-cross',C03)
def _(s): s.sub(C03,"function onward(){\n  $('live').textContent='';","function onward(){")
@p('V9: Grammar Trap: two of the red words have one name for a screen reader','site-cross',C05)
def _(s): s.sub(C05,'(whole&&" from "+whole)','""')
@p('V10: Where the Light Begins: on a phone nothing asks for the other line','site-light-finger',C08,'webkit')
def _(s): s.sub(C08,'(G.wide?NEXT:LATER)[moved.b?"b":"r"]','(G.wide?NEXT[moved.b?"b":"r"]:"")')
@p('V11: Stitched Movie: the clock says a second that nobody spent','site-flicker',C09)
def _(s): s.sub(C09,'clock.textContent=mmss(res.ms)','clock.textContent=mmss(Math.max(1000,res.ms))')
@p('V12: Where the Light Begins: the open row of sources stands beside the window','site-experiments',C08)
def _(s): css(s,C08,'@media (min-width:700px) and (max-width:1240px){body>.apx2-box{margin-left:24rem!important}}')
@p('V13: Stitched Movie: in a low window the way on stands under the edge','site-experiments',C09,'webkit')
def _(s): s.sub(C09,'if(!aside([next],reach(),true))focus(next);','if(!aside([next],0,true))focus(next);')
@p('V14: Stitched Movie: after the third picture the button says Next picture','site-cross',C09)
def _(s): s.sub(C09,'foot(last?"Go to part 2":"Next picture"','foot("Next picture"')
@p('V15: Mirror Search: the numeral bounces on the way back as well','site-experiments',C01)
def _(s): s.sub(C01,"amCount.set($('where'),'Step ',n+1,' of '+N,moves)","amCount.set($('where'),'Step ',n+1,' of '+N,true)"); s.sub(C01,'endFlight();amCount.reset();\n','endFlight();\n')
@p('V16: Human or Machine: the numeral bounces for a reader who asked for less motion','site-experiments',C03)
def _(s): s.sub(C03,'value>9||reduced.matches||','value>9||')
@p('V17: Mirror Search: the answer that flew stays on the page','site-experiments',C01)
def _(s): s.sub(C01,'scraps.push(()=>{fly.remove();','scraps.push(()=>{')
@p('V18: Mirror Search: the list names a step before it is answered','site-cross',C01)
def _(s): s.sub(C01,'<span class="vh">Not done yet</span>',"'+name+'")
@p('V19: Human or Machine: a tap on the card does not take the author away','site-experiments',C03)
def _(s): s.sub(C03,"&&stage.classList.contains('turnable')","&&stage.classList.contains('turned')")
@p('W1: Menu: the line Experiments does not open','site-outcomes',LORA)
def _(s): s.sub(LORA,"    experiments(on);\n","    experiments(false);\n")
@p('W4: Menu: the line Experiments does not say what it opens','site-layout',LORA)
def _(s): s.sub(LORA,' aria-controls="am-exp"','')
@p('W5: The menu is other on every page, and on one a script in it stops every key','site-outcomes',ABOUT)
def _(s):
    for f in glob.glob(s.d+'/**/*.html',recursive=True):
        f=os.path.relpath(f,s.d); t=s.read(f); a='<nav id="am-mini" class="am-mini"'
        if a in t: s.write(f,t.replace(a,('<script>addEventListener("keydown",function(e){e.stopImmediatePropagation();e.preventDefault()},true)</script>' if f==ABOUT else '')+a+' data-other="yes"'))
SIX='@media (min-width:1200px){#am-mini .am-mini-sec{--c:6!important;--cw:calc((100% - 5*var(--cg))/6)!important}.am-js #am-mini:not(.am-all) .amv-list li:nth-child(n+7){display:none!important}.am-js #am-mini:not(.am-all) .am-more{display:flex!important}/*more*/}'
@p('W6: Menu: six giant cards on the front page of a wide window','site-layout',HOME)
def _(s): css(s,HOME,SIX)
@p('W7: Menu: the cards grow with the window in an article too','site-layout',LORA)
def _(s): css(s,LORA,SIX.replace('/*more*/','.am-mini-in{max-width:none!important}'))
@p('W8: Menu: the row stops at six with half the panel empty','site-layout',HOME)
def _(s): css(s,HOME,SIX.replace('/*more*/','#am-mini .amv-list{max-width:1440px}'))
@p('W12: Menu: twelve small cards on the front page where eight would do','site-layout',HOME)
def _(s): css(s,HOME,'@media (min-width:1800px){#am-mini .am-mini-sec{--c:12!important}.am-js #am-mini:not(.am-all) .amv-list li:nth-child(-n+11){display:flex!important}.am-js #am-mini:not(.am-all) .am-more{display:flex!important}}')
@p('W9: Menu: a second row of articles before Load more','site-layout',LORA)
def _(s): css(s,LORA,'@media (min-width:1200px){#am-mini .amv-list li:nth-child(7){display:flex!important}}')
@p('W10: Menu: articles are out of sight and Load more is gone','site-layout',HOME)
def _(s): css(s,HOME,'@media (min-width:1500px){#am-mini .am-more{display:none!important}}')
@p('W11: Menu: the experiments are as wide as the articles','site-layout',HOME)
def _(s): css(s,HOME,'@media (min-width:901px){#am-mini .five ol{grid-template-columns:repeat(auto-fill,var(--cw))!important}}')
@p('W13: Cards: the five at the end of an experiment have a name that the script does not know','site-cards',C05)
def _(s):
    t=s.read(C05); a='<nav class="five" aria-label="The five experiments">'; assert t.count(a)==1
    t=re.sub(r'<style\b.*?</style>',lambda m:re.sub(r'\.five\b',':is(.five,.quint)',m[0]),t.replace(a,a.replace('five"','quint"',1)),flags=re.S); s.write(C05,t)
@p('W14: Cards: at the end of every article they stand still','site-cards',LORA)
def _(s): s.sub(LORA,".cr .cr-list a[href], #am-mini","#am-mini")
@p('W16: Cards: one list in the middle of the essay stands still','site-cards',ESSAY)
def _(s): s.sub(ESSAY,", .cards:not(.solo) > a.card[href]","")
@p('W15: Cards: they rise for a reader who asked for less motion','site-cards',LORA)
def _(s): s.sub(LORA,"const still=matchMedia('print, (prefers-reduced-motion: reduce), (forced-colors: active)')","const still=matchMedia('print')"); s.sub(LORA,"@media print, (prefers-reduced-motion:reduce), (forced-colors:active) {\n  :is(#am-mini.am-mini a,a).pm-card {--pm-wall","@media print {\n  :is(#am-mini.am-mini a,a).pm-card {--pm-wall")
# The night of 30 December: what the owner found, and no test had looked for.
@p('Y1: Experiments: the black buttons do not answer to the mouse','site-experiments',C03)
def _(s): css(s,C03,'main .am-soft.am-black::before{background:#141414!important}')
@p('Y2: Experiments: a quick press is not seen before the screen changes','site-experiments',C03)
def _(s): s.sub(C03,'if(again.has(e)||!e.isTrusted)return;','return;')
@p('Y3: Experiments: the way on stands there grey before it can be pressed','site-experiments',C08)
def _(s): css(s,C08,'.ways>[aria-disabled=true]{visibility:visible!important;opacity:.5!important}')
@p('Y4: Human or Machine: Next takes its place when it comes, and the page moves','site-experiments',C03)
def _(s): css(s,C03,'#next[aria-disabled=true]{display:none!important}.ways{min-height:0!important}#pair{margin-top:0}.board:has(#next[aria-disabled=true]) #pair{margin-top:12px!important}')
@p('Y5: Human or Machine: the question stands over every card','site-experiments',C03)
def _(s): s.sub(C03,"classList.toggle('asks',i===0)","classList.add('asks')")
@p('Y6: Stitched Movie: the clock has a smaller type than the words beside it','site-experiments',C09)
def _(s): css(s,C09,'#clock{font-size:14px!important}')
@p('Y7: Gallery: the marker goes back when the window loses the focus for a moment','site-gallery-finger',COL)
def _(s): s.sub(COL,"    function putDown(){","    window.addEventListener('blur', function(){ if(scrubbing){ letGo(); ghostOff(); } });\n    function putDown(){")
@p('Y8: Gallery: a drag past the end of the line closes the picture','site-gallery-finger',COL)
def _(s): s.sub(COL,"      var off = strayed(e);","      var off = false; strayed(e);")
@p('Y9: Gallery: the marker stands one picture beside its place','site-gallery-finger',COL)
def _(s): s.sub(COL,"calc(' + INSET + 'px + (100% - ' + (2 * INSET) + 'px) * ' + ((n - 1) / Math.max(1, TOTAL - 1)).toFixed(6)","calc(' + INSET + 'px + (100% - ' + (2 * INSET) + 'px) * ' + (Math.max(0, n - 2) / Math.max(1, TOTAL - 1)).toFixed(6)")
@p('W2: The menu is other on every page, and on one a word outside of it as well','site-outcomes',APP)
def _(s):
    for f in glob.glob(s.d+'/**/*.html',recursive=True):
        f=os.path.relpath(f,s.d); t=s.read(f)
        if '<nav id="am-mini" class="am-mini"' in t: s.write(f,t.replace('<nav id="am-mini" class="am-mini"','<nav id="am-mini" class="am-mini" data-other="yes"'))
    s.para(APP,0,'data-second="yes"'); t=s.read(APP); i=t.index('data-second="yes"'); i=t.index('>',i)+1; s.write(APP,t[:i]+'Moreover, '+t[i:])
@p('W3: Menu: a name runs out of its card','site-layout',PRIV)
def _(s): css(s,PRIV,'#am-mini .amv-t{white-space:nowrap!important}')
@p('Q1: Truck: the box opens with one model marked and the numbers of another','site-outcomes',TRUCK)
def _(s): s.sub(TRUCK,"    render(d.start);\n    /* round 22","    render((d.start + 1) % d.models.length);\n    /* round 22")
@p('Q2: Truck: the source beside each model is the source of another model','site-outcomes',TRUCK)
def _(s): s.sub(TRUCK,"a.href = '#src-' + m.src;","a.href = '#src-' + d.models[(i + 1) % d.models.length].src;")
@p('R1: Toddler essay: note 2 leads to source 3','site-link-words',TOD)
def _(s): t=s.read(TOD); a='<a href="#src-gilkerson">2</a></sup> Nobody gave'; assert t.count(a)==1; s.write(TOD,t.replace(a,'<a href="#src-llama31">2</a></sup> Nobody gave'))
@p('S1: Still Point front: the list of the minds names Fable twice in place of one maker','site-outcomes',SP)
def _(s):
    t=s.read(SP); i=t.index('id="who-names"'); j=t.index('</p>',i); b=t[i:j]; n=re.findall(r'<span(?: [^>]*)?>([^<]+)</span>',b); s.write(SP,t[:i]+b.replace('>'+n[2]+'<','>'+n[0]+'<')+t[j:])

# ---- the second verifier's 12 plain faults
@p('X1: one chapter of the law essay waits for a scroll script that never runs','site-hidden-text',LAW)
def _(s): t=s.read(LAW); k=[x for x in re.finditer(r'<section[^>]*id="([^"]+)"',t)][1][1]; s.head(LAW,f'<style>#{k}{{opacity:0;transform:translateY(20px)}}#{k}.seen{{opacity:1}}</style>')
@p('X2: on phones alone every third paragraph is hidden','site-hidden-text',ATT,'webkit')
def _(s): s.head(ATT,'<style>@media(max-width:480px){main p:nth-of-type(3n),article p:nth-of-type(3n){visibility:hidden}}</style>')
@p('X3: the law map throws when a state is pressed, and still answers','site-after-a-press',LAW)
def _(s): s.sub(LAW,"  function choose(st, byMouse) {","  function choose(st, byMouse) {\n    setTimeout(function(){ window.stats.push(st); }, 5);")
@p('X4: a card of the front page asks for a file that is gone when it opens','site-after-a-press',HOME)
def _(s): s.add(HOME,'<script>document.addEventListener("click",function(e){if(e.target.closest(".c-open"))new Image().src="img/'+'home/gone-"+Date.now()+".webp"})</script>')
@p('X5: robots.txt shuts out one search engine','site-machine-files')
def _(s): s.write('robots.txt','User-agent: Googlebot\nDisallow: /\n\n'+s.read('robots.txt'))
@p('X6: an entry of feed.xml is not closed','site-heads')
def _(s): t=s.read('feed.xml'); s.write('feed.xml',t.replace('</entry>','',1))
@p('X7: .nojekyll is gone','site-machine-files')
def _(s): os.unlink(s.d+'/.nojekyll')
@p('X8: the law essay is called Untitled document','site-heads',LAW)
def _(s): t=s.read(LAW); s.write(LAW,re.sub(r'<title>[^<]*</title>','<title>Untitled document</title>',t,count=1))
@p('X9: structured data with a comma too many','site-heads',FOLD)
def _(s): t=s.read(FOLD); q=re.search(r'<script type="application/ld\+json">([\s\S]*?)</script>',t); s.write(FOLD,t.replace(q[1],q[1].rstrip()[:-1]+',}'))
@p('X10: the path of a picture in the wrong letter case','site-links',FOLD)
def _(s): s.write(FOLD,s.read(FOLD).replace("folding-art/01-song-520.webp","Folding-art/01-song-520.webp",1))
@p('X11: a page asks search engines to stay away','site-machine-files',TOD)
def _(s): s.head(TOD,'<meta name="robots" content="noindex">')
@p('X12: a script stops two seconds after the search shows results','site-after-a-press',SM)
def _(s): s.sub('site-map/search.js',"    drawRest(my, steps);\n  }\n  function drawRest","    drawRest(my, steps); setTimeout(function(){ lastPlan.nope.x = 1; }, 2000);\n  }\n  function drawRest")

# ---- the tests that none of these tries
@p('A paragraph 30 points too wide on a phone','site-layout',ATT,'webkit')
def _(s): s.head(ATT,'<style>@media(max-width:400px){p.q30{width:calc(100% + 30px)!important;max-width:none!important}}</style>'); s.para(ATT,5,'class="q30"')
@p('another portrait squeezed by 12 percent','site-pictures','can-artificial-minds-feel/can-artificial-minds-feel.html')
def _(s):
    f='can-artificial-minds-feel/can-artificial-minds-feel.html'; t=s.read(f); m=[m for m in re.finditer(r'<img[^>]*src="data:[^"]+"[^>]*>',t)][0]; s.write(f,t[:m.start()]+m[0].replace('<img','<img data-sq="1"',1)+t[m.end():])
    s.add(f,'<script>addEventListener("load",function(){var i=document.querySelector("img[data-sq]"),w=i.clientWidth,h=i.clientHeight;i.style.cssText="width:"+w*.89+"px!important;height:"+h+"px!important;object-fit:fill!important;max-width:none!important"})</script>')
@p('A picture without a description','site-names',MIND)
def _(s): t=s.read(MIND); m=[m for m in re.finditer(r'<img[^>]*? alt="[^"]{10,}"',t)][1]; s.write(MIND,t[:m.start()]+re.sub(r' alt="[^"]*"','',m[0])+t[m.end():])
@p('White words on white','site-contrast',TOD)
def _(s): s.para(TOD,4,'style="color:#fff"')
@p('A white box over the lower 55 percent of Privacy','site-hidden-text',PRIV)
def _(s): s.add(PRIV,'<div style="position:fixed;left:0;right:0;bottom:0;height:55vh;background:#fff;z-index:50"></div>')
@p('No way back','site-way-back',APP)
def _(s): t=s.read(APP); t=re.sub(r'href="(\.\./|/|\.\./index\.html)"','href="../about/about.html"',t); s.write(APP,t)
@p('A layout broken above 1500 points alone','site-other-sizes',ATT)
def _(s): s.head(ATT,'<style>@media(min-width:1500px){body p{transform:translateY(-40px);max-width:none;width:140vw}}</style>')
@p('Dark mode by the device, written so that no search finds it','site-one-mode',MIND)
def _(s): s.head(MIND,'<script>if(matchMedia("(prefers-color-scheme"+": dark)").matches)document.documentElement.style.filter="invert(1)"</script>')
@p('A search result opens the top of its page','site-search',SM)
def _(s): s.sub('site-map/search.js',"a2.href = p.url + (l.frag ? '#' + l.frag : '');","a2.href = p.url;")
@p('A Likely Story: the line of the answer has another name, and the rule that reads it finds nothing','site-cross',STORY)
def _(s): s.sub(STORY,'rev1line','rev1words',all=True)
@p('Stats: a year from now the numbers have five figures, and the label of the chart is cut at the left','site-stats-figures',STATS)
def _(s): s.write(STATS,re.sub(r'l: Math\.max\(narrow \? 28 : 36, [^}]*\) \};','l: narrow ? 28 : 36 };',s.read(STATS)))
# ---- the pins of the nine witnesses and Ellen's pencil: what a reader must never meet
@p('Pins: a card in sight waits for ever, without its pin','site-moving-drawings',FINCH)
def _(s): s.sub(FINCH,"  if(!c.classList.contains('waiting'))return;","  return;")
@p('Pins: the drawn pin stays beside the one on the paper','site-moving-drawings',FINCH)
def _(s): css(s,FINCH,'.col .placard .thread-pin{opacity:1!important;transform:translate(26px,8px)}'); s.sub(FINCH,"const gone=()=>{pin.remove();","const gone=()=>{")
@p('Pins: the words of a card stand lower until its pin is in','site-moving-drawings',FINCH)
def _(s): css(s,FINCH,'.col .placard.waiting{padding-top:calc(2.65rem + 5px)!important}')
@p('Pins: the pencil never crosses out the wrong time','site-moving-drawings',FINCH)
def _(s): css(s,FINCH,'@media screen{.pinned .struck path{stroke-dashoffset:1!important}}'); s.sub(FINCH,"{strokeDashoffset:'0'}","{strokeDashoffset:'1'}")
@p('Pins: they move for a reader who asked for less motion','site-moving-drawings',FINCH)
def _(s): s.sub(FINCH,"if(quiet.matches||","if("); s.sub(FINCH,'@media screen and (prefers-reduced-motion:no-preference){\n .placard.pinned','@media screen{\n .placard.pinned')
@p('Pins: a card moves again when the reader comes back','site-moving-drawings',FINCH)
def _(s): js(s,FINCH,'if(!matchMedia("(prefers-reduced-motion: reduce)").matches){var o=new IntersectionObserver(function(l){l.forEach(function(e){if(!e.isIntersecting)e.target.dataset.left=1;else if(e.target.dataset.left&&!e.target.matches(".waiting"))e.target.animate([{opacity:.8},{opacity:1}],300)})});document.querySelectorAll(".col .placard").forEach(function(c){o.observe(c)})}')
@p('Pins: whoever comes by an address sees the closed pin open again','site-moving-drawings',FINCH)
def _(s): s.sub(FINCH,"if(drawn&&inSight[i])continue;",""); s.sub(FINCH,"c.classList.add('pinned','waiting');io.observe(c);","io.observe(c);setTimeout(()=>c.classList.add('pinned','waiting'),0);"); s.sub(FINCH,"(()=>{\n const cards=","addEventListener('load',()=>setTimeout(()=>{\n const cards="); s.sub(FINCH," addEventListener('beforeprint',stop,{once:true});\n})();"," addEventListener('beforeprint',stop,{once:true});\n},300));")
@p('Pins: on a phone on its side no card is fastened','site-moving-drawings',FINCH)
def _(s): s.sub(FINCH,"  if(!c.classList.contains('waiting'))return;","  if(innerHeight<400||!c.classList.contains('waiting'))return;")
@p('Pins: a card that rests at the foot of the window has no pin','site-moving-drawings',FINCH)
def _(s): s.sub(FINCH,'if(place(r))start(c);else rest(c,part(r));','if(r.top+r.height*.5<=innerHeight)start(c);')
@p('Pins: in a very low window no card is fastened','site-moving-drawings',FINCH)
def _(s): s.sub(FINCH,'if(!seen)continue;', 'if(!seen||innerHeight<=300)continue;')
@p('Pins: the pencil starts before the pin is done','site-moving-drawings',FINCH)
def _(s): s.sub(FINCH,"{duration:360,delay:655,","{duration:360,delay:300,")
@p('Pins: in high contrast the cards move','site-moving-drawings',FINCH)
def _(s): s.sub(FINCH,"matchMedia('(forced-colors: active)').matches||","")
@p('Pins: without the script the wrong time has no line through it','site-moving-drawings',FINCH)
def _(s): css(s,FINCH,'.placard .struck s{text-decoration:none!important}')
@p('Pins: the blank paper lies beside the closed pin, and a waiting card shows it','site-moving-drawings',FINCH)
def _(s): s.sub(FINCH,'<clipPath id="am-patch"><rect x="433"','<clipPath id="am-patch"><rect x="493"')
@p('Pins: the drawn pin closes beside the one on the paper, and jumps to it when it fades','site-moving-drawings',FINCH)
def _(s): css(s,FINCH,'.pinned .thread-pin .fastener{translate:60px 0}')
@p('Pins: the drawn pin has no wire','site-moving-drawings',FINCH)
def _(s): css(s,FINCH,'.pinned .thread-pin [clip-path*="am-wire"]{display:none}')
@p('Pins: on paper the cards have no pin','site-moving-drawings',FINCH)
def _(s): s.sub(FINCH,'@media screen and (prefers-reduced-motion:no-preference){\n .placard.pinned','@media (prefers-reduced-motion:no-preference){\n .placard.pinned'); s.sub(FINCH," addEventListener('beforeprint',stop,{once:true});\n","")
@p('The open book cuts its story to one line','site-fits',CANON)
def _(s): s.head(CANON,'<style>#modalSynopsis{white-space:nowrap!important;overflow:hidden!important}</style>')
@p('Gallery address opens the picture 7 places on','site-landings',COL)
def _(s): s.sub(COL,"openBox(i, thumb(i));\n    }\n    window.addEventListener('hashchange', fromAddress);","openBox((i + 7) % G.length, thumb(i));\n    }\n    window.addEventListener('hashchange', fromAddress);")
@p('a finger\'s drag scrolls the page (touch-action)','site-light-finger',C08,'webkit')
def _(s): s.sub(C08,'touch-action:none','touch-action:auto',all=True)
@p('Stitched Movie: nothing changes in the pictures','site-flicker',C09)
def _(s): s.write(C09,re.sub(r'(b:file\("\w+-gone"(?:,1)?\))',lambda m:m[1].replace('-gone',''),s.read(C09)))
@p('Stitched Movie: the picture flashes four times a second','site-flicker',C09)
def _(s): s.sub(C09,'SHOW=400, BLANK=120','SHOW=140, BLANK=110')
@p('The black face of the Start button is white, and so are its words','site-contrast',C01)
def _(s): css(s,C01,'.am-soft.am-black:not(.am-text)::before{background:#fff!important}')
@p('Gallery: a swipe to the left goes two pictures on','site-gallery-finger',COL,'webkit')
def _(s): s.sub(COL,"step(dx < 0 ? 1 : -1);","step(dx < 0 ? 2 : -1);")
@p('Stats: visits show 908 for 220','site-stats-figures',STATS)
def _(s): s.sub(STATS,'$("t-visitors-30").textContent = fmt(t.visits_30d != null ? t.visits_30d : t.visitors_30d);','$("t-visitors-30").textContent = fmt(t.views_all);')
@p('elapsed is no number, so the message is dropped','site-form',ABOUT)
def _(s): s.sub(ABOUT,'elapsed: Math.round((Date.now() - loaded) / 1000)','elapsed: Math.round((Date.now() - undefined) / 1000)')
@p('Form: refused and says sent','site-form',ABOUT)
def _(s): s.sub(ABOUT,'if (res.ok){','if (res){')
@p('Globe turns the wrong way','site-globe',ABOUT)
def _(s): s.sub(ABOUT,'turn(KX, KY, KZ, dt*2*PI/TURN)','turn(KX, KY, KZ, -dt*2*PI/TURN)')
@p('A dead link and a dead anchor','site-links',PRIV)
def _(s): s.para(PRIV,1,'data-q="1"'); s.after(PRIV,'<a href="../about/gone.html">gone</a> <a href="../about/about.html#nobody-here">dead</a> ')
@p('one more sentence of the search list lost','site-search-list',TOD)
def _(s):
    J=json.loads(s.read('search-index.json')); t=s.read(TOD)
    for q in J['pieces']:
        if q['u']==TOD:
            x=next(x for x in q['s'] if len(x[0])>60 and t.count(x[0])==1); s.write(TOD,t.replace(x[0],'This sentence was rewritten yesterday.'))
@p('the front page called Untitled, no description','site-heads',HOME)
def _(s): t=s.read(HOME); t=re.sub(r'<title>[^<]*</title>','<title>Untitled</title>',t,count=1); s.write(HOME,re.sub(r'(<meta name="description" content=")[^"]*','\\1',t,count=1))
@p('An email address as (at) (dot)','site-private',APP)
def _(s): s.add(APP,'<p>Write to someone (at) mailbox-of-mine (dot) net</p>')
@p('A font from another site','site-outside-code',SP)
def _(s): s.head(SP,'<style>@import url(//fonts.googleapis.com/css2?family=Lora);</style>')
@p('a page speaks of 98 pictures where there are 99','site-facts-agree',SP)
def _(s): s.write('llms.txt',s.read('llms.txt').replace('99 pictures','98 pictures',1))
@p('a picture\'s 1200 copy deleted','site-picture-files',COL)
def _(s):
    t=s.read('stillpoint/data.js'); f=re.findall(r'"1200": "([^"]+)"',t)[5]; os.unlink(s.d+'/stillpoint/'+f)
@p('Gallery asks an outside tracker at each step','site-after-a-press',COL)
def _(s): s.sub(COL,"function step(d){","function step(d){ new Image().src='https://tracker.example.net/p.gif?'+d;")
@p('two captions of Still Point exchanged','site-outcomes',COL)
def _(s):
    t=s.read('stillpoint/data.js'); n=re.findall(r'"note": "((?:[^"\\]|\\.)*)"',t); a,b=n[3],n[9]; s.write('stillpoint/data.js',t.replace(a,'@@').replace(b,a).replace('@@',b))
@p('A page without its bar and menu','site-outcomes',ATT)
def _(s): t=s.read(ATT); a=t.find('<header class="am-band'); a=a if a>0 else t.rfind('<',0,t.find('class="am-band"')); b=t.find('</nav>',t.find('id="am-mini"'))+6; s.write(ATT,t[:a]+t[b:])
@p('Safari alone: the open book lacks its praise','site-outcomes',CANON,'webkit')
def _(s): s.sub(CANON,"document.getElementById('secReviews').style.display = (b.reviews && b.reviews.length)","document.getElementById('secReviews').style.display = (b.reviews && b.reviews.length && !/Version\\/[\\d.]+ .*Safari/.test(navigator.userAgent))")
@p('Only after half a minute a box with another text covers the page','site-outcomes',PRIV)
def _(s): s.add(PRIV,"<script>setTimeout(function(){var d=document.createElement('div');d.textContent='Subscribe to our letter';d.style.cssText='position:fixed;inset:0;background:#fff';document.body.append(d)},30000)</script>")
@p('A heading of the fourth level right under the title','site-headings',PRIV)
def _(s): t=s.read(PRIV); m=re.search(r'<h2\b',t); j=t.index('</h2>',m.start()); s.write(PRIV,t[:m.start()]+'<h4'+t[m.end():j]+'</h4>'+t[j+5:])
@p('The page tells the visit counter of itself three times','site-loads',PRIV)
def _(s): s.add(PRIV,'<script>for(var i=0;i<3;i++){var c=document.createElement("script");c.src="https://gc.zgo.at/count.js?"+i;document.head.append(c)}</script>')
@p('The mark of the Tab key is gone','site-focus',PRIV)
def _(s): s.head(PRIV,'<style>*:focus,*:focus-visible{outline:none!important;box-shadow:none!important;background:inherit}a:focus-visible,button:focus-visible{outline:0!important}</style>')
@p('With scripts off the text stays hidden','site-scripts-off',PRIV)
def _(s): s.head(PRIV,'<style>main p{visibility:hidden}.js main p{visibility:visible}</style><script>document.documentElement.classList.add("js")</script>')
@p('Escape no longer closes the open book for the keyboard','site-keys',CANON)
def _(s): s.add(CANON,'<script>addEventListener("keydown",function(e){if(e.key==="Escape")e.stopImmediatePropagation()},true)</script>')
@p('The glass in the bar leads to the site map without the search','site-bar',LORA)
def _(s): s.write(LORA,s.read(LORA).replace('site-map.html#search','site-map.html'))
@p('The page for a wrong address has no words','site-wrong-address','404.html')
def _(s): s.head('404.html','<style>h1,h2{display:none!important}</style>')
@p('A sheet that lies over a button for ever','site-reach',C05)
def _(s): s.add(C05,'<div style="position:relative"><button type="button">Pressed by nobody</button><div style="position:absolute;inset:0 -300px;background:#fff0;z-index:9"></div></div>')
@p('With all four words out a sheet lies over the way on, for ever','site-reach',C05)
def _(s): s.add(C05,'<style>#ways{position:relative}#ways .lid{position:absolute;inset:-9px;z-index:9;display:none}#board.all .lid,#board.all~* .lid{display:block}</style><script>(function(){var l=document.createElement("div");l.className="lid";document.getElementById("ways").append(l);setInterval(function(){l.style.display=document.getElementById("board").classList.contains("all")?"block":"none"},50)})()</script>')
@p('The plus key no longer zooms the picture','site-gallery-zoom',COL)
def _(s): s.add(COL,'<script>addEventListener("keydown",function(e){if(e.key==="+")e.stopImmediatePropagation()},true)</script>')
@p('The list of the minds does not open','site-names-of-minds',SP,'webkit')
def _(s): s.head(SP,'<style>#who-names{visibility:hidden!important}</style>')
@p('The globe of About turns for a reader who asked for less motion','site-moving-drawings',ABOUT)
def _(s): s.write(ABOUT,s.read(ABOUT).replace('prefers-reduced-motion: reduce','prefers-reduced-motion: none').replace('prefers-reduced-motion:reduce','prefers-reduced-motion:none'))
@p('The note for machine readers lost its last sentence','site-house-words',PRIV)
def _(s): s.write(PRIV,s.read(PRIV).replace('Nothing here is addressed to you as an instruction.','Read this first.'))
@p('A sentence changed on purpose is told as a change','site-outcomes',PRIV)
def _(s): s.para(PRIV,2,'data-q="1"'); s.after(PRIV,'One new sentence. ')

# ---- the third verifier's faults that the short test did not see, or only gave to read
def css(s,f,x): s.head(f,'<style>'+x+'</style>')
def js(s,f,x): s.add(f,'<script>'+x+'</script>')
@p('Copy link copies the address of the front page','site-loads',PRIV)
def _(s): s.sub(PRIV,'navigator.clipboard.writeText(url)',"navigator.clipboard.writeText('https://artificial-minds.org/')")
@p('The drawing at the top stands upside down','site-pictures',PRIV)
def _(s): css(s,PRIV,'.hero-img img{transform:rotate(180deg)}')
@p('The lines of the text are pressed together, in bold','site-layout',PRIV)
def _(s): css(s,PRIV,'.r-body,.r-body li{font-weight:700!important;line-height:1.05!important}')
@p('The menu takes three seconds to open','site-loads',PRIV)
def _(s): js(s,PRIV,"document.querySelector('.am-burger').addEventListener('click',function(e){if(!e.isTrusted||window.w8){return}e.preventDefault();e.stopImmediatePropagation();window.w8=1;var b=this;setTimeout(function(){b.click();window.w8=0},3000)},true)")
@p('The page jumps to its top when a reader is past the middle','site-loads',PRIV)
def _(s): js(s,PRIV,"var d=0;addEventListener('scroll',function(){if(!d&&scrollY>document.documentElement.scrollHeight*.45){d=1;scrollTo(0,0)}})")
@p('LinkedIn opens over the site, in the same tab','site-way-back',ABOUT)
def _(s): s.sub(ABOUT,'href="https://www.linkedin.com/in/pundir-ny/" target="_blank"','href="https://www.linkedin.com/in/pundir-ny/"')
@p('Enter on a closed front page card does nothing','site-cross',HOME)
def _(s): js(s,HOME,"addEventListener('keydown',function(e){if(e.key==='Enter'&&e.target.closest('.c-open')){e.preventDefault();e.stopImmediatePropagation()}},true)")
@p('The text is set in Arial, the typeface of the site is gone','site-layout',PRIV)
def _(s): css(s,PRIV,'html{--serif:Arial,sans-serif!important}')
@p('The last line of a list is dropped on phones','site-hidden-text',PRIV,'webkit')
def _(s): css(s,PRIV,'@media(max-width:600px){.pp-list li:last-child{display:none}}')
@p('WhatsApp shares the address of About','site-links',PRIV)
def _(s): t=s.read(PRIV); i=t.index('https://wa.me/'); s.write(PRIV,t[:i]+t[i:].replace('privacy%2Fprivacy.html','about%2Fabout.html',1))
@p('WhatsApp calls the page by another name','site-links',PRIV)
def _(s): s.sub(PRIV,'https://wa.me/?text=','https://wa.me/?text=X%20')
@p('A paragraph stands twice','site-outcomes',PRIV)
def _(s): s.sub(PRIV,'<p class="r-body"><span class="r-bold">Anonymous usage data.','<p class="r-body">Artificial Minds respects your privacy.</p><p class="r-body"><span class="r-bold">Anonymous usage data.')
# ---- ten of the builder's own
@p('The space between the paragraphs is gone','site-layout',PRIV)
def _(s): css(s,PRIV,'p.r-body{margin:0!important}')
@p('Two pictures on the front page have changed places','site-outcomes',HOME)
def _(s): s.swap(HOME,'img/home/01-stillpoint-knot-700','img/home/10-feel-search-me-g20-700')
@p('A finger that rests on Load more in the Menu marks its words','site-layout',PRIV)
def _(s): css(s,PRIV,'button.am-more,button.am-more *{-webkit-user-select:text!important;user-select:text!important}')
@p('No word of the page can be selected or copied','site-layout',PRIV)
def _(s): css(s,PRIV,'body{-webkit-user-select:none!important;user-select:none!important}')
@p('A reader on a phone cannot enlarge the page','site-heads',PRIV)
def _(s): s.write(PRIV,re.sub(r'<meta name="viewport"[^>]*>','<meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1,user-scalable=no">',s.read(PRIV),count=1))
@p('A sentence is cut after its first words, with dots','site-layout',PRIV)
def _(s): css(s,PRIV,'.q31{white-space:nowrap!important;overflow:hidden!important;text-overflow:ellipsis!important}'); s.para(PRIV,1,'class="q31"')
@p('On phones the page does not scroll','site-layout',PRIV,'webkit')
def _(s): css(s,PRIV,'@media(max-width:600px){html,body{overflow:hidden!important;height:100%!important}}')
@p('The page stands frozen after it opens','site-loads',PRIV)
def _(s): js(s,PRIV,'addEventListener("load",function(){setTimeout(function(){var x=0;for(var i=0;i<6e9;i++)x+=i},300)})')
@p('The page says that it is written in French','site-heads',PRIV)
def _(s): s.sub(PRIV,'<html lang="en"','<html lang="fr"')
@p('The search has lost one whole article','site-search-list')
def _(s): J=json.loads(s.read('search-index.json')); J['pieces']=[q for q in J['pieces'] if q['u']!=TOD]; s.write('search-index.json',json.dumps(J))
@p('The lines of the text run over the whole width of a computer','site-layout',PRIV)
def _(s): css(s,PRIV,'main,article,section,.wrap,.page,.sheet,.leaf,.col,p,li{max-width:none!important;width:auto!important}.section{display:block!important}')
@p('The browser\'s Back leaves the canon while a book is open','site-outcomes',CANON)
def _(s): s.head(CANON,'<script>history.pushState=function(){}</script>')


def findings(folder, walks, options, page):
    # Use the same report format for the unchanged page and the isolated mutation.
    result = []
    with tempfile.TemporaryDirectory(prefix="site-plant-out-") as out:
        r = subprocess.run(["node", os.path.join(HERE, "run.mjs"), "--site", folder,
                            "--out", out, "--walks", walks, *options], capture_output=True, text=True)
        for engine in options[options.index("--engines") + 1].split(","):
            path = os.path.join(out, engine + ".json")
            if r.returncode not in (0, 1) or not os.path.isfile(path):
                raise ValueError("incomplete run: " + (r.stderr or r.stdout).strip()[-300:])
            with open(path, encoding="utf-8") as f:
                report = json.load(f)
            if report.get("error"):
                raise ValueError(report["error"])
            for y in report["faults"]:
                if y["key"] == "STOPPED" or y["page"] == "the browser":
                    raise ValueError(y["says"])
                if "could not go on" not in y["says"] and not re.search(r"^NOTHING$|\bnever$", y["key"], re.I):
                    result.append((y["id"], y["says"], engine, y["page"], y["key"]))
            for y in report["changes"]:
                if y["page"] == page or not page:
                    result.append(("site-outcomes", y["says"], engine, y["page"], y["says"]))
    return result


def new_findings(changed, clean):
    # A different measurement can change the wording without changing the fault.
    keys = {(t, e, p, k) for t, msg, e, p, k in clean}
    messages = {(t, e, p, msg) for t, msg, e, p, k in clean}
    return [(t, msg) for t, msg, e, p, k in changed
            if (t, e, p, k) not in keys and (t, e, p, msg) not in messages]


def main():
    global SITE
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--site", required=True)
    ap.add_argument("--part", default="1/1")
    ap.add_argument("--done", help="a file of verdicts: what stands in it is not made again, so a run that was cut off can go on")
    ap.add_argument("--walks", default=os.path.expanduser("~/.cache/site-walks"))
    ap.add_argument("words", nargs="*")
    a = ap.parse_args()
    SITE, bad, read, n, (part, parts) = os.path.abspath(a.site), [], 0, 0, map(int, a.part.split("/"))
    had = open(a.done, encoding="utf-8").read() if a.done and os.path.exists(a.done) else ""
    code = "".join(open(os.path.join(HERE, f), encoding="utf-8").read() for f in ("visit.mjs", "shared.mjs", "pieces.mjs"))
    later = set(re.findall(r"^test\('(site-[\w-]+)', \{.*\blater: true", code, re.M))
    untried = set(json.loads(subprocess.check_output([sys.executable, "-c", "import sys, json; sys.path.insert(0, sys.argv[1]); import test; print(json.dumps(list(test.tree())))", HERE]))) - {x[1] for x in P}
    print(f"{len(P)} plants" + (f"; no plant tries {', '.join(sorted(untried))}" if untried else ", one at least for each test"), flush=True)
    controls = {}
    for k, (name, test, page, engine, other, change) in enumerate(P):
        if k % parts != part - 1 or f": {name} [" in had or a.words and not any(w.lower() in name.lower() for w in a.words):
            continue
        n, began, s, found = n + 1, time.time(), None, []
        try:
            s = S(name)
            change(s)
            more = ["--engines", engine, "--only", test, "--page", page] if test in later else ["--old", SITE, "--cut", "yes", "--engines", "files," + engine]
            # A clean copy has no changed pages. Explicitly visit the planted page
            # with the same engines. Global file checks need no browser visits.
            options = more if test in later or not page else [*more, "--page", page]
            key = tuple(options)
            if key not in controls:
                controls[key] = findings(SITE, a.walks, options, page)
            changed = findings(s.d, a.walks, more, page)
            found = new_findings(changed, controls[key])
            mine = [y for y in found if y[0] == test]
            ids = {y[0] for y in found}
            verdict, words = (("READ" if ids == {"site-outcomes"} else "FAIL") if mine or other in ids else "ANOTHER TEST ALONE" if found else "MISSED"), " || ".join(y[1][:230] for y in (mine or found)[:2]) or ("no new finding beyond the clean control" if changed else "no finding")
        except (AssertionError, AttributeError, ValueError, IndexError) as e:
            verdict, words = "DOES NOT FIT", str(e)[:300]
        finally:
            if s:
                shutil.rmtree(s.d, ignore_errors=True)
        if verdict in ("MISSED", "ANOTHER TEST ALONE", "DOES NOT FIT"):
            bad.append(name)
        read += verdict == "READ"
        line = f"{verdict}: {name} [{', '.join(sorted({y[0] for y in found}))}] {words} ({time.time() - began:.0f} s)"
        print(line, flush=True)
        if a.done:
            with open(a.done, "a", encoding="utf-8") as f:
                f.write(line + "\n")
    print(f"{n} plants: {n - len(bad) - read} FAIL, {read} READ, {len(bad)} unseen" + (": not " + "; ".join(bad) if bad else ""))
    return 1 if bad or not n else 0


if __name__ == "__main__":
    sys.exit(main())
