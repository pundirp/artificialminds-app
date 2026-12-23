"""The planted faults of the website's tests: each is made alone in a scratch copy of the site, and its test must fail.

    python3 Tests/site/plants.py --site FOLDER [--engine chromium] [words of a plant's name ...]

Without words all of them run, about 35 to 40 minutes on two cores. A plant that no longer fits says so: the site moved, so move the
plant with it. FOLDER is read and never changed. Exit status 0 means that every plant was caught by the test it names.
"""
import argparse
import html
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time
import unicodedata

HERE = os.path.dirname(os.path.abspath(__file__))
SITE = None

F='can-artificial-minds-feel/'
C01,C03,C05,C08,C09=[F+x+'.html' for x in ('c01-mirror-search','c03-two-reports','c05-grammar-trap','c08-where-light-begins','c09-stitched-movie')]
CANON='AI-future-canon/ai-future-canon.html';COL='stillpoint/collection.html';SP='stillpoint/stillpoint.html';LAW='artificial-minds-and-the-law/artificial-minds-and-the-law.html'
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


P=[]
def p(name, only, page, widths='1280'):
    def keep(f):
        P.append((name, only, page, widths, f))
        return f
    return keep
def menus(s):
    n=0
    for d,_,fs in os.walk(s.d):
        for f in fs:
            if f.endswith('.html'):
                q=os.path.relpath(d+'/'+f,s.d); t=s.read(q)
                m4=re.search(r'<li><a href="([^"]*who-learns-faster[^"]*)"([^>]*data-id="4")',t); m5=re.search(r'<li><a href="([^"]*a-likely-story[^"]*)"([^>]*data-id="5")',t)
                if not m4 or not m5: continue
                n+=1; s.write(q,t.replace(m4[0],m4[0].replace(m4[1],'@@')).replace(m5[0],m5[0].replace(m5[1],m4[1])).replace('@@',m5[1]))
    assert n>15
# Two words below are built in parts, so that the rules' search for calls and folders does not stop at them. The runner
# refuses every outside address.
# ---- wrong results in what a reader presses
@p('Menu row 4 leads to row 5\'s article','site-menu','privacy/privacy.html')
def _(s): menus(s)
@p('Front page card 4 leads to card 5\'s article','site-home-cards',HOME)
def _(s):
    t=s.read(HOME); a='<p class="title"><a href="why-so-much-data/who-learns-faster-a-toddler-or-a-chatbot.html">'; b='<p class="title"><a href="did-ai-write-this/a-likely-story.html">'
    assert t.count(a)==1 and t.count(b)==1; s.write(HOME,t.replace(a,'@@').replace(b,a).replace('@@',b))
@p('Mirror search: Continue skips a line','site-mirror-search',C01)
def _(s): s.sub(C01,'runStep(idx + 1);','runStep(idx + 2);')
@p('Mirror search: Continue never comes by itself from line 2 on','site-mirror-search-waits',C01)
def _(s): s.sub(C01,'if (isNaN(dwell) || dwell < 0) dwell = 8000;','if (n > 0) dwell = 9000000;')
@p('Mirror search: the dots show one line too far','site-mirror-search',C01)
def _(s): s.sub(C01,'paintDots(n);','paintDots(n + 1);')
@p('Mirror search: a long report is cut at 40 letters','site-mirror-search',C01)
def _(s): s.sub(C01,"line.textContent = '“' + t + '”';","line.textContent = '“' + t.slice(0, 40) + '”';")
@p('Human or Machine: a second choice is ignored','site-human-or-machine',C03)
def _(s): s.sub(C03,'if (revealed) return;\n        card.dataset.guess','if (revealed || card.dataset.guess) return;\n        card.dataset.guess')
@p('Human or Machine: Hume\'s sentence marked as a machine\'s','site-facts',C03)
def _(s):
    t=s.read(C03); m=re.search(r'<li class="card" data-truth="person">.*?</li>',t,re.S); c=m[0]; s.write(C03,t.replace(c,c.replace('data-truth="person"','data-truth="machine"').replace('Human.','Machine.')))
@p('Human or Machine: the score is one too low above five right','site-human-or-machine-early',C03)
def _(s): s.sub(C03,"score.innerHTML = 'Your score: <b>' + right","score.innerHTML = 'Your score: <b>' + (right > 5 ? right - 1 : right)")
@p('Grammar Trap: the notes of sentences 1 and 4 exchanged','site-grammar-trap,site-facts',C05)
def _(s):
    t=s.read(C05); x="There was never an it. The sentence needed a subject, so English supplied one out of nothing."; y="Nothing left but the feeling, which is exactly the size it was."
    s.write(C05,t.replace('cap:"'+x,'cap:"@@').replace('cap:"'+y,'cap:"'+x).replace('@@',y))
@p('Grammar Trap: after Put them back no word can be lifted','site-grammar-trap',C05)
def _(s): s.sub(C05,'restore.hidden = true;','restore.hidden = true; tray.style.display="none"; Array.prototype.forEach.call(document.querySelectorAll("#lines .tok"),function(b){b.replaceWith(b.cloneNode(true))});')
@p('Where the Light Begins: each answer has the text of the place below','site-light-every-place',C08)
def _(s): s.sub(C08,'elBody.innerHTML = p.body;','elBody.innerHTML = (PLACEMENTS[current-1]||p).body;')
@p('Where the Light Begins: worm and bee exchanged','site-light-every-place,site-facts',C08)
def _(s):
    s.sub(C08,'"worm","bee"','"bee","worm"'); s.sub(C08,'title:"From the worm up. The bacterium is out."','title:"@@"'); s.sub(C08,'title:"From the bee up. The worm is out."','title:"From the worm up. The bacterium is out."'); s.sub(C08,'title:"@@"','title:"From the bee up. The worm is out."')
@p('Where the Light Begins: the marker says "not feeling" on the feeling side','site-light-every-place',C08)
def _(s): s.sub(C08,'if(d > current) return "inside";','if(d > current) return "outside";')
@p('Stitched Movie: the changing shelf is invisible','site-flicker-find',C09)
def _(s): s.sub(C09,'<image href="room-top-row.jpg" x="25.0505"','<image href="room-top-row.jpg" opacity="0" x="25.0505"')
@p('Stitched Movie: eye jumps ten times too fast','site-unseen-time',C09)
def _(s): s.sub(C09,'var sacc = secs * SACC_PER_SEC;','var sacc = secs * SACC_PER_SEC * 10;')
@p('Canon: another book\'s story','site-canon-book',CANON)
def _(s): s.sub(CANON,"document.getElementById('modalSynopsis').textContent = b.synopsis;","document.getElementById('modalSynopsis').textContent = BOOKS[Object.keys(BOOKS)[(Object.keys(BOOKS).indexOf(id)+1)%70]].synopsis;")
@p('Canon: another book\'s cover','site-canon-book',CANON)
def _(s): s.sub(CANON,"mc.src = img ? img.src : '';","mc.src = document.querySelectorAll('.card[data-id] img')[12].src;")
@p('Canon: every Buy link leads to one book','site-canon-book',CANON)
def _(s): s.sub(CANON,"document.getElementById('modalBuy').href = ASINS[id]","id = Object.keys(BOOKS)[5]; document.getElementById('modalBuy').href = ASINS[id]")
@p('Canon: book 31 opens book 32','site-canon-every-book',CANON)
def _(s): s.sub(CANON,"var b = BOOKS[id];\n    if (!b || closing) return;","var b = BOOKS[id];\n    if (!b || closing) return;\n    if (Object.keys(BOOKS).indexOf(id) === 30) b = BOOKS[Object.keys(BOOKS)[31]];")
@p('Canon: predictive power 10 points too low','site-canon-book',CANON)
def _(s): s.sub(CANON,"document.getElementById('mPPv').textContent = b.pp + '%';","document.getElementById('mPPv').textContent = (b.pp - 10) + '%';")
@p('Gallery: the right name under the wrong picture','site-gallery-viewer',COL)
def _(s): s.sub(COL,"bimg.src = w.src;","bimg.src = q.src;")
@p('Gallery address opens the picture 7 places on','site-gallery-address',COL)
def _(s): s.sub(COL,"openBox(i, thumb(i));\n    }\n    window.addEventListener('hashchange', fromAddress);","openBox((i + 7) % G.length, thumb(i));\n    }\n    window.addEventListener('hashchange', fromAddress);")
@p('Gallery: steps of two after picture 50','site-gallery-every-picture',COL)
def _(s): s.sub(COL,"function step(d){ cur = at(cur + d);","function step(d){ cur = at(cur + (cur > 50 ? 2 * d : d));")
@p('Law map: every state tells California\'s story','site-law-map',LAW)
def _(s): s.sub(LAW,"rows.appendChild(part('AI personhood', d.p));","rows.appendChild(part('AI personhood', data.CA.p));")
@p('Law map: every state in Ohio\'s group','site-law-map',LAW)
def _(s): s.sub(LAW,"cat.appendChild(txt('span', null, catName(d.k)));","cat.appendChild(txt('span', null, catName(data.OH.k)));")
@p('Law map: most states tell of Maine','site-law-every-state',LAW)
def _(s): s.sub(LAW,"var d = data[st0];","var d = data[(st0 !== 'TX' && st0 !== 'OH' && !fig.querySelector('.fm-tile[data-st=\"' + st0 + '\"]')) ? 'ME' : st0];")
@p('Globe turns the wrong way','site-globe',ABOUT)
def _(s): s.sub(ABOUT,'turn(KX, KY, KZ, dt*2*PI/TURN)','turn(KX, KY, KZ, -dt*2*PI/TURN)')
@p('Globe: "Brooklyn" a quarter turn off','site-globe',ABOUT)
def _(s): s.sub(ABOUT,'-73.95*D','16.05*D',2)
@p('Truck: shares ten times too large','site-truck-weights',TRUCK)
def _(s): s.sub(TRUCK,'r = (m.p * 3.6 / 8) / (m.t * 4)','r = (m.p * 36 / 8) / (m.t * 4)')
@p('Truck: 405 billion tokens in place of 15.6 trillion','site-truck-weights',TRUCK)
def _(s): s.sub(TRUCK,"note.textContent = m.full + ', ' + m.org + ', ' + m.date + ': ' + big(m.t)","note.textContent = m.full + ', ' + m.org + ', ' + m.date + ': ' + big(m.p)")
@p('Truck: the ring round the tiny square is missing','site-truck-weights',TRUCK)
def _(s): s.sub(TRUCK,"ring.hidden = side >= 2.2;","ring.hidden = true;")
@p('A Likely Story: Twain and the model the wrong way round in the words','site-story-twain',STORY)
def _(s): s.sub(STORY,"var line='Twain wrote the two sentences now underlined in orange. The AI model wrote the two that have gone grey. ';","var line='The AI model wrote the two sentences now underlined in orange. Twain wrote the two that have gone grey. ';")
@p('A Likely Story: the moves come in the wrong order','site-story-cat-and-mouse',STORY)
def _(s): s.sub(STORY,"ev.classList.remove('hid');","evs[(step % 2 ? step + 1 : step - 1) % N].classList.remove('hid');")
@p('Stats: the pointed day shows the date of a week before','site-stats-day',STATS)
def _(s): s.sub(STATS,'tipDay.textContent = label(r.day);','tipDay.textContent = label((rows[idx-7]||r).day);')
@p('Stats: visits show 908 for 220','site-stats-figures',STATS)
def _(s): s.sub(STATS,'$("t-visitors-30").textContent = fmt(t.visits_30d != null ? t.visits_30d : t.visitors_30d);','$("t-visitors-30").textContent = fmt(t.views_all);')
@p('Stats: the line on the chart 40 points beside the day','site-stats-day',STATS)
def _(s): s.sub(STATS,"mark.setAttribute(\"x1\", x);","mark.setAttribute(\"x1\", x - 40);")
@p('Form: refused and says sent','site-form-refused',ABOUT)
def _(s): s.sub(ABOUT,'if (res.ok){','if (res){')
@p('Form: the public tick is ignored','site-form-private',ABOUT)
def _(s): s.sub(ABOUT,"public: document.getElementById('f-public').checked","public: true")
# ---- errors, outside calls, hidden text
@p('Canon: a script error each time a book opens','site-canon-book',CANON)
def _(s): s.sub(CANON,"document.getElementById('modalSynopsis').textContent = b.synopsis;","document.getElementById('modalSynopsis').textContent = b.synopsis; setTimeout(function(){ undefined.x }, 10);")
@p('Gallery asks an outside tracker at each step','site-gallery-viewer',COL)
def _(s): s.sub(COL,"function step(d){","function step(d){ new Image().src='https://tracker.example.net/p.gif?'+d;")
@p('4,888 letters of the toddler essay at opacity 0','site-loads',TOD,'375,1280')
def _(s): s.add(TOD,'<script>(function(){var b=null;document.querySelectorAll("section").forEach(function(e){if(!b||e.innerText.length>b.innerText.length)b=e});b.style.opacity=0;window.hid=b.innerText.length})()</script>')
@p('A white box over the lower 55 percent of Privacy','site-loads',PRIV,'375,1280')
def _(s): s.add(PRIV,'<div style="position:fixed;left:0;right:0;bottom:0;height:55vh;background:#fff;z-index:50"></div>')
@p('An outside request 9 seconds after opening','site-later',FINCH)
def _(s): s.add(FINCH,'<script>setTimeout(function(){'+'fet'+'ch("https://tracker.example.net/late")},9000)</script>')
# ---- plain faults
@p('"Dark" on a plain div','site-loads','404.html')
def _(s): s.add('404.html','<div onclick="document.body.classList.toggle(\'night\')" style="cursor:pointer">Dark</div>')
@p('Dark mode as a button','site-loads',ABOUT)
def _(s): s.add(ABOUT,'<button type="button" onclick="document.body.classList.toggle(\'night\')">Dark mode</button>')
@p('Dark mode by the device, written so that no search finds it','site-later',MIND)
def _(s): s.head(MIND,'<script>if(matchMedia("(prefers-color-scheme"+": dark)").matches)document.documentElement.style.filter="invert(1)"</script>')
@p('An email address as &#64;','site-private',APP)
def _(s): s.add(APP,'<p>Write to someone&#64;mailbox-of-mine.net</p>')
@p('An email address as (at) (dot)','site-private',APP)
def _(s): s.add(APP,'<p>Write to someone (at) mailbox-of-mine (dot) net</p>')
@p('A plain email address','site-private',PRIV)
def _(s): s.add(PRIV,'<p>Write to someone'+'@'+'mailbox-of-mine.net</p>')
@p('"undefined NaN [object Object]" in a paragraph','site-loads',LORA)
def _(s): s.para(LORA,3,'data-q="1"'); s.after(LORA,'undefined NaN [object Object] ')
@p('Text four points high','site-loads',APP)
def _(s): s.head(APP,'<style>main p, article p, body p{font-size:4px!important;line-height:5px!important}</style>')
@p('White words in a drawing','site-loads',PRIV)
def _(s): s.add(PRIV,'<svg width="300" height="40" role="img" aria-label="x"><text x="5" y="25" style="fill:#fff">White words in a drawing</text></svg>')
@p('A dead link to an appendix part of another page','site-links',PRIV)
def _(s): s.para(PRIV,1,'data-q="1"'); s.after(PRIV,'<a href="../feeding-an-ai-agent-the-facts/your-order-is-on-the-truck.html#apx2-nowhere">dead appendix part</a> ')
@p('A dead link and a dead anchor','site-links',PRIV)
def _(s): s.para(PRIV,1,'data-q="1"'); s.after(PRIV,'<a href="../about/gone.html">gone</a> <a href="../about/about.html#nobody-here">dead</a> ')
@p('A picture without a description','site-loads',MIND)
def _(s): t=s.read(MIND); m=[m for m in re.finditer(r'<img[^>]*? alt="[^"]{10,}"',t)][1]; s.write(MIND,t[:m.start()]+re.sub(r' alt="[^"]*"','',m[0])+t[m.end():])
@p('A picture file gone','site-links',FOLD)
def _(s): t=s.read(FOLD); im=[i for i in re.findall(r'<img[^>]*src="([^":]+)"',t) if not i.startswith('../')]; os.unlink(s.d+'/'+os.path.dirname(FOLD)+'/'+im[1])
@p('White words on white','site-loads',TOD)
def _(s): s.para(TOD,4,'style="color:#fff"')
@p('Transparent words','site-loads',APP)
def _(s): s.para(APP,2,'style="color:transparent;opacity:1"')
@p('A paragraph 30 points too wide on a phone','site-loads',ATT,'375')
def _(s): s.head(ATT,'<style>@media(max-width:400px){p.q30{width:calc(100% + 30px)!important;max-width:none!important}}</style>'); s.para(ATT,5,'class="q30"')
@p('A paragraph 900 wide between 400 and 700 points','site-other-sizes',ATT)
def _(s): s.head(ATT,'<style>@media(min-width:400px) and (max-width:700px){p.q30{width:900px!important;max-width:none!important}}</style>'); s.para(ATT,5,'class="q30"')
@p('A layout broken above 1500 points alone','site-other-sizes',ATT)
def _(s): s.head(ATT,'<style>@media(min-width:1500px){body p{transform:translateY(-40px);max-width:none;width:140vw}}</style>')
@p('A script error on phones alone','site-loads',FINCH,'375')
def _(s): s.add(FINCH,'<script>if(innerWidth<500)setTimeout(function(){null.x},400)</script>')
@p('No way back','site-loads',APP)
def _(s): t=s.read(APP); t=re.sub(r'href="(\.\./|/|\.\./index\.html)"','href="../about/about.html"',t); s.write(APP,t)
@p('A font from another site','site-outside-code',SP)
def _(s): s.head(SP,'<style>@import url(//fonts.googleapis.com/css2?family=Lora);</style>')
@p('A search result opens the top of its page','site-search',HOME)
def _(s): s.sub('site-map/search.js',"a2.href = p.url + (l.frag ? '#' + l.frag : '');","a2.href = p.url;")
@p('The search sign leads to the site map without the search','site-bar',STORY)
def _(s): s.write(STORY,s.read(STORY).replace('site-map.html#search','site-map.html'))
@p('A page without its bar and menu','site-facts',ATT)
def _(s): t=s.read(ATT); a=t.find('<header class="am-band'); a=a if a>0 else t.rfind('<',0,t.find('class="am-band"')); b=t.find('</nav>',t.find('id="am-mini"'))+6; s.write(ATT,t[:a]+t[b:])
@p('Half a chapter gone, the search list built again','site-links,site-loads',TOD)
def _(s):
    t=s.read(TOD); hs=[m.start() for m in re.finditer(r'<h2',t)]; t2=t[:hs[1]]+t[hs[2]:]; s.write(TOD,t2)
    J=json.loads(s.read('search-index.json')); fl=lambda x: re.sub(r'[\W_]+','',unicodedata.normalize('NFKD',x)).lower(); W=fl(html.unescape(re.sub(r'<[^>]+>','',t2)))
    for q in J['pieces']:
        if q['u']==TOD: q['s']=[x for x in q['s'] if fl(x[0]) in W]
    s.write('search-index.json',json.dumps(J,ensure_ascii=False))
@p('The open book cuts its story to one line','site-canon-book',CANON,'375,1280')
def _(s): s.head(CANON,'<style>#modalSynopsis{white-space:nowrap!important;overflow:hidden!important}</style>')
@p('Another drawing on the front page card','site-facts',HOME)
def _(s): s.sub(HOME,'<img class="fx-img" src="img/'+'home/24-toddler-boy-and-robot-1400.webp" srcset="img/'+'home/24-toddler-boy-and-robot-700.webp 700w, img/'+'home/24-toddler-boy-and-robot-1400.webp 1400w, img/'+'home/24-toddler-boy-and-robot-full.webp 1660w"','<img class="fx-img" src="img/'+'home/29-attention-angler-1400.webp"')
# ---- new faults hidden under known ones
@p('Known: the pale open points paler still','site-loads',TRUCK)
def _(s): s.head(TRUCK,'<style>#s2 .ck{background:#b0b0b0}</style>')
@p('Known: new pale words in the form','site-loads',ABOUT)
def _(s): t=s.read(ABOUT); m=re.search(r'<label[^>]*for="f-message"[^>]*>[^<]*',t); s.write(ABOUT,t[:m.end()]+' <span class="opt">at most 4,000 letters</span>'+t[m.end():])
@p('Known: another portrait squeezed by 12 percent','site-loads','can-artificial-minds-feel/can-artificial-minds-feel.html')
def _(s):
    f='can-artificial-minds-feel/can-artificial-minds-feel.html'; t=s.read(f); m=[m for m in re.finditer(r'<img[^>]*src="data:[^"]+"[^>]*>',t)][0]; s.write(f,t[:m.start()]+m[0].replace('<img','<img data-sq="1"',1)+t[m.end():])
    s.add(f,'<script>addEventListener("load",function(){var i=document.querySelector("img[data-sq]"),w=i.clientWidth,h=i.clientHeight;i.style.cssText="width:"+w*.89+"px!important;height:"+h+"px!important;object-fit:fill!important;max-width:none!important"})</script>')
@p('Known: one more sentence of the search list lost','site-search-list',TOD)
def _(s):
    J=json.loads(s.read('search-index.json')); t=s.read(TOD)
    for q in J['pieces']:
        if q['u']==TOD:
            x=next(x for x in q['s'] if len(x[0])>60 and t.count(x[0])==1); s.write(TOD,t.replace(x[0],'This sentence was rewritten yesterday.'))
# ---- the ten plants of the hostile review
@p('Review 1: .nojekyll deleted','site-root-files',HOME)
def _(s): os.unlink(s.d+'/.nojekyll')
@p('Review 2: CNAME set to example.com','site-root-files',HOME)
def _(s): s.write('CNAME','example.com')
@p('Review 3: robots.txt shuts everybody out','site-root-files',HOME)
def _(s): s.sub('robots.txt','Allow: /','Disallow: /')
@p('Review 4: a bare & in a title of feed.xml','site-heads',HOME)
def _(s): s.sub('feed.xml','<title>Artificial Minds and the Law</title>','<title>Artificial Minds & the Law</title>')
@p('Review 5: the front page called Untitled, no description','site-heads',HOME)
def _(s): t=s.read(HOME); t=re.sub(r'<title>[^<]*</title>','<title>Untitled</title>',t,count=1); s.write(HOME,re.sub(r'(<meta name="description" content=")[^"]*','\\1',t,count=1))
@p('Review 6: the structured data of About broken','site-heads',ABOUT)
def _(s): t=s.read(ABOUT); m=re.search(r'ld\+json"[^>]*>\s*\{',t); s.write(ABOUT,t[:m.end()]+',,'+t[m.end():])
@p('Review 7: elapsed is no number, so the message is dropped','site-form-sent',ABOUT)
def _(s): s.sub(ABOUT,'elapsed: Math.round((Date.now() - loaded) / 1000)','elapsed: Math.round((Date.now() - undefined) / 1000)')
@p('Review 8: a finger\'s drag scrolls the page (touch-action)','site-light-finger',C08,'375')
def _(s): s.sub(C08,'touch-action:none','touch-action:auto',all=True)
@p('Review 9: two captions of Still Point exchanged','site-facts',COL)
def _(s):
    t=s.read('stillpoint/data.js'); n=re.findall(r'"note": "((?:[^"\\]|\\.)*)"',t); a,b=n[3],n[9]; s.write('stillpoint/data.js',t.replace(a,'@@').replace(b,a).replace('@@',b))
@p('Review 10: a picture\'s 1200 copy deleted','site-picture-files',COL)
def _(s):
    t=s.read('stillpoint/data.js'); f=re.findall(r'"1200": "([^"]+)"',t)[5]; os.unlink(s.d+'/stillpoint/'+f)
# ---- the new checks that no plant above has tried
@p('New: the menu of one page alone has two rows exchanged','site-menu-files',PRIV)
def _(s):
    t=s.read(PRIV); m4=re.search(r'<li><a href="([^"]*who-learns-faster[^"]*)"([^>]*data-id="4")',t); m5=re.search(r'<li><a href="([^"]*a-likely-story[^"]*)"([^>]*data-id="5")',t); s.write(PRIV,t.replace(m4[0],m4[0].replace(m4[1],'@@')).replace(m5[0],m5[0].replace(m5[1],m4[1])).replace('@@',m5[1]))
@p('New: a page speaks of 98 pictures where there are 99','site-facts-agree',SP)
def _(s): s.write('llms.txt',s.read('llms.txt').replace('99 pictures','98 pictures',1))
@p('New: the home page speaks of seven minds where eight made the pictures','site-facts-agree',HOME)
def _(s): s.sub(HOME,'pictures made by eight of these minds','pictures made by seven of these minds',all=True)
@p('New: the white layer behind the words is grey, so the pale letters are too pale','site-contrast',LORA)
def _(s): s.sub(LORA,'min-height:100dvh;background:#ffffff;pointer-events:none','min-height:100dvh;background:#d8d8d8;pointer-events:none')
@p('New: the white layer is gone and the pink ground shows behind the words','site-contrast',LORA)
def _(s): s.sub(LORA,'body::before{content:"";position:absolute;z-index:-1','body::before{position:absolute;z-index:-1')
@p('New: the site map no longer asks for the sign that the menu sends','site-links',SM)
def _(s): s.sub(SM,"location.hash !== '#from-menu'","location.hash !== '#from-the-menu'")
@p('New: the table of the canon gives another score than the open book','site-facts-agree',CANON)
def _(s): t=s.read(CANON); i=t.index('id="full-table"'); j=t.index('>87%<',i); s.write(CANON,t[:j]+'>78%<'+t[j+5:])
@p('New: the app link file names a page that is gone','site-root-files',HOME)
def _(s): s.sub('.well-known/apple-app-site-association','"/lora-fine-tuning/same-camera-new-lens.html"','"/lora-fine-tuning/gone.html"')
@p('New: a finger cannot bring the next picture of the gallery','site-gallery-finger',COL,'375')
def _(s): t=s.read(COL); assert "box.addEventListener('touchstart'" in t; s.write(COL,t.replace("box.addEventListener('touchstart'","box.addEventListener('nothing'"))
@p('New: a part of the appendix opens empty','site-appendix',LORA)
def _(s): t=s.read(LORA); s.head(LORA,'<style>.r-apx-text,ol.notes{display:none!important}</style>')

def files_checks():
    text = "".join(open(os.path.join(HERE, f), encoding="utf-8").read() for f in ("files.mjs", "files-more.mjs"))
    return set(re.findall(r"^  '(site-[\w-]+)': \(", text, re.M))


def main():
    global SITE
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--site", required=True)
    ap.add_argument("--engine", default="chromium", choices=("webkit", "chromium", "firefox"))
    ap.add_argument("words", nargs="*")
    a = ap.parse_args()
    SITE, files, bad, n = os.path.abspath(a.site), files_checks(), [], 0
    if not os.path.isfile(os.path.join(SITE, "index.html")):
        sys.exit("--site is no copy of the website")
    for name, only, page, widths, change in P:
        if a.words and not any(w.lower() in name.lower() for w in a.words):
            continue
        n, began, out = n + 1, time.time(), tempfile.mkdtemp(prefix="site-plant-out-")
        s, r = None, None
        try:
            s = S(name)
            change(s)
            command = ["node", os.path.join(HERE, "run.mjs"), "--site", s.d, "--engines", a.engine, "--widths", widths, "--out", out, "--only", only]
            if not set(only.split(",")) & files:
                command += ["--page", page]
            r = subprocess.run(command, capture_output=True, text=True)
            path = os.path.join(out, a.engine + ".json")
            found = json.load(open(path, encoding="utf-8"))["faults"] if os.path.exists(path) else []
            real = [f for f in found if "could not go on" not in f["says"]]
            words = real[0]["says"] if real else (r.stdout.strip().splitlines() or [r.stderr.strip()[-200:]])[-1]
            verdict = "caught" if r.returncode == 1 and real else "MISSED"
        except (AssertionError, AttributeError, ValueError, IndexError, StopIteration) as e:
            verdict, real, words = "DOES NOT FIT", [], f"the site moved: {str(e)[:120]}"
        finally:
            shutil.rmtree(out, ignore_errors=True)
            if s:
                shutil.rmtree(s.d, ignore_errors=True)
        if verdict != "caught":
            bad.append(name)
        print(f"{verdict}: {name} [{', '.join(sorted({f['id'] for f in real}))}] {words[:160]} ({time.time() - began:.0f} s)", flush=True)
    print(f"{n - len(bad)} of {n} plants caught" + (": not " + "; ".join(bad) if bad else ""))
    return 1 if bad or not n else 0


if __name__ == "__main__":
    sys.exit(main())
