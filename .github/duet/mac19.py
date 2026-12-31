"""mac19.py JOB...: brief 19 in real Safari on GitHub's own Mac, on the live site. No driver: a real pointer and real keys from the system (hand19.swift).
What the page holds is read with Safari's own "do JavaScript". The switches set here belong to a machine that is thrown away afterwards."""
import sys,time,json,subprocess,os,random,re
OUT="duet-out/round-1/mac/"; LIVE="https://artificial-minds.org/"; n=0
def say(*a): print(*a,flush=True)
def sh(*a,t=60):
    try: r=subprocess.run(a,capture_output=True,text=True,timeout=t); return (r.stdout+r.stderr).strip()
    except subprocess.TimeoutExpired: return "TIMEOUT"
def osa(t,s=30): return sh("osascript","-e",t,t=s)
class Hand:
    def __init__(s): s.p=subprocess.Popen([".duet/hand19"],stdin=subprocess.PIPE,stdout=subprocess.PIPE,text=True,bufsize=1)
    def __call__(s,*l):
        r=""
        for x in l: s.p.stdin.write(x+"\n"); s.p.stdin.flush(); r=s.p.stdout.readline().strip()
        return r
H=None
class JSError(Exception): pass
def js(body,*args):   # body uses "return"; the answer comes back as JSON
    code="(function(){try{return JSON.stringify({v:(function(){"+body+"}).apply(null,"+json.dumps(list(args))+")})}catch(e){return JSON.stringify({e:String(e)})}})()"
    open(".duet/q.js","w").write(code)
    r=osa('tell application "Safari" to do JavaScript (read POSIX file "%s" as «class utf8») in document 1'%os.path.abspath(".duet/q.js"))
    try: d=json.loads(r)
    except Exception: raise JSError(r[:200])
    if "e" in d: raise JSError(d["e"][:200])
    return d.get("v")
def snap(name,rect=None):
    global n; n+=1; f=OUT+f"{n:03d}-{name}.jpg"; sh("screencapture","-x",*(["-R","%d,%d,%d,%d"%tuple(rect)] if rect else []),"-t","jpg",f); return f
def start():
    global H
    say(sh("swiftc","-swift-version","5","-O",".github/duet/hand19.swift","-o",".duet/hand19",t=200)); H=Hand()
    for k in ("AllowJavaScriptFromAppleEvents","IncludeDevelopMenu","IncludeInternalDebugMenu","WebKitDeveloperExtrasEnabledPreferenceKey"): sh("defaults","write","com.apple.Safari",k,"-bool","true")
    sh("defaults","write","com.apple.Safari.SandboxBroker","ShowDevelopMenu","-bool","true")
def visit(path,wait=3.5):
    osa('tell application "Safari" to set URL of document 1 to "%s"'%(LIVE+path)); time.sleep(wait)
def first():
    sh("open","-a","Safari",LIVE+"robots.txt"); time.sleep(7)
    say("windows",osa('tell application "Safari" to count windows'),osa('tell application "Safari" to get URL of document 1'))
    try: say("counter off:",js("localStorage.setItem('skipgc','t');return localStorage.getItem('skipgc')"))
    except JSError as e: say("  no script:",e); return False
    say("Browser",js("return navigator.userAgent"),sh("sw_vers","-productVersion"),"screen",js("return [screen.width,screen.height,devicePixelRatio]")); return True
def window(x,y,w,h): osa('tell application "Safari" to set bounds of window 1 to {%d,%d,%d,%d}'%(x,y,x+w,y+h)); time.sleep(.8)
def probe():
    ok=first(); snap("first"); say("at",H("at")); H("m 300 300"); say("at",H("at"))
    if not ok:
        say(osa('tell application "System Events" to tell process "Safari" to get name of every menu bar item of menu bar 1')); say(sh("defaults","read","com.apple.Safari")[:1500])
        say(osa('tell application "Safari" to activate')); H("key 43 cmd"); time.sleep(3); snap("settings"); say(osa('tell application "System Events" to tell process "Safari" to get name of every button of toolbar 1 of window 1')); return
    window(40,60,900,640); visit("stillpoint/collection.html",6); snap("collection")
    say(js("return [innerWidth,innerHeight,outerWidth,outerHeight,screenX,screenY,(window.GALLERY||[]).length,location.href]"))
    say(sh("screencapture","-v","-V","3","-x",os.path.abspath(".duet/t.mov"),t=20),sh("ls","-la",".duet/t.mov"))
JOBS=dict(probe=probe)
if __name__=="__main__":
    start()
    for j in sys.argv[1:]:
        say("JOB",j); t=time.time()
        try: JOBS[j]()
        except Exception as e:
            import traceback; say("  STOPPED",j,type(e).__name__,str(e)[:300]); say(traceback.format_exc()[-600:])
        say("  took",round(time.time()-t),"s")
    say("END")
