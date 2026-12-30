"""paper15.py: Safari's own Print command on GitHub's Mac, by keys and by the File menu, a set time after a page was asked for. No driver.
Pages: the public site's copy on 127.0.0.1:49272. Pictures of the rented Mac's screen in duet-out/round-1/mac."""
import base64,os,subprocess,sys,time
sys.argv=["x"]; sys.path.insert(0,".github/duet")
from mac14 import E,PG,OUT,SITE,say,osa,pr
LOG=".duet/w/log"; key=lambda k: osa('tell application "System Events" to '+k)
def asked(q):   # the second at which Safari asked the copy for this page
    t=time.time()
    while time.time()-t<20:
        if q in open(LOG,errors="replace").read(): return time.time()
        time.sleep(.03)
    return None
k=0
def trial(name,url,wait,how="keys",again=False):
    global k; k+=1; q=f"n={k}x"
    subprocess.run(["open","-a","Safari",url+"?"+q]); t=asked(q)
    if not t: say(name,"NEVER ASKED FOR"); return
    time.sleep(max(0,t+wait-time.time()))
    def ask(tag):
        a=time.time(); r=key('keystroke "p" using command down') if how=="keys" else osa('tell application "System Events" to tell process "Safari" to click (first menu item of menu 1 of menu bar item "File" of menu bar 1 whose name starts with "Print")')
        time.sleep(4.5); f=f"{OUT}{k:03d}-{name}-{how}-{wait}s{tag}.jpg"; subprocess.run(["screencapture","-x","-t","jpg",f]); say(f"{name} {how}{tag}: asked to print {a-t:.2f} s after the page was asked for ({r[:60]})"); key("key code 53"); time.sleep(1.2)
    ask("")
    if again: time.sleep(1.5); ask("-again")
    key('keystroke "w" using command down'); time.sleep(.8)
open(".duet/site/plain.html","w").write("<!doctype html><title>x</title><h1>A plain page</h1>")
subprocess.run(["open","-a","Safari","http://127.0.0.1:49272/plain.html"]); time.sleep(8); key("key code 53")
osa('tell application "System Events" to tell process "Safari" to set size of window 1 to {1024, 700}')
subprocess.run(["screencapture","-x","-t","jpg",OUT+"000-start.jpg"])
N={1:"mirror",2:"human",3:"grammar",4:"movie",5:"light"}
def go(i,*a,**o): trial(N[i],SITE+PG[i],*a,**o)
trial("plain","http://127.0.0.1:49272/plain.html",1)
for i in N: go(i,1.5); go(i,3,again=True)
for i in N: go(i,2,"menu"); go(i,.6)
for i in N: go(i,8); 
for i in N: go(i,4)
# the same Mac's engine without Safari's window, as in the last walk
try:
    w=E(); w.do("POST","/window/rect",{"width":1280,"height":720})
    for i in N: w.go(i); time.sleep(1); pr(w,f"engine-{N[i]}-a"); pr(w,f"engine-{N[i]}-b")
    w.p.kill()
except Exception as e: say("engine stopped",type(e).__name__)
say("END")
