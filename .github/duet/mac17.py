"""mac17.py [safari|engine] JOB...: brief 17 on a Mac, on the live site. "safari" is real Safari through safaridriver (GitHub's own Mac);
"engine" is the Mac's web engine in a window that nobody sees. No setting of a Mac is changed, nothing is sent."""
import sys,time,json,subprocess,os
sys.path.insert(0,".github/duet")
import mac14
from mac14 import W,E,say,osa,ax
LIVE="https://artificial-minds.org/"; F="can-artificial-minds-feel/"; mac14.SITE=LIVE+F
AT={"home":"index.html","feel":F+"can-artificial-minds-feel.html","law":"artificial-minds-and-the-law/artificial-minds-and-the-law.html","truck":"feeding-an-ai-agent-the-facts/your-order-is-on-the-truck.html","about":"about/about.html","c1":F+"c01-mirror-search.html","c5":F+"c08-where-light-begins.html"}
STATE="""var m=document.getElementById('am-mini'),V=function(e){var r=e.getBoundingClientRect(),c=getComputedStyle(e);return r.width>0&&r.height>0&&c.visibility!='hidden'};
var rows=function(sel){var o=[];[].forEach.call(m.querySelectorAll(sel),function(e){if(!V(e))return;var r=e.getBoundingClientRect(),y=Math.round(r.top),l=o[o.length-1];if(!l||Math.abs(l.y-y)>4)o.push(l={y:y,n:0,w:[]});l.n++;l.w.push(Math.round(r.width*10)/10)});return o.map(function(l){var a=Math.min.apply(0,l.w),b=Math.max.apply(0,l.w);return l.n+'x'+(b-a>1?a+'-'+b:b)})};
var L=m.querySelector('.am-exp-line'),M=m.querySelector('.am-more'),out=[];[].forEach.call(m.querySelectorAll('a,button,span.here,.nm,.amv-t'),function(e){if(!V(e))return;var r=e.getBoundingClientRect();if(r.right>m.getBoundingClientRect().right+1||r.left<-1)out.push(e.textContent.trim().slice(0,20));if((e.matches('.nm,.amv-t'))&&e.scrollWidth>e.clientWidth+1&&getComputedStyle(e).display!='inline')out.push('CUT '+e.textContent.trim().slice(0,20))});
return {open:m.matches(':popover-open'),w:innerWidth,h:innerHeight,art:rows('.amv-list li'),exp:rows('.five li'),more:!!M&&V(M),line:L?L.getAttribute('aria-expanded'):'none',side:m.scrollWidth-m.clientWidth,high:m.scrollHeight,room:m.clientHeight,at:Math.round(m.scrollTop),page:Math.round(scrollY),out:out.slice(0,6),font:getComputedStyle(document.documentElement).fontSize}"""
def st(w,n):
    s=w.js(STATE); s and say(f"    {n}: {s['w']}x{s['h']} open {s['open']} articles {s['art']} experiments {s['exp']} Load more {s['more']} line {s['line']} high {s['high']} of {s['room']} at {s['at']} page at {s['page']} sideways {s['side']}"+(f" OUT {s['out']}" if s['out'] else "")); return s
def url(w,k,wait=1.6): w.do("POST","/url",{"url":LIVE+AT.get(k,k)}); time.sleep(wait)
def wide(a,b):   # GitHub's own Mac alone
    subprocess.run(["clang","-fobjc-arc","-framework","Foundation","-framework","CoreGraphics",".github/duet/wide.m","-o",".duet/wide"]); p=subprocess.Popen([".duet/wide",str(a),str(b)],stdout=subprocess.PIPE,text=True); say(p.stdout.readline().strip()); time.sleep(2)
class R(W):   # what a driver photographs of this Safari is white, so the screen itself is photographed
    def shot(s,name,win=True): return W.shot(s,name,True)
def quiet(w):   # the site's visit counter skips this browser
    w.do("POST","/url",{"url":LIVE+"robots.txt"}); time.sleep(1); say("counter off:",w.js("localStorage.setItem('skipgc','t');return localStorage.getItem('skipgc')"))
def size(w,a,b): w.do("POST","/window/rect",{"x":0,"y":0 if isinstance(w,E) else 25,"width":a,"height":b}); time.sleep(.6)
AT_="""var e=[].filter.call(document.querySelectorAll(arguments[0]),function(e){return e.getBoundingClientRect().width>0})[arguments[1]||0];if(!e)return null;e.scrollIntoView({block:'nearest',behavior:'instant'});var r=e.getBoundingClientRect();return {x:r.left+r.width/2,y:r.top+r.height/2,h:innerHeight,t:e.textContent.trim().slice(0,30)}"""
def press(w,sel,k=0,wait=.7):
    p=w.js(AT_,sel,k)
    if not p: say("    NOT FOUND",sel,k); return None
    time.sleep(.15); w.mouse([{"type":"pointerMove","duration":60,"x":round(p["x"]),"y":round(p["y"])},{"type":"pointerDown","button":0},{"type":"pause","duration":50},{"type":"pointerUp","button":0}]); time.sleep(wait); return p
def burger(w,wait=.6): return press(w,".am-burger",0,wait)
def scr(w): return w.js("return [screen.width,screen.height,devicePixelRatio]")
def widest(w): widths(w,((3200,1100),(3840,1100)))
def widths(w,sizes=None):
    s=scr(w); say("SCREEN",s)
    for a,b in sizes or ((575,700),(820,700),(1024,740)) if s[0]<1200 else ((1280,800),(1440,900),(1920,1000),(2560,1100),(3200,1100),(3840,1100)):
        size(w,a,b); say("WINDOW asked",a,b)
        for k in ("home","law","c1","truck"):
            url(w,k); w.js("scrollTo({top:300,behavior:'instant'});return 1"); time.sleep(.3); w.js("scrollBy({top:-60,behavior:'instant'});return 1"); time.sleep(.5); burger(w); st(w,k+" opened"); w.shot(f"w{a}-{k}-open")
            if k in("law","truck"): press(w,".am-exp-line"); st(w,k+" line"); w.shot(f"w{a}-{k}-line")
            q=w.js("var m=document.querySelector('#am-mini .am-more');return m&&m.getBoundingClientRect().width>0"); 
            if q: press(w,".am-more"); st(w,k+" more"); w.shot(f"w{a}-{k}-more")
            w.js("document.getElementById('am-mini').scrollTo({top:99999,behavior:'instant'});return 1"); time.sleep(.3); st(w,k+" foot"); w.shot(f"w{a}-{k}-foot")
            burger(w); st(w,k+" shut")
def slow(w):   # the width drawn slowly with the menu open: every 6 points, and what changes
    s=scr(w); top=int(s[0])
    for k,more,line in (("home",False,False),("law",False,True),("law",True,True)):
        size(w,top,760); url(w,k); burger(w); line and press(w,".am-exp-line"); more and press(w,".am-more"); last=None; bad=0; n=0
        for x in list(range(top,574,-6 if top<1200 else -14))+list(range(575,top,14 if top<1200 else 34)):
            w.do("POST","/window/rect",{"x":0,"y":0 if isinstance(w,E) else 25,"width":x,"height":760}); time.sleep(.03); v=w.js(STATE); n+=1
            if not v: continue
            shape=(len(v['art']),[int(q.split('x')[0]) for q in v['art']],[int(q.split('x')[0]) for q in v['exp']],v['more'],v['line'],v['open'])
            if v['side']>0 or v['out'] or not v['open']: bad+=1; bad<9 and say("    WRONG at",v['w'],v['side'],v['out'],v['open'])
            if shape!=last: say(f"    from {v['w']}: articles {v['art']} experiments {v['exp']} more {v['more']} line {v['line']}"); last=shape
        say(f"  {k} more={more} line={line}: {n} widths, {bad} wrong"); w.shot(f"slow-{k}-{int(more)}")
LIFT="""var e=[].filter.call(document.querySelectorAll(arguments[0]),function(e){return e.getBoundingClientRect().width>0})[arguments[1]],o=[];if(!e)return null;[e].concat([].slice.call(e.querySelectorAll('*'))).forEach(function(x){var c=getComputedStyle(x),t=[c.transform!='none'?c.transform:'',c.translate&&c.translate!='none'?'translate '+c.translate:'',c.scale&&c.scale!='none'?'scale '+c.scale:'',c.boxShadow!='none'?'shadow':''].filter(Boolean).join(' ');if(t)o.push(x.className&&x.className.baseVal===undefined?(x.tagName+'.'+x.className):x.tagName, t)});return e.className+' | '+o.join(' ; ')"""
def hover(w,sel,name):
    n=w.js("return [].filter.call(document.querySelectorAll(arguments[0]),function(e){return e.getBoundingClientRect().width>0}).length",sel) or 0; seen={}
    for i in range(n):
        p=w.js(AT_,sel,i); w.mouse([{"type":"pointerMove","duration":0,"x":3,"y":3}]); time.sleep(.45)
        w.mouse([{"type":"pointerMove","duration":120,"x":round(p["x"]),"y":round(p["y"])}]); tr=[]
        for _ in range(8): tr.append(w.js(LIFT,sel,i)); time.sleep(.06)
        up=[x for x in tr if x and x.split(' | ')[1]]; key=(up[len(up)//2].split(' | ')[1][:230] if up else "NOTHING MOVES"); seen.setdefault(key,[]).append(p["t"])
        if i in(0,n-1): w.shot(f"hover-{name}-{i}")
    for k,v in seen.items(): say(f"    {name}: {len(v)} of {n} cards: {k} | {v if len(v)<6 else str(v[:2])+'...'}")
def lifts(w):
    size(w,1280,800); url(w,"law"); burger(w); press(w,".am-exp-line"); hover(w,"#am-mini .amv-list a","articles"); hover(w,"#am-mini .five a","experiments")
    url(w,"home"); burger(w); hover(w,"#am-mini .five a","experiments-home")
    url(w,"feel"); hover(w,"nav.five a","contents"); st(w,"feel")
def ring(w): return w.js("var a=document.activeElement,c=getComputedStyle(a),r=a.getBoundingClientRect();return a.tagName+' '+(a.getAttribute('aria-label')||a.textContent).replace(/\\s+/g,' ').trim().slice(0,34)+' | outline '+(c.outlineStyle=='none'?'none':c.outlineWidth+' '+c.outlineStyle)+' ring '+a.matches(':focus-visible')+' in menu '+!!a.closest('#am-mini')+' y '+Math.round(r.top)+'-'+Math.round(r.bottom)+' of '+innerHeight")
TAB,ENTER,ESC,ALT="\ue004","\ue007","\ue00c","\ue00a"
def key(w,c,alt=False):
    a=[{"type":"keyDown","value":ALT}] if alt else []; a+=[{"type":"keyDown","value":c},{"type":"keyUp","value":c}]+([{"type":"keyUp","value":ALT}] if alt else [])
    w.do("POST","/actions",{"actions":[{"type":"key","id":"k","actions":a}]}); time.sleep(.3)
def keys(w):
    size(w,1100,760)
    for alt in (False,True):
        url(w,"law"); say("  Tab"+(" with Option" if alt else "")+" alone:")
        for i in range(6): key(w,TAB,alt); say("    ",i+1,ring(w))
    url(w,"law"); k=0
    while k<14 and "Menu" not in (ring(w) or ""): key(w,TAB,True); k+=1
    say("  the Menu button after",k,"steps:",ring(w)); key(w,ENTER); time.sleep(.5); st(w,"after Enter"); w.shot("keys-open")
    for i in range(24):
        key(w,TAB,True); r=ring(w); say("    ",i+1,r)
        if "Load more" in r and i<8: key(w,ENTER); time.sleep(.4); say("      Enter:",ring(w)); st(w,"Load more by Enter"); w.shot("keys-more")
        if "Experiments" in r: key(w,ENTER); time.sleep(.5); say("      Enter:",ring(w)); st(w,"line by Enter"); w.shot("keys-line")
        if "Grammar" in r: w.shot("keys-card"); break
    key(w,ENTER); time.sleep(2.5); say("  Enter on the card:",w.js("return location.pathname")); w.do("POST","/back",{}); time.sleep(1.5); st(w,"after Back"); say("  ",ring(w))
    url(w,"law"); k=0
    while k<14 and "Menu" not in (ring(w) or ""): key(w,TAB,True); k+=1
    key(w,ENTER); time.sleep(.5); key(w,TAB,True); key(w,TAB,True); key(w,ESC); time.sleep(.5); st(w,"after Escape"); say("  after Escape:",ring(w))
def closing(w):
    size(w,1280,800)
    for how in ("x","beside","escape","back","wheel"):
        url(w,"home"); url(w,"law"); w.js("scrollTo({top:900,behavior:'instant'});return 1"); time.sleep(.4); w.js("scrollBy({top:-60,behavior:'instant'});return 1"); time.sleep(.5); y=w.js("return Math.round(scrollY)"); burger(w); s=st(w,how+" open")
        if how=="x": burger(w)
        if how=="beside": w.mouse([{"type":"pointerMove","duration":50,"x":640,"y":round(s['h']-20)},{"type":"pointerDown","button":0},{"type":"pause","duration":40},{"type":"pointerUp","button":0}]); time.sleep(.6)
        if how=="escape": key(w,ESC) if not isinstance(w,E) else None; time.sleep(.5)
        if how=="back": w.do("POST","/back",{}); time.sleep(1.5)
        if how=="wheel" and not isinstance(w,E):
            press(w,".am-more"); press(w,".am-exp-line"); st(w,"all open")
            for dy in (300,900,900,-300,-2000,-900): w.do("POST","/actions",{"actions":[{"type":"wheel","id":"wh","actions":[{"type":"scroll","x":600,"y":400,"deltaX":0,"deltaY":dy,"duration":200}]}]}); time.sleep(.5); st(w,f"wheel {dy}")
            burger(w)
        say(f"  {how}: page was at {y}, now {w.js('return Math.round(scrollY)')}, address {w.js('return location.pathname')}"); st(w,how+" after")
def contents(w):
    for a,b in ((700,760),(1280,800)):
        size(w,a,b); url(w,"feel"); say("  the five in Contents:",w.js("return [].map.call(document.querySelectorAll('nav.five li'),function(e){var r=e.getBoundingClientRect();return Math.round(r.left)+','+Math.round(r.top+scrollY)+' '+Math.round(r.width)+'x'+Math.round(r.height)})")); w.js("document.querySelector('nav.five').scrollIntoView({block:'center',behavior:'instant'});return 1"); time.sleep(.5); w.shot(f"contents-{a}")
        for i in range(5):
            url(w,"feel"); p=press(w,"nav.five a",i,2.2); y=0; n=w.do("GET","/window/handles") if not isinstance(w,E) else 1; u=w.js("return location.pathname.split('/').pop()+' | '+document.title"); say(f"    {p and p['t']}: {u}, windows {n if n==1 else len(n or [])}")
            if not isinstance(w,E): w.do("POST","/back",{}); time.sleep(1.6); q=w.js("var r=document.querySelectorAll('nav.five a')[arguments[0]].getBoundingClientRect();return [Math.round(scrollY),Math.round(r.top),innerHeight]",i); say("      Back: page at, card at, window high:",q,"was at",round(p['y']) if p else None)
def ends(w):   # the cards at the end of each experiment
    size(w,1280,800)
    for i in (1,2,3,4,5):
        w.go(i); time.sleep(.5)
        try: mac14.FIN[i](w)
        except Exception as e: say("  STOPPED",i,type(e).__name__,str(e)[:100])
        time.sleep(1); v=w.js("return [].map.call(document.querySelectorAll('nav.five li'),function(e){var r=e.getBoundingClientRect();return Math.round(r.top+scrollY)+' '+Math.round(r.width)})"); say(f"  end of {i}: cards {v}"); hover(w,"nav.five a",f"end{i}")
def f4(w):
    w.click("Start",wait=1.4)
    for i in range(3): w.click("Show me",wait=.9); w.click("Next picture" if i<2 else "Go to part 2",wait=1.2)
    w.click("Close all the gaps",wait=1.4); w.click("What does this mean?")
mac14.FIN[4]=f4
def wheel(w):   # the wheel of a mouse over the open menu, past both of its ends: does the page behind stay?
    subprocess.run(["swiftc","-O",".github/duet/wheel.swift","-o",".duet/wheel"]); size(w,1000,640)
    for k in ("law","home"):
        url(w,k); w.js("scrollTo({top:900,behavior:'instant'});return 1"); time.sleep(.4); w.js("scrollBy({top:-60,behavior:'instant'});return 1"); time.sleep(.5); burger(w); press(w,".am-more")
        if k=="law": press(w,".am-exp-line")
        st(w,k+" all open")
        for dy,n in ((-12,20),(-30,40),(-30,40),(12,20),(30,60),(30,40)): subprocess.run([".duet/wheel","500","400",str(dy),str(n)]); time.sleep(.9); st(w,f"wheel {dy} x {n}")
        w.shot("wheel-"+k); burger(w); st(w,k+" shut")
        subprocess.run([".duet/wheel","500","400","-20","20"]); time.sleep(.7); st(w,"the page alone, wheel after it")
def side(w):   # the same in the bare engine, for a picture; and the first opening at such a size, with no drawing at all
    P="var m=document.getElementById('am-mini'),c=getComputedStyle(m);m.scrollLeft=99;var l=m.scrollLeft;return [l,c.paddingRight,m.offsetWidth-m.clientWidth,m.scrollHeight,m.clientHeight,innerWidth]"
    for x in (1612,1836,1822):
        for h in (range(702,716,2) if isinstance(w,E) else range(754,768,2)):
            size(w,x+60,h); url(w,"home",1); burger(w); size(w,x,h); a=w.js(P); w.shot(f"side-{x}-{h}") if a and a[0]>0 else None
            url(w,"home",1); burger(w); b=w.js(P); say("   ",x,h,"drawn narrower:",a,"opened there:",b)
def frame(w):   # Where the Light Begins, larger text at the widths of an iPad: does the frame of the open Sources stand round the words?
    J="""var b=document.querySelector('.apx2-box'),r=b.getBoundingClientRect(),l=1e9,R=-1e9,T=1e9,B=-1e9,h=[].filter.call(document.querySelectorAll('.apx h3,.apx li'),function(e){return e.getBoundingClientRect().height>0});
    h.forEach(function(e){var g=document.createRange();g.selectNodeContents(e);[].forEach.call(g.getClientRects(),function(q){if(q.width<1)return;l=Math.min(l,q.left);R=Math.max(R,q.right);T=Math.min(T,q.top);B=Math.max(B,q.bottom)})});
    return b.hidden?'HIDDEN':[r.left,r.right,l,R,r.top,T,r.bottom,B,innerWidth,document.documentElement.scrollWidth].map(function(n){return Math.round(n*10)/10})"""
    for a in ((744,820,834,1024,1032) if isinstance(w,E) else (744,820,1024)):
        size(w,a,1000 if isinstance(w,E) else 740); w.go(5); time.sleep(.5); mac14.f5(w); time.sleep(.8); w.js("document.querySelector('.apx').scrollIntoView({block:'center',behavior:'instant'});return 1"); time.sleep(.5); w.click("Sources"); say("    open:",w.js("return [].map.call(document.querySelectorAll('.apx [aria-expanded]'),function(e){return e.tagName+e.getAttribute('aria-expanded')}).join(' ')")); time.sleep(1.2)
        for z in (100,115,125,150,175,200):
            w.js("document.documentElement.style.fontSize=arguments[0]+'%';dispatchEvent(new Event('resize'));return 1",z); time.sleep(.9); v=w.js(J)
            ok=isinstance(v,list) and v[0]<v[2]-4 and v[1]>v[3]+4 and v[4]<v[5] and v[6]>v[7] and v[0]>=0
            say(f"    {a} wide, text {z} %: {'round the words' if ok else 'WRONG'} {v}")
            if isinstance(w,E) and z in (100,125,150,200): w.js("document.querySelector('.apx2-box').scrollIntoView({block:'center',behavior:'instant'});return 1"); time.sleep(.3); w.shot(f"frame-{a}-{z}")
def stay(w):   # a width drawn quickly and let go: does the menu stay sideways?
    for k in ("home","law"):
        for more in (False,True):
            size(w,1900,760); url(w,k); burger(w); more and press(w,".am-more")
            for x in (1860,1836,1822,1700,1612,1500,1300,1150,1000,905,890,700,1000,1300,1612,1836):
                for y in range(x+60,x,-15): w.do("POST","/window/rect",{"x":0,"y":25,"width":y,"height":760}); time.sleep(.02)
                w.do("POST","/window/rect",{"x":0,"y":25,"width":x,"height":760}); time.sleep(1.0); s=w.js(STATE); v=w.js("var m=document.getElementById('am-mini'),c=getComputedStyle(m);m.scrollLeft=99;var l=m.scrollLeft;m.scrollLeft=0;return [l,c.paddingRight,m.offsetWidth-m.clientWidth,document.documentElement.clientWidth]")
                if s and (s['side']>0 or v[0]>0): say("    STAYS SIDEWAYS",k,more,s['w'],s['side'],"scrolls by, padding right, bar, page width:",v,s['art'],s['high'],s['room']); w.shot(f"sideways-{k}-{x}")
        say(" ",k,"done")
def hand(w):   # Safari with no driver, a real pointer, pictures of its window. The places come from the driver's own session, in the same window
    subprocess.run(["swiftc","-O",".github/duet/hand.swift","-o",".duet/hand"]); W0,H0=1020,720; plan=[]
    P_="""var e=[].filter.call(document.querySelectorAll(arguments[0]),function(e){return e.getBoundingClientRect().width>0})[arguments[1]];if(!e)return null;var r=e.getBoundingClientRect();return [r.left+r.width/2,r.top+r.height/2]"""
    size(w,W0,H0); top=H0-(w.js("return innerHeight") or 0)+25
    for k in ("home","law","feel","c1"):
        url(w,k); a={"burger":w.js(P_,".am-burger",0)}; burger(w)
        if k=="law": a["line"]=w.js(P_,".am-exp-line",0); press(w,".am-exp-line")
        a["foot"]=w.js("return document.getElementById('am-mini').scrollTop"); a["art"]=w.js(P_,"#am-mini .amv-list a",1); a["exp"]=w.js(P_,"#am-mini .five a",2); a["more"]=w.js(P_,".am-more",0); plan.append((k,a))
    say("  top of the page at",top,plan); w.do("DELETE",""); w.p.kill(); time.sleep(1); subprocess.run(["osascript","-e",'tell application "Safari" to quit']); time.sleep(2)
    H=lambda *x: subprocess.run([".duet/hand",*[str(q) for q in x]]); at=lambda q: (q[0],q[1]+top)
    def snap(n): mac14.snap(n)
    subprocess.run(["open","-a","Safari",LIVE+"index.html#toggle-goatcounter"]); time.sleep(8); snap("hand-first"); say(osa('tell application "System Events" to key code 36')); time.sleep(1)
    say(osa('tell application "System Events" to tell process "Safari" to set position of window 1 to {0, 25}'),osa('tell application "System Events" to tell process "Safari" to set size of window 1 to {%d, %d}'%(W0,H0)),osa('tell application "System Events" to tell process "Safari" to get {position, size} of window 1'))
    for k,a in plan:
        subprocess.run(["open","-a","Safari",LIVE+AT[k]]); time.sleep(5); H("click",*at(a["burger"])); time.sleep(1.2); snap("hand-"+k+"-open")
        if a.get("line"): H("click",*at(a["line"])); time.sleep(1); snap("hand-"+k+"-line")
        for q in ("art","exp"):
            if a.get(q): H("glide",10,at(a[q])[1],*at(a[q])); time.sleep(.7); snap(f"hand-{k}-hover-{q}"); time.sleep(.6); snap(f"hand-{k}-hover-{q}2")
        if a.get("more"): H("click",*at(a["more"])); time.sleep(1); snap("hand-"+k+"-more")
JOBS=dict(frame=frame,side=side,widest=widest,hand=hand,stay=stay,wheel=wheel,widths=widths,slow=slow,lifts=lifts,keys=keys,closing=closing,contents=contents,ends=ends)
if __name__=="__main__":
    if "side" in sys.argv and os.environ.get("RUNNER_ENVIRONMENT")=="github-hosted": subprocess.run(["defaults","write","-g","AppleShowScrollBars","-string","Always"])   # GitHub's own Mac, thrown away afterwards
    sys.argv[1].startswith("wide") and wide(*map(int,sys.argv[1][4:].split("x"))); w=E() if sys.argv[1]=="engine" else R(); say("Browser",w.js("return navigator.userAgent")); quiet(w)
    for j in sys.argv[2:]:
        say("JOB",j); t=time.time()
        try: JOBS[j](w)
        except Exception as e: say("  STOPPED",j,type(e).__name__,str(e)[:200])
        say("  took",round(time.time()-t),"s")
    if not isinstance(w,E) and "hand" not in sys.argv: w.do("DELETE","")
    w.p.kill(); say("END")
