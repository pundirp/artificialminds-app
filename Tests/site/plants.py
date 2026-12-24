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
                m4=re.search(r'<li[^>]*><a href="([^"]*who-learns-faster[^"]*)"([^>]*data-id="4")',t); m5=re.search(r'<li[^>]*><a href="([^"]*a-likely-story[^"]*)"([^>]*data-id="5")',t)
                if not m4 or not m5: continue
                n+=1; s.write(q,t.replace(m4[0],m4[0].replace(m4[1],'@@')).replace(m5[0],m5[0].replace(m5[1],m4[1])).replace('@@',m5[1]))
    assert n>15
# Two words below are built in parts, so that the rules' search for calls and folders does not stop at them. The runner
# refuses every outside address.
# ---- wrong results in what a reader presses
@p('Menu row 4 leads to row 5\'s article','site-outcomes','privacy/privacy.html')
def _(s): menus(s)
@p('Front page card 4 leads to card 5\'s article','site-outcomes',HOME)
def _(s):
    t=s.read(HOME); a='<p class="title"><a href="why-so-much-data/who-learns-faster-a-toddler-or-a-chatbot.html">'; b='<p class="title"><a href="did-ai-write-this/a-likely-story.html">'
    assert t.count(a)==1 and t.count(b)==1; s.write(HOME,t.replace(a,'@@').replace(b,a).replace('@@',b))
@p('Mirror search: Continue skips a line','site-outcomes',C01)
def _(s): s.sub(C01,'runStep(idx + 1);','runStep(idx + 2);')
@p('Mirror search: Continue never comes by itself from line 2 on','site-outcomes',C01)
def _(s): s.sub(C01,'if (isNaN(dwell) || dwell < 0) dwell = 8000;','if (n > 0) dwell = 9000000;')
@p('Mirror search: the dots show one line too far','site-outcomes',C01)
def _(s): s.sub(C01,'paintDots(n);','paintDots(n + 1);')
@p('Mirror search: a long report is cut at 40 letters','site-outcomes',C01)
def _(s): s.sub(C01,"line.textContent = '“' + t + '”';","line.textContent = '“' + t.slice(0, 40) + '”';")
@p('Human or Machine: a second choice is ignored','site-outcomes',C03)
def _(s): s.sub(C03,'if (revealed) return;\n        var fresh','if (revealed || card.dataset.guess) return;\n        var fresh')
@p('Human or Machine: Hume\'s sentence marked as a machine\'s','site-facts',C03)
def _(s):
    t=s.read(C03); m=re.search(r'<li class="card" data-truth="person">.*?</li>',t,re.S); c=m[0]; s.write(C03,t.replace(c,c.replace('data-truth="person"','data-truth="machine"').replace('Human.','Machine.')))
@p('Human or Machine: the score is one too low above five right','site-outcomes',C03)
def _(s): s.sub(C03,"score.innerHTML = 'Your score: <b>' + right","score.innerHTML = 'Your score: <b>' + (right > 5 ? right - 1 : right)")
@p('Grammar Trap: the notes of sentences 1 and 4 exchanged','site-outcomes,site-facts',C05)
def _(s):
    t=s.read(C05); x="There was never an it. The sentence needed a subject, so English supplied one out of nothing."; y="Nothing left but the feeling, which is exactly the size it was."
    s.write(C05,t.replace('cap:"'+x,'cap:"@@').replace('cap:"'+y,'cap:"'+x).replace('@@',y))
@p('Grammar Trap: after Put them back no word can be lifted','site-outcomes',C05)
def _(s): s.sub(C05,'restore.hidden = true;','restore.hidden = true; tray.style.display="none"; Array.prototype.forEach.call(document.querySelectorAll("#lines .tok"),function(b){b.replaceWith(b.cloneNode(true))});')
@p('Where the Light Begins: each answer has the text of the place below','site-outcomes',C08)
def _(s): s.sub(C08,'elBody.innerHTML = p.body;','elBody.innerHTML = (PLACEMENTS[current-1]||p).body;')
@p('Where the Light Begins: worm and bee exchanged','site-outcomes,site-facts',C08)
def _(s):
    s.sub(C08,'"worm","bee"','"bee","worm"'); s.sub(C08,'title:"From the worm up. The bacterium is out."','title:"@@"'); s.sub(C08,'title:"From the bee up. The worm is out."','title:"From the worm up. The bacterium is out."'); s.sub(C08,'title:"@@"','title:"From the bee up. The worm is out."')
@p('Where the Light Begins: the marker says "not feeling" on the feeling side','site-outcomes',C08)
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
@p('Canon: book 31 opens book 32','site-outcomes',CANON)
def _(s): s.sub(CANON,"var b = BOOKS[id];\n    if (!b || closing) return;","var b = BOOKS[id];\n    if (!b || closing) return;\n    if (Object.keys(BOOKS).indexOf(id) === 30) b = BOOKS[Object.keys(BOOKS)[31]];")
@p('Canon: predictive power 10 points too low','site-canon-book',CANON)
def _(s): s.sub(CANON,"document.getElementById('mPPv').textContent = b.pp + '%';","document.getElementById('mPPv').textContent = (b.pp - 10) + '%';")
@p('Gallery: the right name under the wrong picture','site-outcomes',COL)
def _(s): s.sub(COL,"bimg.src = w.src;","bimg.src = q.src;")
@p('Gallery address opens the picture 7 places on','site-gallery-address',COL)
def _(s): s.sub(COL,"openBox(i, thumb(i));\n    }\n    window.addEventListener('hashchange', fromAddress);","openBox((i + 7) % G.length, thumb(i));\n    }\n    window.addEventListener('hashchange', fromAddress);")
@p('Gallery: steps of two after picture 50','site-outcomes',COL)
def _(s): s.sub(COL,"function step(d){ cur = at(cur + d);","function step(d){ cur = at(cur + (cur > 50 ? 2 * d : d));")
@p('Law map: every state tells California\'s story','site-outcomes',LAW)
def _(s): s.sub(LAW,"rows.appendChild(part('AI personhood', d.p));","rows.appendChild(part('AI personhood', data.CA.p));")
@p('Law map: every state in Ohio\'s group','site-outcomes',LAW)
def _(s): s.sub(LAW,"cat.appendChild(txt('span', null, catName(d.k)));","cat.appendChild(txt('span', null, catName(data.OH.k)));")
@p('Law map: most states tell of Maine','site-outcomes',LAW)
def _(s): s.sub(LAW,"var d = data[st0];","var d = data[(st0 !== 'TX' && st0 !== 'OH' && !fig.querySelector('.fm-tile[data-st=\"' + st0 + '\"]')) ? 'ME' : st0];")
@p('Globe turns the wrong way','site-globe',ABOUT)
def _(s): s.sub(ABOUT,'turn(KX, KY, KZ, dt*2*PI/TURN)','turn(KX, KY, KZ, -dt*2*PI/TURN)')
@p('Globe: "Brooklyn" a quarter turn off','site-globe',ABOUT)
def _(s): s.sub(ABOUT,'-73.95*D','16.05*D',2)
@p('Truck: shares ten times too large','site-outcomes',TRUCK)
def _(s): s.sub(TRUCK,'r = (m.p * 3.6 / 8) / (m.t * 4)','r = (m.p * 36 / 8) / (m.t * 4)')
@p('Truck: 405 billion tokens in place of 15.6 trillion','site-outcomes',TRUCK)
def _(s): s.sub(TRUCK,"note.textContent = m.full + ', ' + m.org + ', ' + m.date + ': ' + big(m.t)","note.textContent = m.full + ', ' + m.org + ', ' + m.date + ': ' + big(m.p)")
@p('Truck: the ring round the tiny square is missing','site-outcomes',TRUCK)
def _(s): s.sub(TRUCK,"ring.hidden = side >= 2.2;","ring.hidden = true;")
@p('A Likely Story: Twain and the model the wrong way round in the words','site-outcomes',STORY)
def _(s): s.sub(STORY,"var line='Twain wrote the two sentences now underlined in orange. The AI model wrote the two that have gone grey. ';","var line='The AI model wrote the two sentences now underlined in orange. Twain wrote the two that have gone grey. ';")
@p('A Likely Story: the moves come in the wrong order','site-outcomes',STORY)
def _(s): s.sub(STORY,"ev.classList.remove('hid');","evs[(step % 2 ? step + 1 : step - 1) % N].classList.remove('hid');")
@p('Stats: the pointed day shows the date of a week before','site-outcomes',STATS)
def _(s): s.sub(STATS,'tipDay.textContent = label(r.day);','tipDay.textContent = label((rows[idx-7]||r).day);')
@p('Stats: visits show 908 for 220','site-stats-figures',STATS)
def _(s): s.sub(STATS,'$("t-visitors-30").textContent = fmt(t.visits_30d != null ? t.visits_30d : t.visitors_30d);','$("t-visitors-30").textContent = fmt(t.views_all);')
@p('Stats: the line on the chart 40 points beside the day','site-outcomes',STATS)
def _(s): s.sub(STATS,"mark.setAttribute(\"x1\", x);","mark.setAttribute(\"x1\", x - 40);")
@p('Form: refused and says sent','site-form-refused',ABOUT)
def _(s): s.sub(ABOUT,'if (res.ok){','if (res){')
@p('Form: the public tick is ignored','site-form-private',ABOUT)
def _(s): s.sub(ABOUT,"public: document.getElementById('f-public').checked","public: true")
# ---- errors, outside calls, hidden text
@p('Canon: a script error each time a book opens','site-canon-book',CANON)
def _(s): s.sub(CANON,"document.getElementById('modalSynopsis').textContent = b.synopsis;","document.getElementById('modalSynopsis').textContent = b.synopsis; setTimeout(function(){ undefined.x }, 10);")
@p('Gallery asks an outside tracker at each step','site-outcomes',COL)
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
    t=s.read(PRIV); m4=re.search(r'<li[^>]*><a href="([^"]*who-learns-faster[^"]*)"([^>]*data-id="4")',t); m5=re.search(r'<li[^>]*><a href="([^"]*a-likely-story[^"]*)"([^>]*data-id="5")',t); s.write(PRIV,t.replace(m4[0],m4[0].replace(m4[1],'@@')).replace(m5[0],m5[0].replace(m5[1],m4[1])).replace('@@',m5[1]))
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
@p('New: a part of the appendix opens empty','site-outcomes',LORA)
def _(s): t=s.read(LORA); s.head(LORA,'<style>.r-apx-text,ol.notes{display:none!important}</style>')

# ---- the second verifier's 39 wrong results, of which 32 passed the hand-written tests
def swap(s,f,a,b,n=1):
    t=s.read(f); assert t.count(a)>=1 and t.count(b)>=1,(f,a[:50],t.count(a),t.count(b)); s.write(f,t.replace(a,'@@@@').replace(b,a).replace('@@@@',b))
@p('Second verifier A1: Canon: the open book shows the praise written for the next book','site-outcomes',CANON)
def _(s): s.sub(CANON,"(b.reviews || []).forEach","((BOOKS[Object.keys(BOOKS)[(Object.keys(BOOKS).indexOf(id)+1)%70]]).reviews || []).forEach")
@p('Second verifier A2: Canon: the predictions in the open book are those of the book before','site-outcomes',CANON)
def _(s): s.sub(CANON,"(b.preds || []).forEach","((BOOKS[Object.keys(BOOKS)[(Object.keys(BOOKS).indexOf(id)+69)%70]]).preds || []).forEach")
@p('Second verifier A3: Canon: the card of a book says 91% and 2006, its open book 83% and 2016','site-outcomes',CANON)
def _(s):
    t=s.read(CANON); i=t.index('data-id="r3" data-kind'); j=t.index('</article>',i); c=t[i:j]; s.write(CANON,t[:i]+c.replace('>2016<','>2006<').replace('>83<small>','>91<small>',1)+t[j:])
@p('Second verifier A4: Canon: the bars and numbers of the two scores are exchanged in the open book','site-outcomes',CANON)
def _(s): s.sub(CANON,"document.getElementById('mPPv').textContent = b.pp + '%';\n    document.getElementById('mPrepv').textContent = b.prep + '%';","document.getElementById('mPPv').textContent = b.prep + '%';\n    document.getElementById('mPrepv').textContent = b.pp + '%';")
@p('Second verifier B1: Gallery: the number a reader sees under the picture is one too low','site-outcomes',COL)
def _(s): s.sub(COL,"tickN.textContent = String(n);","tickN.textContent = String(n - 1);",2)
@p('Second verifier B2: Gallery: pointing at the ruler names the picture beside the one it opens','site-outcomes',COL)
def _(s): s.sub(COL,"w = G[n-1] || {}, x = placeOf(clientX);","w = G[n] || {}, x = placeOf(clientX);")
@p('Second verifier B3: Gallery: the large picture carries the name of the wrong artist (of the first picture)','site-outcomes',COL)
def _(s): s.sub(COL,"bclip.setAttribute('data-artist', label(w.artist));","bclip.setAttribute('data-artist', label(G[0].artist));"); s.sub(COL,"bf.setAttribute('data-artist', label(w.artist));","bf.setAttribute('data-artist', label(G[0].artist));")
@p('Second verifier B4: Gallery: the back button shows the same picture again (steps of nought) from the second step on','site-outcomes',COL)
def _(s): s.sub(COL,"function step(d){ cur = at(cur + d);","var lastD = 0;\n    function step(d){ cur = at(cur + (d === -1 && lastD === -1 ? 0 : d)); lastD = d;")
@p('Second verifier C1: Law map: the state raised on the map is the one pressed before','site-outcomes',LAW)
def _(s): s.sub(LAW,"if (st === cur) return;\n    cur = st;","if (st === cur) return;\n    var st1 = st; st = cur || st; cur = st1;")
@p('Second verifier C2: Law map: the group swatch and name follow the state pointed at, the two stories stay those of Ohio for states without a chatbot law','site-outcomes',LAW)
def _(s): s.sub(LAW,"rows.appendChild(part('Chatbots', d.c));","rows.appendChild(part('Chatbots', all.length && document.querySelector('#fm-all li[data-st=\"' + st0 + '\"]').getAttribute('data-cb') === '1' ? d.c : data.OH.c));")
@p('Second verifier D1: Where the Light Begins: when the line moves, the answer about the marker stays the one for the old line','site-outcomes',C08)
def _(s): s.sub(C08,"    markScars();\n    renderMark(false);","    markScars();\n    if(!markPlaced) renderMark(false);")
@p('Second verifier D2: Where the Light Begins: the list of old lines lights the wrong entry','site-outcomes',C08)
def _(s): s.sub(C08,'li.classList.toggle("here", placed && parseInt(li.getAttribute("data-g"),10) === current);','li.classList.toggle("here", placed && parseInt(li.getAttribute("data-g"),10) === current + 1);')
@p('Second verifier D3: Where the Light Begins: a dragged line settles one row below where it is let go','site-outcomes',C08)
def _(s): s.sub(C08,"      var g = nearest(y);\n      if(!placed","      var g = Math.max(0, nearest(y) - 1);\n      if(!placed")
@p('Second verifier E1: Stitched Movie: the clock starts again from nought after Pause and Resume','site-outcomes',C09)
def _(s): s.sub(C09,"watched += performance.now() - watchStart;","watched = 0;")
@p('Second verifier E2: Stitched Movie: a tap on the floor under the bookcase is taken for the right spot','site-outcomes',C09)
def _(s): s.sub(C09,"|| p.y < 63 || p.y > 152){","|| p.y < 63){")
@p('Second verifier E3: Stitched Movie: the third row closes its gaps and keeps the words for open gaps','site-outcomes',C09)
def _(s): t=s.read(C09); a='capB: "From inside, if there is an inside: eight bursts running straight into each other. Far less clock time, and just as unbroken."'; assert a in t; s.write(C09,t.replace(a,'capB: "Eight generations. Between them, nothing running."'))
@p('Second verifier F1: A Likely Story: the chart of word lengths draws passage A for passage B','site-outcomes',STORY)
def _(s): s.sub(STORY,"lb.setAttribute('points',pts(B));","lb.setAttribute('points',pts(A));")
@p('Second verifier F2: A Likely Story: at each move the wrong animal jumps to the date','site-outcomes',STORY)
def _(s): s.sub(STORY,"place(side, landing(side, step), true);","place(side === 'up' ? 'down' : 'up', landing(side, step), true);")
@p('Second verifier F3: A Likely Story: the guess kept over a reload is the opposite of the one given','site-outcomes',STORY)
def _(s): s.sub(STORY,"pick=parts[0];sure=parts[1];","pick=parts[0];sure=parts[1]==='sure'?'unsure':'sure';")
@p('Second verifier G1: Stats: the line for visits on the chart is drawn from the page views','site-outcomes',STATS)
def _(s): s.sub(STATS,"py(visitsOf(rows[i])).toFixed(2);","py(num(rows[i].views)).toFixed(2);")
@p('Second verifier G2: Stats: the sentence about countries gives the share of the second country','site-outcomes',STATS)
def _(s): s.sub(STATS,"num(rows[0].visitors) / total * 100","num(rows[1].visitors) / total * 100")
@p('Second verifier G3: Stats: each outside source carries the count of the row above it','site-outcomes',STATS)
def _(s): s.sub(STATS,"bars(host, rows.slice(0, 10).map(function(r){\n      return { label: r.name, value: count(r) };","bars(host, rows.slice(0, 10).map(function(r, i){\n      return { label: r.name, value: count(rows[Math.max(0, i - 1)]) };")
@p('Second verifier H1: Form: a message is cut after 300 letters and the page says thank you','site-outcomes',ABOUT)
def _(s): s.sub(ABOUT,"message: message.value,","message: message.value.slice(0, 300),")
@p('Second verifier H2: Form: Germany stands in the list with the code of Poland','site-outcomes',ABOUT)
def _(s): s.sub(ABOUT,'<option value="49" data-cc="DE">Germany (+49)','<option value="48" data-cc="DE">Germany (+49)')
@p('Second verifier H3: Form: the country code is lost from the number that is sent','site-outcomes',ABOUT)
def _(s): s.sub(ABOUT,"phone.dataset.e164 = '+' + cc + d;","phone.dataset.e164 = '+' + d;")
@p('Second verifier I1: Front page: each closed card shows the title of the card after it','site-outcomes',HOME)
def _(s): s.sub(HOME,"a.textContent = tt.getAttribute('data-closed') || tt.textContent;","var nx = cols[(cols.indexOf(c) + 1) % cols.length].querySelector('.entry .tt'); a.textContent = nx.getAttribute('data-closed') || nx.textContent;")
@p('Second verifier J1: Search: the count of results is twice the number of results','site-outcomes',HOME)
def _(s): s.sub('site-map/search.js',"WORDS.many(total)","WORDS.many(total * 2)")
@p('Second verifier J2: Search: the title over a group of results opens the front page of another article','site-outcomes',HOME)
def _(s): s.sub('site-map/search.js',"    a.href = g.p.url;\n","    a.href = PAGE_OF(g.p.url);\n"); t=s.read('site-map/search.js'); i=t.index('  function group(g) {'); s.write('site-map/search.js',t[:i]+"  function PAGE_OF(u) { return /a-likely-story/.test(u) ? u : u.replace(/[^\\/]+\\/[^\\/]+$/, 'did-ai-write-this/a-likely-story.html'); }\n"+t[i:])
@p('Second verifier K1: Site map: two articles have exchanged their addresses','site-outcomes',SM)
def _(s): swap(s,SM,'<h2 class="pt"><a href="../stillpoint/stillpoint.html">','<h2 class="pt"><a href="../can-artificial-minds-feel/can-artificial-minds-feel.html">')
@p('Second verifier K2: Site map: chapter III leads to chapter II and chapter II to III','site-outcomes',SM)
def _(s): swap(s,SM,'can-artificial-minds-feel.html#ch2"','can-artificial-minds-feel.html#ch3"')
@p('Second verifier L1: Contents of A Likely Story: Watermarks opens Editing history and the other way round','site-outcomes',STORY)
def _(s): swap(s,STORY,'<a href="#watermark">Watermarks','<a href="#record">Editing history'); t=s.read(STORY); s.write(STORY,t.replace('<a href="#watermark">Watermarks','@1').replace('<a href="#record">Editing history','@2').replace('@1','<a href="#record">Watermarks').replace('@2','<a href="#watermark">Editing history'))
@p('Second verifier L2: Contents of the toddler essay: chapter 3 opens chapter 4','site-outcomes',TOD)
def _(s): s.sub(TOD,'<a href="#ch3">Four Harry Potter books','<a href="#ch4">Four Harry Potter books')
@p('Second verifier M1: The five experiments: The Grammar Trap opens The Stitched Movie','site-outcomes',C01)
def _(s): t=s.read(C01); a='<li><a class="xc" href="c05-grammar-trap.html">'; assert t.count(a)==1; s.write(C01,t.replace(a,'<li><a class="xc" href="c09-stitched-movie.html">'))
@p('Second verifier M2: Mirror search: Enter in the field files an empty report','site-outcomes',C01)
def _(s): s.sub(C01,"e.preventDefault(); reveal(repIn.value); }","e.preventDefault(); reveal(''); }")
@p('Second verifier N1: Human or Machine: the line that stays at the foot gives another score than the page','site-outcomes',C03)
def _(s): s.sub(C03,"tally.textContent = 'Your score: ' + right + ' of ' + n;","tally.textContent = 'Your score: ' + (n - right) + ' of ' + n;")
@p('Second verifier O1: Grammar Trap: the word that lands in the tray is the last word of the sentence','site-outcomes',C05)
def _(s): s.sub(C05,"var item = trayAdd(word);","var item = trayAdd(line.before[line.before.length - 1].t);")
@p('Second verifier Q1: Truck: the box opens with one model marked and the numbers of another','site-outcomes',TRUCK)
def _(s): s.sub(TRUCK,"    render(d.start);\n    /* round 22","    render((d.start + 1) % d.models.length);\n    /* round 22")
@p('Second verifier Q2: Truck: the source beside each model is the source of another model','site-outcomes',TRUCK)
def _(s): s.sub(TRUCK,"a.href = '#src-' + m.src;","a.href = '#src-' + d.models[(i + 1) % d.models.length].src;")
@p('Second verifier R1: Toddler essay: note 2 leads to source 3','site-outcomes',TOD)
def _(s): t=s.read(TOD); a='<a href="#src-gilkerson">2</a></sup> Nobody gave'; assert t.count(a)==1; s.write(TOD,t.replace(a,'<a href="#src-llama31">2</a></sup> Nobody gave'))
@p('Second verifier S1: Still Point front: the list of the minds names Fable twice in place of one maker','site-outcomes',SP)
def _(s):
    t=s.read(SP); i=t.index('id="who-names"'); j=t.index('</p>',i); b=t[i:j]; n=re.findall(r'<span(?: [^>]*)?>([^<]+)</span>',b); s.write(SP,t[:i]+b.replace('>'+n[2]+'<','>'+n[0]+'<')+t[j:])

# ---- 26 more, chosen where a walk and a recording are thought to be weakest. Those marked (gap) are known to pass: README, "What
# this cannot tell", says why. They stand here so that nobody takes them for covered.
@p('Weak 1: Share: Email carries the title of another article','site-outcomes',LORA)
def _(s):
    t=s.read(LORA); i=t.index('id="share-panel"'); m=re.search(r'href="mailto:\?[^"]*"',t[i:]); assert m; s.write(LORA,t[:i]+t[i:].replace(m[0],m[0].replace('Same%20Camera','Some%20Camera').replace('Same Camera','Some Camera'),1)); assert s.read(LORA)!=t
@p('Weak 2: Law map on a phone: the sheet tells of the state pressed before','site-outcomes',LAW,'375')
def _(s): s.sub(LAW,"var c = boxes[st].cloneNode(true);","var c = boxes[openSheet.last || st].cloneNode(true); openSheet.last = st;")
@p('Weak 3: Canon: Fiction leaves the nonfiction books once All 50 was pressed','site-outcomes',CANON)
def _(s): s.sub(CANON,"card.hidden = (f !== 'all' && card.getAttribute('data-kind') !== f);","card.hidden = (f !== 'all' && !window.allOnce && card.getAttribute('data-kind') !== f); if (f === 'all') window.allOnce = true;")
@p('Weak 4: Mirror search: the replies to No and to Not sure are exchanged','site-outcomes',C01)
def _(s): s.sub(C01,"    no:     \"You","    unsure: \"You"); s.sub(C01,"    unsure: 'Which","    no: 'Which")
@p('Weak 5: Mirror search: Continue is offered after one second','site-outcomes',C01)
def _(s): s.sub(C01,'if (isNaN(dwell) || dwell < 0) dwell = 8000;','dwell = 1000;')
@p('Weak 6: Clipping: Escape no longer closes the old newspaper page','site-outcomes',MIND)
def _(s): t=s.read(MIND); i=t.index("getElementById('fig-clipping')"); j=t.index("'Escape'",i); s.write(MIND,t[:j]+"'Escapes'"+t[j+8:])
@p('Weak 7: Stitched Movie: Put the clock back leaves the button with its old words','site-outcomes',C09)
def _(s): s.sub(C09,'cBtn.textContent = collapsed ? "Put the clock back" : "Close the gaps";','cBtn.textContent = "Put the clock back";')
@p('Weak 8: Stats: a day with one visit says 1 visits','site-outcomes',STATS)
def _(s): s.sub(STATS,'row(tipVis, DIM, visitsOf(r), "visit");','row(tipVis, DIM, visitsOf(r), visitsOf(r) === 1 ? "visits" : "visit");')
@p('Weak 9: Search: each result opens its page at the sentence of the search before','site-outcomes',SM)
def _(s): s.sub('site-map/search.js',"return ':~:text=' + (pre","return ':~:text=wrong' + (pre")
@p('Weak 10: Truck: Deny shows the log of Approve','site-outcomes',TRUCK)
def _(s): s.sub(TRUCK,"(i === 0 ? pres.approve : pres.deny).textContent","pres.approve.textContent")
@p('Weak 11: Truck: Hide the white text leaves the button saying Show','site-outcomes',TRUCK)
def _(s): s.sub(TRUCK,"reveal.textContent = on ? 'Hide the white text' : 'Show the white text';","reveal.textContent = 'Show the white text';")
@p('Weak 12: Menu on a phone alone: the ninth article is not in it','site-outcomes',PRIV,'375')
def _(s): s.head(PRIV,'<style>@media(max-width:600px){#am-mini li:has(a[data-id="9"]){display:none!important}}</style>')
@p('Weak 13: Gallery: a swipe to the left goes two pictures on','site-gallery-finger',COL,'375')
def _(s): s.sub(COL,"step(dx < 0 ? 1 : -1);","step(dx < 0 ? 2 : -1);")
@p('Weak 14: Contents of the law essay: a chapter in the middle of a sentence list opens the next one','site-outcomes',LAW)
def _(s): t=s.read(LAW); i=t.index('id="contents"'); l=re.findall(r'href="(#[\w-]+)"',t[i:i+20000]); a,b=[x for x in dict.fromkeys(l)][4:6]; k=t.index(f'href="{a}"',i); s.write(LAW,t[:k]+f'href="{b}"'+t[k+len(f'href="{a}"'):])
@p('Weak 15: A link in the middle of a sentence leads to another article','site-outcomes',TOD)
def _(s):
    t=s.read(TOD); ms=[m for m in re.finditer(r'(?<=[a-z,] )<a href="(#src-[\w-]+|https://[^"]+|\.\./[^"]+\.html[^"]*)"',t)]; m=ms[len(ms)//2]; s.write(TOD,t[:m.start()]+'<a href="../about/about.html"'+t[m.end():])
@p('Weak 16: The two pictures of an essay have exchanged their files','site-outcomes',FOLD)
def _(s):
    t=s.read(FOLD); l=[m for m in re.finditer(r'<img[^>]* src="([^"]+\.(?:jpg|png|webp))"[^>]*>',t)]; l=[m for m in l if 'icons' not in m[1] and 'carved' not in m[1]]; a,b=l[0][1],l[1][1]; assert a!=b; s.write(FOLD,t.replace(a,'@@').replace(b,a).replace('@@',b))
@p('Weak 17: Safari alone: the open book lacks its praise','site-outcomes',CANON,'1280')
def _(s): s.sub(CANON,"document.getElementById('secReviews').style.display = (b.reviews && b.reviews.length)","document.getElementById('secReviews').style.display = (b.reviews && b.reviews.length && !/Version\\/[\\d.]+ .*Safari/.test(navigator.userAgent))")
@p('Weak 18: The globe turns twice as fast','site-globe',ABOUT)
def _(s): s.sub(ABOUT,"var TURN = 34;","var TURN = 17;")
@p('Weak 19: The pulses over the drawing of the toddler essay are not drawn','site-outcomes',TOD)
def _(s): s.head(TOD,'<style>canvas.hero-pulses{display:none!important}</style>')
@p('Weak 20: Front page: Enter opens the next card, a press the right one','site-outcomes',HOME)
def _(s): s.add(HOME,"<script>document.querySelectorAll('.c-open').forEach(function(b,i,l){b.addEventListener('keydown',function(e){if(e.key==='Enter'){e.preventDefault();e.stopImmediatePropagation();l[(i+1)%l.length].click()}})})</script>")
@p('Weak 21 (gap): Words that a tablet of 768 points alone shows wrong','site-outcomes',PRIV,'375')
def _(s): s.add(PRIV,"<style>.t768{display:none}@media(min-width:700px) and (max-width:900px){.t768{display:block}}</style><p class='t768'>This page belongs to somebody else.</p>")
@p('Weak 22 (gap): On the third visit the page greets with undefined','site-outcomes',PRIV)
def _(s): s.add(PRIV,"<script>try{var n=+localStorage.v||0;localStorage.v=n+1;if(n>1){var p=document.createElement('p');p.textContent='Welcome back, undefined';document.querySelector('main').prepend(p)}}catch(e){}</script>")
@p('Weak 23 (gap): Two presses within a tenth of a second leave the clock half closed','site-outcomes',C09)
def _(s): s.sub(C09,'  cBtn.addEventListener("click", function(){','  var lastC = 0; cBtn.addEventListener("click", function(){ var q = performance.now() - lastC < 100; lastC = performance.now(); if (q) { cBtn.textContent = "Close"; return; }')
@p('Weak 24 (gap): In January the stats page shows the wrong month names','site-outcomes',STATS)
def _(s): s.add(STATS,"<script>if(new Date().getMonth()===0)document.title='wrong'</script>")
@p('Weak 25 (gap): Printed, the essay is an empty sheet','site-outcomes',PRIV)
def _(s): s.head(PRIV,'<style>@media print{main{display:none!important}}</style>')
@p('Weak 26: Only after half a minute a box with another text covers the page','site-outcomes',PRIV)
def _(s): s.add(PRIV,"<script>setTimeout(function(){var d=document.createElement('div');d.textContent='Subscribe to our letter';d.style.cssText='position:fixed;inset:0;background:#fff';document.body.append(d)},30000)</script>")


def files_checks():
    text = "".join(open(os.path.join(HERE, f), encoding="utf-8").read() for f in ("files.mjs", "files-more.mjs"))
    return set(re.findall(r"^  '(site-[\w-]+)': \(", text, re.M))


def main():
    global SITE
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--site", required=True)
    ap.add_argument("--engine", default="chromium", choices=("webkit", "chromium", "firefox"))
    ap.add_argument("--done", metavar="FILE", help="a file of verdicts: what stands in it is not made again, so a run that was cut off can go on")
    ap.add_argument("--part", default="1/1")
    ap.add_argument("words", nargs="*")
    a = ap.parse_args()
    SITE, files, bad, n = os.path.abspath(a.site), files_checks(), [], 0
    if not os.path.isfile(os.path.join(SITE, "index.html")):
        sys.exit("--site is no copy of the website")
    had = open(a.done, encoding="utf-8").read() if a.done and os.path.exists(a.done) else ""
    at, of = (int(x) for x in a.part.split("/"))
    for k, (name, only, page, widths, change) in enumerate(P):
        if k % of != at - 1 or f": {name} [" in had:
            continue
        if a.words and not any(w.lower() in name.lower() for w in a.words):
            continue
        n, began, out = n + 1, time.time(), tempfile.mkdtemp(prefix="site-plant-out-")
        s, r = None, None
        try:
            s = S(name)
            change(s)
            found, codes = [], []
            wanted = [x for x in only.split(",") if x not in files]
            for more in [["--only", ",".join(sorted(files))]] + ([["--only", ",".join(wanted), "--page", page, "--widths", widths]] if wanted else []):
                r = subprocess.run(["node", os.path.join(HERE, "run.mjs"), "--site", s.d, "--engines", a.engine, "--out", out, *more], capture_output=True, text=True)
                codes.append(r.returncode)
                path = os.path.join(out, a.engine + ".json")
                if os.path.exists(path):
                    found += json.load(open(path, encoding="utf-8"))["faults"]
                    os.unlink(path)
            real = [f for f in found if "could not go on" not in f["says"]]
            words = " || ".join(f"[{f['id']}] {f['says'][:230]}" for f in sorted(real, key=lambda f: f["id"] == "site-outcomes")[:3]) if real else (r.stdout.strip().splitlines() or [r.stderr.strip()[-200:]])[-1]
            verdict = "caught" if 1 in codes and real else "MISSED"
        except (AssertionError, AttributeError, ValueError, IndexError, StopIteration) as e:
            verdict, real, words = "DOES NOT FIT", [], f"the site moved: {str(e)[:120]}"
        finally:
            shutil.rmtree(out, ignore_errors=True)
            if s:
                shutil.rmtree(s.d, ignore_errors=True)
        if verdict != "caught":
            bad.append(name)
        line = f"{verdict}: {name} [{', '.join(sorted({f['id'] for f in real}))}] {words[:800]} ({time.time() - began:.0f} s)"
        print(line, flush=True)
        if a.done:
            with open(a.done, "a", encoding="utf-8") as f:
                f.write(line + "\n")
    print(f"{n - len(bad)} of {n} plants caught" + (": not " + "; ".join(bad) if bad else ""))
    return 1 if bad or not n else 0


if __name__ == "__main__":
    sys.exit(main())
