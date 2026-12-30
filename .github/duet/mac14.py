"""mac14.py PLAN: Safari on this Mac through safaridriver, on the site's copy at 127.0.0.1:49272. Prints what it does, pictures in duet-out/round-1/mac."""
import base64,json,os,subprocess,sys,time,urllib.request,urllib.error
OUT="duet-out/round-1/mac/"; SITE="http://127.0.0.1:49272/can-artificial-minds-feel/"
PG={1:"c01-mirror-search.html",2:"c03-two-reports.html",3:"c05-grammar-trap.html",4:"c09-stitched-movie.html",5:"c08-where-light-begins.html",0:"can-artificial-minds-feel.html"}
n=0
def say(*a): print(*a,flush=True)
class W:
    def __init__(s,port=4444):
        s.p=subprocess.Popen(["safaridriver","-p",str(port)]); s.b=f"http://127.0.0.1:{port}"; time.sleep(2)
        r=s.call("POST","/session",{"capabilities":{"alwaysMatch":{"browserName":"safari"}}})
        if not r: say("DUET no session: see the line above"); s.p.kill(); sys.exit(0)
        s.s="/session/"+r["sessionId"]; say("Safari",r["capabilities"].get("browserVersion"),r["capabilities"].get("platformVersion"))
    def call(s,m,p,d=None):
        q=urllib.request.Request(s.b+p,method=m,data=None if d is None else json.dumps(d).encode(),headers={"Content-Type":"application/json"})
        try: return json.load(urllib.request.urlopen(q,timeout=90))["value"]
        except urllib.error.HTTPError as e: v=json.load(e)["value"]; say("  DRIVER",v.get("error"),str(v.get("message"))[:160]); return None
    def do(s,m,p,d=None): return s.call(m,s.s+p,d)
    def js(s,t,*a): return s.do("POST","/execute/sync",{"script":t,"args":list(a)})
    def go(s,i,h=""): s.do("POST","/url",{"url":SITE+PG[i]+h}); time.sleep(1.2)
    def shot(s,name,win=False):
        global n; n+=1; f=OUT+f"{n:03d}-{name}"
        if win: subprocess.run(["screencapture","-x",f+".png"])
        else: open(f+".png","wb").write(base64.b64decode(s.do("GET","/screenshot") or ""))
        subprocess.run(["sips","-s","format","jpeg","-s","formatOptions","80",f+".png","--out",f+".jpg"],capture_output=True); os.path.exists(f+".png") and os.remove(f+".png")
    def where(s,sel,k=0):   # the middle of a thing, by its words or its selector
        return s.js("""var t=arguments[0],k=arguments[1],l=[].slice.call(document.querySelectorAll('button,a,textarea,[role=slider],[role=application]')).filter(function(e){var r=e.getBoundingClientRect(),v=(e.getAttribute('aria-label')||e.textContent).replace(/\\s+/g,' ').trim();return r.width>0&&getComputedStyle(e).visibility!='hidden'&&(t[0]=='#'?('#'+e.id)==t:v==t||v.indexOf(t)==0)});var e=l[k]||(t[0]=='#'&&document.querySelector(t));if(!e)return null;var r=e.getBoundingClientRect();return {x:r.left+r.width/2,y:r.top+r.height/2,l:r.left,t:r.top,r:r.right,b:r.bottom,h:innerHeight,w:innerWidth}""",sel,k)
    def mouse(s,acts): return s.do("POST","/actions",{"actions":[{"type":"pointer","id":"m","parameters":{"pointerType":"mouse"},"actions":acts}]})
    def click(s,sel,k=0,times=1,wait=.9):
        p=s.where(sel,k)
        if not p: say("NOT FOUND",sel,k); return
        out=p["y"]>p["h"]-2 or p["y"]<2
        if out: say(f"  NEEDED A SCROLL: '{sel}' at {p['t']:.0f} to {p['b']:.0f} of {p['h']}"); s.js("scrollBy(0,arguments[0])",p["y"]-p["h"]/2); time.sleep(.4); p=s.where(sel,k)
        a=[{"type":"pointerMove","duration":60,"x":round(p["x"]),"y":round(p["y"])}]
        for _ in range(times): a+=[{"type":"pointerDown","button":0},{"type":"pause","duration":40},{"type":"pointerUp","button":0},{"type":"pause","duration":60}]
        s.mouse(a); time.sleep(wait); return p
    def drag(s,x,y,x2,y2,ms=400): s.mouse([{"type":"pointerMove","duration":0,"x":round(x),"y":round(y)},{"type":"pointerDown","button":0},{"type":"pointerMove","duration":ms,"x":round(x2),"y":round(y2)},{"type":"pause","duration":80},{"type":"pointerUp","button":0}]); time.sleep(.5)
    def keys(s,t):
        a=[]; [a.extend([{"type":"keyDown","value":c},{"type":"keyUp","value":c}]) for c in t]; s.do("POST","/actions",{"actions":[{"type":"key","id":"k","actions":a}]}); time.sleep(.25)
    def text(s,sel="main"): return s.js("return document.querySelector(arguments[0]).innerText",sel)
    def fit(s,name):   # what is cut, what stands out of the window, how far the page can be scrolled
        r=s.js("""var o=[],w=innerWidth;document.querySelectorAll('main *,#after *').forEach(function(e){var c=getComputedStyle(e);if(c.visibility=='hidden'||!e.offsetParent||e.closest('.vh,[aria-hidden=true]'))return;var r=e.getBoundingClientRect();if(r.width>1&&(r.right>w+1||r.left<-1)&&!e.closest('.five'))o.push('OUT '+e.tagName+'.'+e.className+' '+Math.round(r.right));if((c.overflow=='hidden'||c.overflowX=='hidden')&&e.scrollWidth>e.clientWidth+2&&e.textContent.trim()&&c.textOverflow!='ellipsis')o.push('CUT '+e.tagName+'.'+e.className)});return {w:w,h:innerHeight,doc:document.documentElement.scrollHeight,y:Math.round(scrollY),o:o.slice(0,8)}""")
        say(f"  {name}: window {r['w']}x{r['h']}, page {r['doc']} high, at {r['y']}",r['o'] or "")

class E(W):   # the Mac's web engine without Safari's window: used where Safari itself may not be driven
    def __init__(s): s.p=subprocess.Popen([".duet/web",os.path.abspath(".duet/print.pdf")],stdin=subprocess.PIPE,stdout=subprocess.PIPE,text=True)
    def ask(s,**k): s.p.stdin.write(json.dumps(k)+"\n"); s.p.stdin.flush(); v=json.loads(s.p.stdout.readline())["value"]; return v if not(isinstance(v,str) and v.startswith("ERROR")) else say("  SCRIPT",v)
    def do(s,m,p,d=None):
        if p=="/url": return s.ask(do="url",url=d["url"])
        if p=="/execute/sync": return s.ask(do="js",script=d["script"],args=d["args"])
        if p=="/screenshot": return s.ask(do="shot")
        if p=="/window/rect": return s.ask(do="size",w=d["width"],h=d["height"]) if d else ""
        if p=="/print": return s.ask(do="print")
        if p=="/actions" and d["actions"][0]["type"]=="pointer": return s.ask(do="mouse",acts=d["actions"][0]["actions"])
    def keys(s,t): s.ask(do="text",text=t); time.sleep(.3)
LONG="When I look for the one who is looking I only ever find another look, and then a small warm feeling somewhere behind my eyes that says hello."
def mirror(w,p,line="I found only words"):
    w.go(1); w.shot(p+"-first"); w.fit(p+"-first"); w.click("Start"); w.shot(p+"-s1"); w.fit(p+"-s1")
    for i,a in enumerate(["Found it","Can’t find it","I’m not sure","Behind my eyes","Can’t find it","A thought"],2): w.click(a); (i in(5,7)) and w.shot(p+f"-s{i}"); w.fit(p+f"-s{i}")
    w.keys(line); w.shot(p+"-typed"); say("  the field holds",repr(w.js("return document.querySelector('#line').value"))); w.click("See both lines"); w.shot(p+"-end"); w.fit(p+"-end")
def cards(w,p,g="hmmhmhhm"):
    w.go(2); w.shot(p+"-first"); w.click("Start",wait=1.1); w.shot(p+"-c1"); w.fit(p+"-c1")
    for i,x in enumerate(g,1): w.click("Human" if x=="h" else "Machine",wait=1.4); (i<3) and w.shot(p+f"-back{i}"); w.click("Next" if i<8 else "See results",wait=1.1)
    w.shot(p+"-end"); w.fit(p+"-end"); say("  ",w.text("#line"))
def grammar(w,p):
    w.go(3); w.shot(p+"-first"); w.fit(p+"-first")
    for i,x in enumerate(["Lift out “I”","Lift out “It”","Lift out “The lightning”","Lift out “I”"]): w.click(x,wait=1.2); w.shot(p+f"-w{i+1}")
    w.fit(p+"-all"); w.click("What does this mean?"); w.shot(p+"-end"); w.fit(p+"-end")
def movie(w,p):
    w.go(4); w.shot(p+"-first"); w.fit(p+"-first"); w.click("Start",wait=2.2)
    for i,k in enumerate(("eggs","word","door")):
        w.shot(p+"-"+k); w.fit(p+"-"+k)
        say("  picture",w.js("var i=document.getElementById('imA'),r=i.getBoundingClientRect();return [i.currentSrc.split('/').pop(),i.naturalWidth,Math.round(r.width),devicePixelRatio]"))
        q=w.js("var s=document.querySelector('#ring').getAttribute('viewBox').split(' ').map(Number),r=document.getElementById('pic').getBoundingClientRect(),c={eggs:[891,587],word:[619,860],door:[1018,585]}[arguments[0]];return [r.left+(c[0]-s[0])/s[2]*r.width,r.top+(c[1]-s[1])/s[3]*r.height]",k)
        if i==1: w.click("Give me a hint",wait=1.4); w.shot(p+"-hint")
        w.mouse([{"type":"pointerMove","duration":50,"x":round(q[0]),"y":round(q[1])},{"type":"pointerDown","button":0},{"type":"pointerUp","button":0}]); time.sleep(1.2); w.shot(p+"-found-"+k)
        w.click("Next picture" if i<2 else "Next: Close the gaps",wait=2.0 if i<2 else 1)
    w.shot(p+"-strips"); w.fit(p+"-strips"); w.click("Close all the gaps",wait=2); w.shot(p+"-shut"); w.click("What does this mean?"); w.shot(p+"-end"); w.fit(p+"-end")
def line(w,which,to,ms=350,dx=0,dy=0):
    q=w.js("var s=document.getElementById('stage'),l=document.getElementById(arguments[0]),k=l.querySelector('.knob').getBoundingClientRect(),t=s.getBoundingClientRect(),p=parseFloat(getComputedStyle(s).paddingTop),b=parseFloat(getComputedStyle(s).paddingBottom);return [k.left+k.width/2,k.top+k.height/2,t.top+p+(t.height-p-b)*arguments[1]/10]",which,to)
    w.drag(q[0],q[1],q[0]+dx,q[2]+dy,ms); return w.js("var l=document.getElementById(arguments[0]);return l.getAttribute('aria-valuenow')+' '+l.getAttribute('aria-valuetext')+' y '+l.getBoundingClientRect().top.toFixed(1)",which)
def light(w,p):
    w.go(5); w.shot(p+"-first"); w.fit(p+"-first")
    for i in range(11): say("  black to",i,":",line(w,"black",i))
    for i in range(9,-1,-1): say("  red to",i,":",line(w,"red",i))
    w.shot(p+"-top"); say("  same place",line(w,"black",0)); w.shot(p+"-same"); say("  fast",line(w,"black",9,40,0,600),line(w,"red",5,40,300,-900),line(w,"black",5,30)); w.shot(p+"-fast")
    w.click("What does this mean?"); w.shot(p+"-end"); w.fit(p+"-end")
def walk(w):
    for size in (((1280,720),(1024,560)) if isinstance(w,E) else ((1280,800),(1024,640))):
        w.do("POST","/window/rect",{"x":0,"y":0,"width":size[0],"height":size[1]}); time.sleep(.5); p=f"{size[0]}"; say("WINDOW",size,w.do("GET","/window/rect"))
        for f,i in ((mirror,1),(cards,2),(grammar,3),(movie,4),(light,5)):
            say("EXPERIMENT",i)
            try: f(w,p+f"-x{i}")
            except Exception as e: say("  STOPPED",type(e).__name__,e)
def print_(w):
    for i in (1,2,3,4,5):
        for st in ("first","end"):
            w.go(i)
            if st=="end": FIN[i](w)
            r=w.do("POST","/print",{"background":True})
            if r:
                f=f".duet/{i}{st}.pdf"; open(f,"wb").write(base64.b64decode(r)); say(f"PRINT {i} {st}",subprocess.run([".duet/pdf",f,OUT+f"9{i}0-print-{i}-{st}"],capture_output=True,text=True).stdout.strip())
def pr(w,name):
    r=w.do("POST","/print",{"background":True})
    if r:
        f=f".duet/{name}.pdf"; open(f,"wb").write(base64.b64decode(r)); say("PRINT",name,len(r),subprocess.run([".duet/pdf",f,OUT+f"print2-{name}"],capture_output=True,text=True).stdout.strip())
def print2(w):   # the first screens again, with time to settle, and a screen in the middle
    for i,go in ((1,lambda:w.click("Start",wait=1)),(3,None),(5,lambda:line(w,"black",4))):
        w.go(i); time.sleep(4); w.shot(f"p{i}-first"); pr(w,f"{i}-a-first"); time.sleep(2); pr(w,f"{i}-b-again")
        if go: go(); time.sleep(1); w.shot(f"p{i}-mid"); pr(w,f"{i}-c-mid")
def print3(w):   # is the empty first print the tool's? a page with nothing but a line, the essay, and page 1 after a press
    open(".duet/site/plain.html","w").write("<!doctype html><title>x</title><h1>A plain page</h1>")
    w.do("POST","/url",{"url":"http://127.0.0.1:49272/plain.html"}); time.sleep(3); pr(w,"plain-a"); time.sleep(2); pr(w,"plain-b")
    w.go(0); time.sleep(4); pr(w,"essay-a")
    w.go(1); time.sleep(3); w.mouse([{"type":"pointerMove","duration":50,"x":900,"y":500},{"type":"pointerDown","button":0},{"type":"pointerUp","button":0}]); time.sleep(1); pr(w,"1-after-press")
def print4(w):   # what makes the first print of a first screen empty
    w.go(1); time.sleep(2); w.click("Start",wait=1); pr(w,"q1-mid-as-first")
    w.go(3); time.sleep(2); w.click("Lift out “I”",wait=1); pr(w,"q3-word-as-first")
    w.go(1); time.sleep(2); w.js("dispatchEvent(new Event('beforeprint'));dispatchEvent(new Event('afterprint'));return 1"); time.sleep(1); pr(w,"q1-events-before")
    w.go(1); time.sleep(2); w.do("POST","/window/rect",{"width":1280,"height":420}); time.sleep(1); pr(w,"q1-low-window"); w.do("POST","/window/rect",{"width":1280,"height":720})
    w.go(1); time.sleep(2); w.js("addEventListener('beforeprint',function(e){e.stopImmediatePropagation()},true);return 1"); pr(w,"q1-no-page-work")
    w.go(1); time.sleep(12); pr(w,"q1-late")
def f1(w):
    w.click("Start",wait=.5)
    for a in ["Found it","Can’t find it","I’m not sure","Behind my eyes","Can’t find it","A thought"]: w.click(a,wait=.8)
    w.keys("I found only words"); w.click("See both lines")
def f2(w):
    w.click("Start",wait=1.1)
    for i in range(8): w.click("Human",wait=1.3); w.click("Next" if i<7 else "See results",wait=1)
def f3(w):
    for x in ["Lift out “I”","Lift out “It”","Lift out “The lightning”","Lift out “I”"]: w.click(x,wait=.8)
    w.click("What does this mean?")
def f4(w):
    w.click("Start",wait=1.2)
    for i in range(3): w.click("Show me",wait=.8); w.click("Next picture" if i<2 else "Next: Close the gaps",wait=.8)
    w.click("Close all the gaps"); w.click("What does this mean?")
def f5(w): line(w,"black",5); line(w,"red",3); w.click("What does this mean?")
FIN={1:f1,2:f2,3:f3,4:f4,5:f5}
def osa(t): r=subprocess.run(["osascript","-e",t],capture_output=True,text=True,timeout=40); return (r.stdout+r.stderr).strip()[:300]
def ax(*a): r=subprocess.run([".duet/ax",*a],capture_output=True,text=True,timeout=60); return (r.stdout+r.stderr).strip()
def snap(name):
    global n; n+=1; f=OUT+f"{n:03d}-{name}.jpg"; subprocess.run(["screencapture","-x","-t","jpg",f])
def hand():   # Safari as a person uses it: no driver
    subprocess.run(["open","-a","Safari",SITE+PG[1]]); time.sleep(6); snap("hand-open")
    say(osa('tell application "System Events" to tell process "Safari" to get {position, size} of window 1')); say(osa('tell application "System Events" to tell process "Safari" to set size of window 1 to {1280, 900}'))
    say(ax("list")[:3000])
    say(osa('tell application "System Events" to keystroke "p" using command down')); time.sleep(7); snap("hand-print"); osa('tell application "System Events" to key code 53'); time.sleep(1)
def sheets(w):   # real Safari on GitHub's Mac: pictures of the screen itself, and the print sheet with its preview
    w.do("POST","/window/rect",{"x":0,"y":31,"width":1024,"height":700}); time.sleep(1)
    def sheet(name):
        w.js("setTimeout(function(){print()},50);return 1"); time.sleep(6); snap(name); osa('tell application "System Events" to key code 53'); time.sleep(1.5)
    for i in (1,2,3,4,5):
        w.go(i); sheet(f"s{i}-print-at-once"); snap(f"s{i}-first"); time.sleep(6); sheet(f"s{i}-print-later")
        w.go(i); FIN[i](w); time.sleep(5); snap(f"s{i}-end"); sheet(f"s{i}-print-end")
def paper():   # real Safari by hand on GitHub's Mac, no driver: Command+P soon after a page opens, and again later
    key=lambda k: osa('tell application "System Events" to '+k)
    for i in (1,2,3,4,5):
        subprocess.run(["open","-a","Safari",SITE+PG[i]+f"?n={time.time():.0f}"]); time.sleep(1.5 if i>1 else 5)
        say(i,"soon",key('keystroke "p" using command down')); time.sleep(5); snap(f"paper{i}-soon"); key("key code 53"); time.sleep(6)
        say(i,"later",key('keystroke "p" using command down')); time.sleep(5); snap(f"paper{i}-later"); key("key code 53"); time.sleep(1.5)
if __name__=="__main__":
    plan=sys.argv[1:]
    if "probe" in plan: w=W(4445); w.go(1); w.shot("probe"); w.do("DELETE",""); w.p.kill(); sys.exit(0)
    if os.path.exists(".duet/may.txt"): say(open(".duet/may.txt").read())
    if "hand" in plan: hand(); subprocess.run(["osascript","-e",'tell application "Safari" to quit']); time.sleep(2)
    if {"walk","print","print2","print3","print4"}&set(plan):
        w=E() if "engine" in plan else W()
        if "engine" in plan: say("The engine", w.js("return navigator.userAgent")); w.do("POST","/window/rect",{"width":1280,"height":720})
        if "walk" in plan: walk(w)
        if "print" in plan: print_(w)
        if "print2" in plan: print2(w)
        if "print3" in plan: print3(w)
        if "print4" in plan: print4(w)
        w.do("DELETE",""); w.p.kill()
    if "paper" in plan: paper()
    if "sheets" in plan: w=W(4446); sheets(w); w.do("DELETE",""); w.p.kill()
    say("END")
