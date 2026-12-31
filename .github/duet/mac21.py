"""mac21.py JOB...: brief 21 in real Safari on GitHub's own Mac. Stands on mac19.py. The page is the site's copy, compared with the live one by the job; spy.js (in the copy alone) says each play, its frames, and a card without its pin."""
import os,sys
_a=sys.argv[:]; exec(open(os.path.dirname(os.path.abspath(__file__))+"/mac19.py").read().split("\nJOBS=dict(")[0])
FI="A-Salon-of-Witnesses/who-killed-aldous-finch.html"
H3,H4,H6="veritys-rule-read-the-room-before-you-write-then-say-nothing-more","the-first-read-told-the-footman-what-to-look-for-the-second-read-found-it","the-story-was-a-transformer-acted-out-in-a-country-house"
SPY=[]; AGENT=AGENT+"\n"+open(os.path.dirname(os.path.abspath(__file__))+"/spy.js").read()
_post=Srv.do_POST
def do_POST(s):
    if s.path=="/__spy":
        b=s.rfile.read(int(s.headers.get("Content-Length") or 0)).decode("utf8","replace"); SPY.extend(json.loads(l) for l in b.splitlines() if l.startswith("[")); return s.out(200,b"{}")
    return _post(s)
Srv.do_POST=do_POST
def heard(name,quiet=("at","move","done")):   # what the page said since the last time, in words
    time.sleep(.5); l=SPY[:]; SPY.clear(); plays=[r for r in l if r[2]=="PLAY"]; fr=[r for r in l if r[2]=="frames"]; end=[r for r in l if r[2]=="END"]
    say(f"  {name}: played {[r[3] for r in plays]}, twice {[r[3] for r in plays if r[4]!='time 1']}, longest frames {[float(r[5].split()[1]) for r in fr]}, over 25 ms {[int(r[6].split()[1]) for r in fr]}, pins left {[r[3] for r in end if r[4]!='pins 0']}, cut {len([r for r in l if r[2]=='cut'])}")
    for r in l:
        if r[2] not in quiet+("PLAY","frames","END"): say("      ",json.dumps(r[1:],ensure_ascii=False)[:420])
    return l
W="var o=[];[].forEach.call(document.querySelectorAll('.placard'),function(c){var r=c.getBoundingClientRect();o.push([r.top,r.height,c.classList.contains('waiting')?1:0])});return {c:o,h:innerHeight,w:innerWidth,y:scrollY}"
def opened21(h=H3,size=None): visit(FI+"?n=%d#%s"%(random.randrange(10**6),h),2.4); top(); s=js(W); H("m "+P(s["w"]*.5,s["h"]*.5)); return s
def roll(dy,n=1,pause=0):   # dy points down the page, by the wheel, in small steps
    k=max(1,abs(int(dy))//24); H(f"wheel 0 {-24 if dy>0 else 24} {k}"); time.sleep(pause)
def pace():
    for w,h in((760,620),(1024,740)):
        window(0,25,w,h); opened21(); n=0
        while js(W)["c"][-1][0]>-200 and n<80: roll(260,pause=.9); n+=1
        heard(f"own pace, window {w} wide, {n} turns of the wheel"); 
        for _ in range(12): roll(-700,pause=.25)
        for _ in range(12): roll(700,pause=.25)
        heard("up again and down again"); opened21(); n=0
        while js(W)["c"][-1][0]>-200 and n<60: roll(900,pause=.12); n+=1
        time.sleep(1.2); heard(f"fast, {n} turns")
def stops():
    window(0,25,1024,620)
    for edge,hh in(("foot",H3),("top",H6)):
        opened21(hh); order=range(9) if edge=="foot" else range(8,-1,-1); heard("open")
        for k,i in enumerate(order):
            part=(1/3,.5,2/3,.25)[k%4]
            for _ in range(40):
                s=js(W); t,h=s["c"][i][:2]; goal=s["h"]-part*h if edge=="foot" else -(1-part)*h; left=t-goal
                if abs(left)<4: break
                step=left if abs(left)<h*part+40 else (abs(left)-h*part-20)*(1 if left>0 else -1); m=max(-400,min(400,step)); q=int(abs(m)//24); m>0; 
                if q: H(f"wheel 0 {-24 if m>0 else 24} {q}")
                r=int(abs(m)-q*24); r and H(f"wheel 0 {-r if m>0 else r} 1"); time.sleep(.25)
            time.sleep(1.6); s=js(W); t,h,w=s["c"][i]; seen=(min(s["h"],t+h)-max(0,t))/h; heard(f"card {i} at the {edge}, wanted {part:.2f}, in sight {seen:.2f}, waiting {w}")
def resized():   # the window made another size in the middle of a movement
    for r in range(2):
        window(0,25,1024,740); opened21(); heard("open")
        for i in range(9):
            for _ in range(60):
                s=js(W); t=s["c"][i][0]
                if t<s["h"]+30: break
                roll(min(400,t-s["h"]-10),pause=.12)
            H("wheel 0 -24 9"); time.sleep((0,.12)[r]); window(*((0,25,700,740) if i%2==0 else (0,25,1024,740))); time.sleep(1.2); heard(f"card {i}, the window made {'narrow' if i%2==0 else 'wide'}")
def zoomed():
    window(0,25,1024,740)
    for k,n in((150,3),(200,2)):   # Command and plus, as a reader does: 115, 125, 150, 175, 200
        opened21(); H(*["key 24 cmd","w 250"]*n); time.sleep(1); say("  zoom",k,"window in the page's own points",js("return [innerWidth,innerHeight]")); opened21(); heard("open")
        for i in(0,1,2):
            for _ in range(60):
                s=js(W); t,h=s["c"][i][:2]
                if t<s["h"]*.4: break
                roll(200,pause=.2)
            time.sleep(1.4)
        l=js("var c=document.querySelectorAll('.placard')[1],s=c.querySelector('.struck s').getBoundingClientRect(),v=c.querySelector('svg').getBoundingClientRect(),g=document.createRange();g.selectNodeContents(c.querySelector('s').firstChild);return {lines:g.getClientRects().length,s:[s.width,s.height],svg:[v.width,v.height],cls:c.className,h:c.getBoundingClientRect().height,sh:c.scrollHeight}"); say("  Ellen's line at",k,l); heard(f"text at {k}")
    H("key 29 cmd"); time.sleep(.5)
def back():
    window(0,25,1024,740); opened21(); 
    for _ in range(8): roll(260,pause=.7)
    heard("read to the third card or so"); y=js("return scrollY"); js("setTimeout(function(){document.querySelector('.amv-list a[href*=canon]').click()},30);return 1"); time.sleep(3.5); H("key 33 cmd"); time.sleep(3); say("  went at",y,"came back at",js("return scrollY")); heard("to the Canon and back"); roll(400,pause=1); heard("read on"); js("setTimeout(function(){location.reload()},30);return 1"); time.sleep(4); heard("loaded anew")
def motion():   # Reduce Motion while the page is open
    def put(v):
        for d,k in(("com.apple.universalaccess","reduceMotion"),("com.apple.Accessibility","ReduceMotionEnabled")): sh("defaults","write",d,k,"-bool",v)
        for x in("com.apple.accessibility.cache.reduce.motion","com.apple.accessibility.reduce.motion.status"): sh("notifyutil","-p",x)
        sh("swift","-e",'import Foundation; for n in ["com.apple.accessibility.api","AXInterfaceReduceMotionStatusDidChange","com.apple.universalaccess.reduceMotion"] { DistributedNotificationCenter.default().postNotificationName(NSNotification.Name(n), object: nil, userInfo: nil, deliverImmediately: true) }',t=60)
    window(0,25,1024,740); opened21(); 
    for _ in range(4): roll(260,pause=.7)
    heard("two cards or so"); put("true"); time.sleep(2); say("  the page hears of it:",js("return matchMedia('(prefers-reduced-motion: reduce)').matches")); heard("Reduce Motion on in the open page")
    for _ in range(12): roll(300,pause=.4)
    heard("read on"); opened21(); 
    for _ in range(16): roll(300,pause=.3)
    heard("opened anew with it"); put("false"); time.sleep(2); say("  off again:",js("return matchMedia('(prefers-reduced-motion: reduce)').matches")); heard("off again")
def pics():   # the bare engine, where a picture of a page is not white: each card after its movement beside the same card without the script's work
    sh("swiftc","-swift-version","5","-O",".github/duet/web.swift","-o",".duet/web",t=240); import mac14; w=mac14.E(); base=LOCAL+FI
    from subprocess import run
    for name,wd,ht,z in(("phone",375,640,1),("tablet",760,900,1),("wide",1100,700,1),("phone150",375,640,1.5),("phone200",375,640,2),("wide200",1100,700,2)):
        w.do("POST","/window/rect",{"width":wd,"height":ht}); w.ask(do="zoom",k=z); w.do("POST","/url",{"url":base+"?z=%d"%random.randrange(10**6)}); time.sleep(2.5)
        say("  ",name,w.js("return [innerWidth,innerHeight,matchMedia('(prefers-reduced-motion:reduce)').matches,document.querySelectorAll('.pinned').length]"))
        for i in range(9):
            w.js("var c=document.querySelectorAll('.placard')[arguments[0]],r=c.getBoundingClientRect();window.scrollTo({top:scrollY+r.top-innerHeight*.3,behavior:'instant'});return 1",i)
            if i in(0,1) and z==1:
                for f in range(7): w.shot(f"{name}-c{i}-move{f}")
            time.sleep(1.6); g=w.js("var c=document.querySelectorAll('.placard')[arguments[0]],r=c.getBoundingClientRect();return [r.left,r.top,r.width,r.height,c.className]",i); w.shot(f"{name}-c{i}-after"); w.js("document.querySelectorAll('.placard')[arguments[0]].classList.remove('pinned');return 1",i); time.sleep(.25); w.shot(f"{name}-c{i}-plain"); say("    card",i,g)
    w.p.kill()
JOBS=dict(pace=pace,stops=stops,resized=resized,zoomed=zoomed,back=back,motion=motion,pics=pics,calm=lambda: say("  reduce motion",js("return matchMedia('(prefers-reduced-motion:reduce)').matches")))
def quietread(): window(0,25,1024,740); opened21(); [roll(300,pause=.3) for _ in range(20)]; heard("read with Reduce Motion"); say("  cards with a drawing of the script",js("return document.querySelectorAll('.pinned,.thread-pin').length"))
JOBS["quietread"]=quietread
def back2():   # another page and back, by a real press; then the page loaded anew
    window(0,25,1024,740)
    for r in range(3):
        opened21()
        for _ in range(8): roll(260,pause=.6)
        roll(-120,pause=1); heard(f"round {r+1}, read on"); y=js("return scrollY"); top(); q=js("var e=document.querySelector('.am-band-home'),r=e.getBoundingClientRect();return [r.left+r.width/2,r.top+r.height/2]"); H("go 200 "+P(*q),"w 100","d","w 40","u"); time.sleep(3); say("  now on",js("return location.pathname")); H("key 33 cmd"); time.sleep(2.5); say("  went at",y,"came back at",js("return [location.pathname,scrollY]")); heard("back"); H("m 500 400"); roll(500,pause=1); roll(500,pause=1); roll(-900,pause=1.5); heard("read on and up")
        H("key 15 cmd"); time.sleep(4); heard("loaded anew"); roll(600,pause=1.5); heard("read on")
JOBS["back2"]=back2
if __name__=="__main__":
    start()
    for j in sys.argv[1:]:
        say("JOB",j); t=time.time()
        try: (n==0 and first()); JOBS[j]()
        except Exception as e:
            import traceback; say("  STOPPED",j,type(e).__name__,str(e)[:300]); say(traceback.format_exc()[-600:])
        say("  took",round(time.time()-t),"s")
    say("END")
