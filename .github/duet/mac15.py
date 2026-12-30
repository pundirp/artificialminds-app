"""mac15.py: the new pages in this Mac's own web engine (the one Safari uses), in a window that nobody sees. No Safari, no setting, no picture of the screen."""
import sys,time
sys.path.insert(0,".github/duet")
from mac14 import E,PG,OUT,say,line
PEOPLE=("I know there must be something","When I stop describing","When I go in most closely","For once, words really failed")
def words(w): return w.js("var t='';document.querySelectorAll('#stage .card').forEach(function(c){var r=c.getBoundingClientRect();if(!c.hidden&&getComputedStyle(c).visibility!='hidden'&&r.width>9&&!c.classList.contains('unseen'))t=t||c.innerText.replace(/\\s+/g,' ')});return t") or ""
def human(w): return any(p in words(w) for p in PEOPLE)
def state(w): return w.js("var n=document.querySelector('#next'),r=n.getBoundingClientRect(),d=getComputedStyle(n);return [document.querySelector('#where').textContent,n.textContent.trim(),n.getAttribute('aria-disabled'),r.bottom<=innerHeight,innerHeight,document.documentElement.scrollHeight]")
def cards(w,p,again=True):
    w.go(2); w.shot(p+"-first"); w.click("Start",wait=1.1); w.shot(p+"-c1")
    for i in range(1,9):
        h=human(w); w.click("Machine" if h else "Human",wait=1.1); say("  card",i,"human" if h else "machine","guessed wrong; Next in view:",state(w)); w.fit(f"{p}-g{i}")
        (i<4) and w.shot(f"{p}-g{i}")
        if again and i<5:
            q=w.where("#stage") or w.js("var r=document.querySelector('#stage').getBoundingClientRect();return {x:r.left+r.width/2,y:r.top+r.height*.3}"); w.mouse([{"type":"pointerMove","duration":60,"x":round(q["x"]),"y":round(q["y"])},{"type":"pointerDown","button":0},{"type":"pause","duration":40},{"type":"pointerUp","button":0}]); time.sleep(.9); (i<3) and w.shot(f"{p}-again{i}"); say("    after a press on the card:",state(w))
            w.click("Human" if h else "Machine",wait=1); (i<3) and w.shot(f"{p}-new{i}")
        w.click("Next" if i<8 else "See results",wait=1)
    w.shot(p+"-end"); w.fit(p+"-end"); say("  the score, all first guesses wrong:",w.text("#line"))
def at(w,x,y): return [{"type":"pointerMove","duration":0,"x":round(x),"y":round(y)},{"type":"pointerDown","button":0},{"type":"pause","duration":25},{"type":"pointerUp","button":0}]
def fast(w,p):
    w.go(2); w.click("Start",wait=1.1); H=w.where("Human"); N=w.where("Next"); C=w.js("var r=document.querySelector('#stage').getBoundingClientRect();return {x:r.left+r.width/2,y:r.top+r.height*.3}")
    P=lambda ms:[{"type":"pause","duration":ms}]
    w.mouse(at(w,H["x"],H["y"])+P(90)+at(w,N["x"],N["y"])); time.sleep(1.3); w.shot(p+"-next-at-once"); say("  Human, Next 0.1 s later:",state(w))
    w.mouse(at(w,H["x"],H["y"])+P(100)+at(w,C["x"],C["y"])); time.sleep(1.3); w.shot(p+"-card-mid"); say("  Human, the card 0.1 s later:",state(w))
    w.mouse(at(w,C["x"],C["y"])+P(80)+at(w,C["x"],C["y"])+P(80)+at(w,C["x"],C["y"])); time.sleep(1.3); w.shot(p+"-card-three"); say("  the card three times:",state(w))
    a=[]
    for i in range(9): a+=at(w,H["x"],H["y"])+P(230)+at(w,N["x"],N["y"])+P(260)
    w.mouse(a); time.sleep(1.5); w.shot(p+"-rush"); say("  nine quick rounds of Human and Next:",state(w),w.text("#line"))
def others(w,p):
    w.go(3); [w.click(x,wait=.7) for x in ("Lift out “It”","Lift out “The lightning”")]; w.shot(p+"-g2"); w.click("Put them back",wait=1.1); w.shot(p+"-gback"); w.fit(p+"-gback")
    for x in ("Lift out “It”","Lift out “The lightning”","Lift out “I” from “I am","Lift out “I” from “I feel"): w.click(x,wait=.8)
    w.shot(p+"-g4"); w.fit(p+"-g4"); w.click("What does this mean?"); w.shot(p+"-gend")
    w.go(4); w.shot(p+"-m0"); w.fit(p+"-m0"); w.click("Start",wait=1.5); w.click("Show me",wait=1); w.click("Pause the blinking",wait=.5); w.shot(p+"-mpaused")
    v=[w.js("var i=document.querySelectorAll('#pic *');return [].map.call(i,function(e){var c=getComputedStyle(e);return e.id+':'+c.visibility+c.opacity}).join(' ')") or "" for _ in range(8) if not time.sleep(.21)]; say("  paused on the answer screen, eight looks 0.2 s apart, different:",len(set(v)))
    w.click("Next picture",wait=1.4); w.shot(p+"-m2"); w.click("Show me",wait=1); w.click("Next picture",wait=1.4); w.click("Show me",wait=1); w.shot(p+"-m3"); w.click("Go to part 2",wait=1); w.shot(p+"-mp2"); w.click("Close all the gaps",wait=1.6); w.click("What does this mean?"); w.shot(p+"-mend"); w.fit(p+"-mend")
    say("  links that open a new tab:",w.js("return [].map.call(document.querySelectorAll('main a[target=_blank]'),function(a){return a.textContent.trim()+' | rel '+a.rel+' | '+(a.getAttribute('aria-label')||'')})"))
    w.go(5); say("  ",line(w,"black",4)); w.shot(p+"-l1"); w.fit(p+"-l1"); say("  ",line(w,"red",7)); w.click("What does this mean?"); w.shot(p+"-lend")
    w.go(1); w.shot(p+"-s0"); w.click("Start")
    for a in ["Found it","Can’t find it","I’m not sure","Behind my eyes","Can’t find it","A thought"]: w.click(a,wait=.8)
    w.keys("I found only words"); w.shot(p+"-s7"); w.click("See both lines"); w.shot(p+"-send"); w.fit(p+"-send")
w=E(); say("The engine",w.js("return navigator.userAgent"))
for size in ((1280,720),(1024,560),(1600,980)):
    w.do("POST","/window/rect",{"x":0,"y":0,"width":size[0],"height":size[1]}); time.sleep(.5); p=str(size[0]); say("WINDOW",size)
    for f in (cards,fast,others):
        try: f(w,p)
        except Exception as e: say("  STOPPED",f.__name__,type(e).__name__,str(e)[:200])
w.p.kill(); say("END")
