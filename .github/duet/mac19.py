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
# The pages come from the site's public copy at the commit that is live, served by this job on this machine, with one small script in front that
# answers questions about the page. So Safari needs no permission of any kind, and no page has to be asked through the system.
import threading,http.server,queue,itertools
SITE=os.path.abspath(".duet/site"); PORT=49300; ASK=None; LOCK=threading.Condition(); PAGE={"id":None,"seen":0}; ANS={}; NUM=itertools.count(1)
AGENT=r"""(function(){try{localStorage.setItem('skipgc','t')}catch(e){}
var id=String(Math.random()).slice(2),on=false,c;function loop(){if(on)return;on=true;(async function(){while(on){try{c=new AbortController();var r=await fetch('/__poll?p='+id+'&v='+document.visibilityState,{signal:c.signal,cache:'no-store'});if(r.status!=200)continue;var q=await r.json(),a;
try{a={v:new Function(q.c).apply(null,q.a)}}catch(e){a={e:String(e)}}if(a.v===undefined&&!a.e)a.v=null;await fetch('/__ans?n='+q.n,{method:'POST',body:JSON.stringify(a),keepalive:true})}catch(e){if(on)await new Promise(function(d){setTimeout(d,120)})}}})()}
addEventListener('pageshow',loop);document.addEventListener('visibilitychange',function(){c&&c.abort()});addEventListener('pagehide',function(){on=false;c&&c.abort()});loop()})();"""
class Srv(http.server.SimpleHTTPRequestHandler):
    protocol_version="HTTP/1.1"
    def __init__(s,*a,**k): super().__init__(*a,directory=SITE,**k)
    def log_message(s,*a): pass
    def out(s,code,body=b"",kind="application/json"):
        s.send_response(code); s.send_header("Content-Type",kind); s.send_header("Content-Length",str(len(body))); s.send_header("Cache-Control","no-store"); s.end_headers(); s.wfile.write(body)
    def end_headers(s):
        s.send_header("Content-Security-Policy","default-src 'self' 'unsafe-inline' 'unsafe-eval' data: blob:; form-action 'none'"); super().end_headers()
    def do_GET(s):
        global ASK
        if s.path.startswith("/__poll"):
            p=re.search(r"p=(\d+)",s.path)[1]
            with LOCK:
                old=PAGE.setdefault("old",set())
                if p not in old or "v=visible" in s.path: PAGE["id"]=p; old.add(p)
                LOCK.notify_all(); end=time.time()+20
                while time.time()<end:
                    if ASK and PAGE["id"]==p: q=ASK; ASK=None; return s.out(200,json.dumps(q).encode())
                    LOCK.wait(1)
            return s.out(204)
        f=s.path.split("?")[0].split("#")[0]
        if f.endswith(".html"):
            try: b=open(SITE+"/"+f.lstrip("/"),"rb").read()
            except OSError: return s.out(404)
            i=b.lower().index(b"<head"); i=b.index(b">",i)+1; return s.out(200,b[:i]+b"<script>"+AGENT.encode()+b"</script>"+b[i:],"text/html; charset=utf-8")
        return super().do_GET()
    def do_POST(s):
        n=int(re.search(r"n=(\d+)",s.path)[1]); b=s.rfile.read(int(s.headers["Content-Length"]))
        with LOCK: ANS[n]=json.loads(b); LOCK.notify_all()
        s.out(200,b"{}")
class Many(http.server.ThreadingHTTPServer):
    daemon_threads=True
    def handle_error(s,*a): pass
def serve(): threading.Thread(target=Many(("127.0.0.1",PORT),Srv).serve_forever,daemon=True).start()
def js(body,*args,t=20):   # body uses "return"; asked of the page that spoke last
    global ASK
    n=next(NUM); end=time.time()+t
    with LOCK:
        ASK={"n":n,"c":body,"a":list(args)}; LOCK.notify_all()
        while n not in ANS:
            if time.time()>end: ASK=None; raise JSError("no page answers")
            LOCK.wait(.5)
        d=ANS.pop(n)
    if "e" in d: raise JSError(d["e"][:200])
    return d.get("v")
def snap(name,rect=None):
    global n; n+=1; f=OUT+f"{n:03d}-{name}.jpg"; sh("screencapture","-x",*(["-R","%d,%d,%d,%d"%tuple(rect)] if rect else []),"-t","jpg",f); return f
def start():
    global H
    say(sh("swiftc","-swift-version","5","-O",".github/duet/hand19.swift","-o",".duet/hand19",t=200)); H=Hand(); serve()
    calm="calm" in sys.argv[1:]   # GitHub's Macs come with Reduce Motion on: off, but for the job that wants it
    for d,k in(("com.apple.universalaccess","reduceMotion"),("com.apple.Accessibility","ReduceMotionEnabled")): r=sh("defaults","write",d,k,"-bool","true" if calm else "false"); r and say("  ",d,r)
    sh("killall","cfprefsd"); sh("notifyutil","-p","com.apple.accessibility.cache.reduce.motion"); time.sleep(1)
LOCAL=f"http://127.0.0.1:{PORT}/"
def front(): osa('tell application "System Events" to set frontmost of process "Safari" to true')
def visit(path,wait=1.6,has=None):   # a page in the window that is there: its address is typed, as a person does
    old=PAGE.get("id")
    if old: js("var u=arguments[0];setTimeout(function(){location.assign(u)},30);return 1","/"+path)
    else: sh("open","-a","Safari",LOCAL+path)
    end=time.time()+25
    while PAGE.get("id")==old and time.time()<end: time.sleep(.1)
    if PAGE.get("id")==old: say("  NO PAGE",path)
    time.sleep(wait)
def first():
    visit("index.html",4); say("windows",osa('tell application "System Events" to tell process "Safari" to get {position, size} of window 1'))
    say("Browser",js("return navigator.userAgent"),sh("sw_vers","-productVersion"),"screen",js("return [screen.width,screen.height,devicePixelRatio,matchMedia('(prefers-reduced-motion:reduce)').matches]")); return True
def window(x,y,w,h):
    osa('tell application "System Events" to tell process "Safari" to set position of window 1 to {%d, %d}'%(x,y)); osa('tell application "System Events" to tell process "Safari" to set size of window 1 to {%d, %d}'%(w,h)); time.sleep(.8)
def probe():
    first(); snap("first"); window(180,110,760,560); visit("stillpoint/collection.html",3); snap("collection")
    say(js("return [innerWidth,innerHeight,outerWidth,outerHeight,screenX,screenY,(window.GALLERY||[]).length,location.href]")); t=time.time(); [js("return 1") for _ in range(10)]; say("ten questions",round(time.time()-t,2),"s")
    say(sh("screencapture","-v","-V","3","-x",os.path.abspath(".duet/t.mov"),t=20),sh("ls","-la",".duet/t.mov"))

# ---------------------------------------------------------------- job 1, the marker of Still Point
REC=r"""
if(window.__d)return 'there';
var m=document.getElementById('measure'),g=document.getElementById('tick'),box=document.getElementById('box'),d=window.__d={f:[],e:[],x:null,off:0,last:0};
function gx(){var r=g.getBoundingClientRect();return r.left+r.width/2}
function id(t){return t&&t.closest?(t.closest('#measure')?'measure':t.closest('#bclip')?'picture':t.closest('#app')?'app':t.closest('button')?(t.closest('button').id||'button'):t.closest('#box')?'ground':t.tagName):String(t&&t.nodeName||'window')}
['pointerdown','pointerup','pointercancel','lostpointercapture','gotpointercapture','click','contextmenu','blur','focus','keydown','wheel','webkitmouseforcedown','visibilitychange','popstate'].forEach(function(n){window.addEventListener(n,function(e){if(d.e.length>400)return;
 if(n=='wheel'){d.w=(d.w||0)+1;return}
 d.e.push([Math.round(performance.now()),n,Math.round(e.clientX||0),Math.round(e.clientY||0),e.buttons===undefined?'':e.buttons,e.key||id(e.target)]);
 if(n=='pointerdown'&&e.button===0){var c=gx();d.gd=c;d.x=e.clientX;}
},true)});
window.addEventListener('pointermove',function(e){d.x=e.clientX;d.y=e.clientY;d.n=(d.n||0)+1},true);
(function look(t){requestAnimationFrame(look);if(m.classList.contains('held')){var r=m.getBoundingClientRect(),b=document.getElementById('gnum');d.f.push([Math.round(t),d.x,Math.round(gx()*10)/10,parseInt(b.textContent),Math.round(r.left*10)/10,Math.round(r.right*10)/10,document.getElementById('peek').hidden?0:1])}})(performance.now());
return 'laid'"""
ST=r"""
var G=window.GALLERY,m=document.getElementById('measure'),g=document.getElementById('tick').getBoundingClientRect(),r=m.getBoundingClientRect(),q=function(i){return document.getElementById(i).textContent.trim()},now=+m.getAttribute('aria-valuenow'),w=G[now-1]||{},want=r.left+17+(r.width-34)*(now-1)/(G.length-1);
var im=document.getElementById('bimg'),src=decodeURI(im.currentSrc||im.src),stem=w.src?w.src.split('/').pop().replace(/\.[a-z]+$/,''):'?',bad=[];
var name=(q('bttl')+' '+q('blast')).replace(/\s+/g,' ');
if(name.replace(/ /g,'').indexOf((w.title||'?').replace(/\s/g,''))<0)bad.push('name '+name+' is not '+w.title);
if(+q('num')!=now)bad.push('number '+q('num')+' is not '+now);
if(src.indexOf(stem)<0)bad.push('picture '+src.split('/').pop()+' is not '+stem);
if(Math.abs(g.left+g.width/2-want)>1.5)bad.push('marker '+Math.round(g.left+g.width/2)+' should be at '+Math.round(want));
if(!im.complete||!im.naturalWidth)bad.push('picture not loaded');
if(m.getAttribute('aria-valuetext').indexOf('Picture '+now+' ')!=0)bad.push('spoken '+m.getAttribute('aria-valuetext'));
return {open:document.getElementById('box').classList.contains('open'),n:now,held:m.classList.contains('held'),scrub:m.classList.contains('scrub'),peek:!document.getElementById('peek').hidden,gx:g.left+g.width/2,gy:g.top+g.height/2,l:r.left,r:r.right,t:r.top,b:r.bottom,w:innerWidth,h:innerHeight,ox:screenX,oy:screenY,oh:outerHeight,hash:location.hash,bad:bad,zoom:document.getElementById('bf').getAttribute('aria-pressed'),name:name}"""
TAKE="var d=window.__d,a={f:d.f,e:d.e,n:d.n||0,w:d.w||0};d.f=[];d.e=[];d.n=0;d.w=0;return a"
TOP=None
def top():   # how far the page lies under the top of the window: a real press on the ground is not needed, Safari says both heights
    global TOP
    s=js("return [screenX,screenY,outerHeight,innerHeight]"); TOP=(s[0],s[1]+s[2]-s[3]); return TOP
def scr(x,y): return (x+TOP[0],y+TOP[1])
def P(x,y): a=scr(x,y); return "%d %d"%(round(a[0]),round(a[1]))
def opened(k=50):
    ids=IDS or idl(); visit("stillpoint/collection.html?n=%d#%s"%(random.randrange(10**6),ids[k-1]),2.2); js(REC); top(); s=js(ST)
    if not s["open"]: say("  NOT OPEN",s); raise RuntimeError("the view is shut")
    return s
IDS=None
def idl():
    global IDS; visit("stillpoint/collection.html",2); IDS=js("return window.GALLERY.map(function(w){return w.id})"); say("pictures",len(IDS)); return IDS
def begin(which):
    if which=="same": return js(ST)
    k={"first":1,"middle":50,"last":len(IDS)}[which]; s=js(ST)
    if s["n"]!=k:
        if k in(1,len(IDS)): js("document.getElementById('measure').dispatchEvent(new KeyboardEvent('keydown',{key:arguments[0],bubbles:true}));return 1","Home" if k==1 else "End")
        else: x=s["l"]+17+(s["r"]-s["l"]-34)*(k-1)/(len(IDS)-1); H("m "+P(x-40,s["gy"]-60),"w 60","m "+P(x,s["gy"]),"w 90","d","w 60","u","w 200","m "+P(x,s["gy"]-150))
        time.sleep(.9); s=js(ST)
        if s["n"]!=k: say("    begins at",s["n"],"for",k)
    js(TAKE); return s
def judge(name,s,a,z,off,rel,shut=False):
    """s before, a what was heard, z after, off the distance of the hand from the marker's middle, rel the last x of the hand in the page"""
    N=len(IDS); run=z["r"]-z["l"]-34; place=min(run+17,max(17,rel+off-z["l"])); want=int((place-17)/run*(N-1)+.5)+1; bad=list(z["bad"])
    if z["n"]!=want: bad.append(f"landed on {z['n']}, the hand let go at {want}")
    if z["open"]==shut: bad.append("THE VIEW CLOSED" if not shut else "still open")
    if z["held"]: bad.append("STILL HELD")
    F=a["f"]; lag=0; gap=0; big=0; back=0
    for i,f in enumerate(F):
        e=min(f[5]-17,max(f[4]+17,f[1]+off)); lag=max(lag,abs(f[2]-e))
        if i: g=f[0]-F[i-1][0]; gap=max(gap,g); big+=g>34
    if lag>2: bad.append(f"marker {lag:.0f} px from the hand")
    ev=[e[1]+("@"+str(e[5]) if e[1] in("click","pointerdown","pointerup") else "") for e in a["e"]]
    say(f"  {name}: {s['n']} to {z['n']} (hand {want}), {len(F)} frames, {a['n']} moves, longest frame {gap} ms, over 34 ms: {big}, furthest from the hand {lag:.1f} px, heard {' '.join(ev)[:200]} {'WRONG '+'; '.join(bad) if bad else 'right'}"); return not bad
def drag(name,start,at,path,wait=.9,pic=False,mid=None):
    """at: (dx, dy) from the marker's middle where the hand comes down. path: list of (ms, x, y) in the page, x may be a number of px from the start ('+n') or of the line ('l','r')"""
    s=begin(start); x0,y0=s["gx"]+at[0],s["gy"]+at[1]
    H("m "+P(x0-30,y0-70),"w 40","go 120 "+P(x0,y0),"w 120","d","w 50"); x=x0
    for ms,px,py in path:
        x=s["l"]+px[1] if isinstance(px,tuple) and px[0]=="l" else s["r"]+px[1] if isinstance(px,tuple) else x0+px; H(f"go {ms} "+P(x,y0+py)); y=y0+py
    if mid: mid(s)
    if pic: snap(name+"-held")
    H("w 60","u"); time.sleep(wait); z=js(ST); a=js(TAKE)
    if pic: snap(name+"-after")
    inside=abs(at[0])<=17 or (abs(at[0])<=28 and (s["n"]==1 and at[0]<0 or s["n"]==len(IDS) and at[0]>0))
    ok=judge(name,s,a,z,-at[0] if inside else 0,x,False)
    if not z["open"]: opened(s["n"])
    return ok
def marker(size):
    ok=[]; w,h=size; s=js(ST); W,HH=s["w"],s["h"]
    low=HH-s["gy"]; say("  window",W,"x",HH,"line",round(s["l"]),"to",round(s["r"]),"marker",round(s["gy"]),"under it",round(low),"page at",TOP)
    far=s["r"]-s["l"]
    plans=[ # name, start, where on the marker, path
     ("slow-few","middle",(0,0),[(1800,60,0)]),("slow-few-back","middle",(0,0),[(1500,-80,3)]),("fast-few","middle",(0,0),[(90,70,0)]),
     ("edge-right","middle",(16,0),[(700,120,0)]),("edge-left","middle",(-16,0),[(700,-120,0)]),("edge-top","middle",(0,-9),[(500,90,-10)]),("edge-low","middle",(3,10),[(500,-90,10)]),
     ("beside-right","middle",(24,0),[(700,100,0)]),("beside-left","middle",(-24,0),[(700,-100,0)]),("beside-above","middle",(0,-19),[(500,100,0)]),("beside-below","middle",(0,19),[(500,-100,0)]),
     ("whole-slow","first",(0,0),[(2600,("r",-17),0)]),("whole-back","last",(0,0),[(2600,("l",17),0)]),("whole-fast","first",(0,0),[(160,("r",-17),0)]),("whole-fast-back","last",(0,0),[(160,("l",17),0)]),
     ("past-right","middle",(0,0),[(500,("r",60),0)]),("past-left","middle",(0,0),[(500,("l",-60),0)]),("past-right-out","middle",(0,0),[(350,("r",0),0),(250,("r",W-s["r"]+90),0)]),("past-left-out","middle",(0,0),[(350,("l",0),0),(250,("l",-s["l"]-90),0)]),
     ("last-further","last",(0,0),[(300,80,0)]),("first-further","first",(0,0),[(300,-80,0)]),("first-outer-edge","first",(-24,0),[(600,140,0)]),("last-outer-edge","last",(24,0),[(600,-140,0)]),
     ("over-picture","middle",(0,0),[(400,60,-200),(400,-90,-300)]),("over-picture-fast","middle",(5,2),[(110,150,-260)]),
     ("down-out","middle",(0,0),[(300,40,30),(300,110,low+70)]),("down-out-fast","middle",(-4,0),[(90,-130,low+80)]),("up-out","middle",(0,0),[(600,-70,-s["gy"]-90)]),
     ("zigzag","middle",(0,0),[(250,140,0),(200,-160,-60),(200,130,40),(200,-40,0)]),("out-and-back","middle",(0,0),[(300,("r",W-s["r"]+60),60),(400,-50,0)]),("still","middle",(0,0),[(300,0,0)]),("press-only","middle",(9,3),[])]
    for nme,st,at,pa in plans: ok.append(drag(f"{W}-{nme}",st,at,pa,pic=nme in("over-picture","down-out","past-right-out","edge-right")))
    say(f"  {sum(ok)} of {len(ok)} right at {W} wide"); snap(f"{W}-end")
def small(): window(180,110,760,560); opened(); marker((760,560))
def full():
    s=js("return [screen.availWidth,screen.availHeight,screen.availTop||25]"); window(0,s[2],s[0],s[1]); opened(); marker((s[0],s[1]))
def wide():   # GitHub's own Mac alone: a screen as wide as a real one
    say(sh("clang","-fobjc-arc","-framework","Foundation","-framework","CoreGraphics",".github/duet/wide.m","-o",".duet/wide")); p=subprocess.Popen([".duet/wide","1728","1080"],stdout=subprocess.PIPE,text=True); say(p.stdout.readline().strip()); time.sleep(3); window(0,25,1000,700); snap("wide"); say(js("return [screen.width,screen.height,devicePixelRatio]"))
def ground():   # a plain press on the empty ground closes, a drag there does not; beside the line it does nothing
    window(180,110,760,560); s=opened()
    for nme,x,y,go,shut in (("beside-line",s["l"]-30,s["gy"],0,True),("within-12",s["l"]-9,s["gy"]-20,0,None),("ground-left",40,s["h"]/2,0,True),("ground-low",60,s["h"]-20,0,True),("ground-drag",40,s["h"]/2,60,False),("ground-top",300,12,0,True),("ground-drag-low",60,s["h"]-20,90,False),("drag-to-ground",420,60,120,None)):
        opened(); js(TAKE); H("m "+P(x+5,y+8),"w 80","m "+P(x,y),"w 80","d","w 60"); go and H("go 300 "+P(x+go,y)); H("u"); time.sleep(1); z=js(ST); say(f"  {nme} at {round(x)},{round(y)}: open {z['open']}, picture {z['n']}, heard",[e[1]+'@'+str(e[5]) for e in js(TAKE)["e"]],"" if shut is None or z["open"]!=shut else "NOT AS SAID")
def broken():   # something else happens in the middle of a drag
    window(180,110,760,560); opened(); subprocess.Popen(["open","-a","TextEdit"]); time.sleep(3); front(); time.sleep(1); snap("two-apps")
    def act(kind):
        return {"window":"run open "+os.path.expanduser("~/Documents"),"app":"run open -a TextEdit","notice":"run osascript -e 'display notification \"A test\" with title \"Duet\"'","switch":None}.get(kind)
    for rnd in range(3):
        for kind in ("window","app","notice","switch","second"):
            front(); time.sleep(.7); s=begin("middle"); x0,y0=s["gx"],s["gy"]; nme=f"{kind}-{rnd+1}"
            H("m "+P(x0-30,y0-70),"w 40","go 120 "+P(x0,y0),"w 120","d","w 50","go 350 "+P(x0+80,y0))
            if kind=="second": H("rd","w 60","ru","w 300")
            elif kind=="switch": H("kd 55 cmd","w 40","key 48 cmd","w 250","ku 55","w 1000")
            else: H(act(kind),"w 1300")
            m1=js(ST); fr=osa('tell application "System Events" to get name of first process whose frontmost is true'); rnd==0 and snap(nme+"-in-the-middle")
            H("go 400 "+P(x0-70,y0-10)); m2=js(ST); H("w 60","u"); time.sleep(.9); z=js(ST); a=js(TAKE)
            say(f"    in front: {fr}. After it: held {m1['held']}, marker at {m1['gx']-x0:+.0f} for a hand at +80. After the next move: held {m2['held']}, marker at {m2['gx']-x0:+.0f} for a hand at -70"); judge(nme,s,a,z,0,x0-70)
            rnd==0 and snap(nme+"-after"); H("key 53") if kind=="second" else None; time.sleep(.3)
            if not js(ST)["open"]: opened()
    sh("pkill","TextEdit")
def second():   # the second button in the middle of a drag, step by step; and Control with a press
    window(180,110,760,560); opened(); G="return document.getElementById('measure').classList.contains('held')"
    for rnd in range(5):
        s=begin("middle"); x0,y0=s["gx"],s["gy"]; H("m "+P(x0-30,y0-70),"w 40","go 120 "+P(x0,y0),"w 120","d","w 50","go 350 "+P(x0+80,y0),"w 60"); a=js(ST); H("rd","w 60","ru","w 500"); b=js(ST); rnd==0 and snap("second-menu"); H("go 300 "+P(x0-70,y0-10),"w 60"); c=js(ST); H("u","w 300"); d=js(ST); H("key 53","w 400"); e=js(ST)
        H("go 200 "+P(x0-120,y0-60),"w 600"); f=js(ST); q=lambda z: f"held {z['held']} marker {z['gx']-x0:+.0f} picture {z['n']}"
        say(f"  round {rnd+1}: at +80: {q(a)} | second button: {q(b)} | hand at -70: {q(c)} | let go: {q(d)} | menu shut with Escape: {q(e)} | next move: {q(f)}, open {f['open']} {'; '.join(f['bad'])} heard",[x[1] for x in js(TAKE)["e"]])
        if not f["open"]: opened()
    for rnd in range(3):   # the menu shut by a press beside it
        s=begin("middle"); x0,y0=s["gx"],s["gy"]; H("m "+P(x0,y0),"w 100","d","w 50","go 350 "+P(x0+80,y0),"rd","w 60","ru","w 400","u","w 200","m "+P(120,300),"w 100","d","w 60","u","w 700"); f=js(ST); say(f"  shut by a press on the ground {rnd+1}: {q(f)}, open {f['open']}, {'; '.join(f['bad'])}"); 
        if not f["open"]: opened()
def arrows():   # an arrow key and a drag, one right after the other
    window(180,110,760,560); opened(); R,L=124,123; T=(20,60,120,200,300,450,650,900)
    for rnd in range(3):
        for t in T:      # drag, then the key: one further than where the drag let go
            s=begin("middle"); x0,y0=s["gx"],s["gy"]; H("m "+P(x0-30,y0-70),"w 40","go 120 "+P(x0,y0),"w 100","d","w 40","go 250 "+P(x0+90,y0),"w 50","u",f"w {t}",f"key {R}"); time.sleep(1.2); z=js(ST); js(TAKE); run=z["r"]-z["l"]-34; want=int((x0+90-z["l"]-17)/run*98+.5)+2
            say(f"  drag, {t} ms, arrow: from {s['n']} to {z['n']}, should be {want} {'right' if z['n']==want and not z['bad'] else 'WRONG by '+str(z['n']-want)+' '+'; '.join(z['bad'])}")
        for t in T:      # the key, then a press on the marker where it stood, and a drag by 90
            s=begin("middle"); x0,y0=s["gx"],s["gy"]; st=(s["r"]-s["l"]-34)/98; H("m "+P(x0-30,y0-70),"w 40","go 120 "+P(x0,y0),"w 200",f"key {R}",f"w {t}","d","w 40"); d=js("return [document.getElementById('measure').classList.contains('held'),1]") if t>9999 else None; H("go 250 "+P(x0+90,y0),"w 50","u"); time.sleep(1.2); z=js(ST); a=js(TAKE); by=z["n"]-s["n"]-1
            say(f"  arrow, {t} ms, drag by 90 px ({90/st:.1f} pictures): from {s['n']} to {z['n']}, moved {by} after the arrow {'right' if abs(by-90/st)<=.51 and not z['bad'] else 'OFF by %.1f '%(by-90/st)+'; '.join(z['bad'])}")
        for t in T:      # five keys quickly, then a press on the marker without a move: nothing may change
            s=begin("middle"); y0=s["gy"]; st=(s["r"]-s["l"]-34)/98; x1=s["gx"]+5*st; H("m "+P(x1,y0-70),"go 60 "+P(x1,y0),"w 200"); H(*sum([[f"key {R}","w 70"] for _ in range(5)],[])); H(f"w {t}","d","w 60","u"); time.sleep(1.2); z=js(ST); js(TAKE)
            say(f"  five arrows, {t} ms, a press on the marker: {s['n']} to {z['n']} {'right' if z['n']==s['n']+5 and not z['bad'] else 'OFF by '+str(z['n']-s['n']-5)+' '+'; '.join(z['bad'])}")
def beside():   # the wheel, and two fingers on a trackpad, over and beside the line
    window(180,110,760,560); opened()
    for dx,dy in ((0,-12),(0,12),(-14,0),(14,0),(6,-10)):
        for wh in ("on the line","beside it"):
            s=begin("same"); H("m "+P(s["gx"]+(60 if wh=="beside it" else 0),s["gy"]-(40 if wh=="beside it" else 0)),"w 100",f"wheel {dx} {dy} 30"); time.sleep(1); z=js(ST); a=js(TAKE); say(f"  wheel {dx},{dy} {wh}: {s['n']} to {z['n']}, open {z['open']}, wheel events {a['w']}, page at {js('return scrollY')} {'; '.join(z['bad'])}")
            if not z["open"]: opened()
    for i in range(3):   # a wheel in the middle of a drag
        s=begin("middle"); x0,y0=s["gx"],s["gy"]; H("m "+P(x0,y0),"w 100","d","w 40","go 300 "+P(x0+60,y0),"wheel -8 -8 20","go 300 "+P(x0+110,y0),"w 50","u"); time.sleep(1); z=js(ST); judge(f"wheel-in-a-drag-{i+1}",s,js(TAKE),z,0,x0+110)
def live():   # the same hand on the live site itself: the places come from the copy, in the same window; what came out is read off the pictures
    window(180,110,760,560); s=opened(50); N=len(IDS); run=s["r"]-s["l"]-34; px=lambda k: s["l"]+17+run*(k-1)/(N-1); ids=IDS
    sh("open","-a","Safari",LIVE+"index.html#toggle-goatcounter"); time.sleep(6); H("key 36"); time.sleep(1.5); snap("live-counter")
    sh("open","-a","Safari",LIVE+"stillpoint/collection.html#"+ids[49]); time.sleep(6); snap("live-0"); at=50; top_=TOP
    for k,(a,b,dy,ms) in enumerate(((50,57,0,1200),(57,20,0,150),(20,80,-220,600),(80,120,0,400),(99,-20,0,400),(1,40,40,500),(40,41,0,300),(41,70,300,500))):
        x=px(a); y=s["gy"]; H("m "+P(x-30,y-60),"go 120 "+P(x,y),"w 150","d","w 60",f"go {ms} "+P(px(b),y+dy),"w 250"); snap(f"live-{k+1}-held-{min(99,max(1,b))}"); H("u"); time.sleep(1.1); H("m "+P(s["w"]/2,12)); time.sleep(.5); snap(f"live-{k+1}-after-{min(99,max(1,b))}")
    say("  the names by number:",{k:js("return GALLERY[arguments[0]-1].title",k) for k in(57,20,80,99,1,40,41,70)})
def heldpic():   # pictures from the Mac's bare engine, where a picture of a page is not white: the marker before, held, and as it stays
    sh("swiftc","-swift-version","5","-O",".github/duet/web.swift","-o",".duet/web",t=240); import mac14; w=mac14.E(); base=LOCAL+"stillpoint/collection.html"
    w.do("POST","/window/rect",{"width":760,"height":508}); ids=IDS or idl(); w.do("POST","/url",{"url":base+"#"+ids[49]}); time.sleep(3)
    g=w.js("var r=document.getElementById('tick').getBoundingClientRect();return [r.left+r.width/2,r.top+r.height/2]"); say("marker",g)
    def shot(n): w.shot(n); say(n,w.js("return [document.getElementById('measure').className,document.getElementById('num').textContent,document.getElementById('gnum').textContent]"))
    shot("eng-before"); w.mouse([{"type":"pointerMove","duration":60,"x":g[0],"y":g[1]},{"type":"pointerDown","button":0},{"type":"pointerMove","duration":300,"x":g[0]+80,"y":g[1]}]); time.sleep(.8); shot("eng-held")
    w.p.kill()
def film():   # a film of eight drags, for the eye
    window(180,110,760,560); opened(); f=os.path.abspath(OUT+"drags.mov"); q=subprocess.Popen(["screencapture","-v","-V","24","-C","-x","-R","180,110,760,560",f]); time.sleep(2.5)
    for nme,st,at,pa in (("f1","middle",(0,0),[(1500,90,0)]),("f2","same",(0,0),[(300,-160,0)]),("f3","same",(0,0),[(900,200,-150)]),("f4","same",(24,0),[(600,-120,0)]),("f5","same",(0,0),[(400,("r",120),0)]),("f6","same",(0,0),[(1200,("l",17),0)])): drag(nme,st,at,pa)
    q.wait(); say(sh("ls","-la",f)); sh("avconvert","--source",f,"--preset","PresetHighestQuality","--output",f.replace(".mov",".mp4"),"--replace",t=120)
# ---------------------------------------------------------------- jobs 2 and 4, the black buttons under a real mouse and real keys
F_="can-artificial-minds-feel/"; EXP5={1:"c01-mirror-search",2:"c03-two-reports",3:"c05-grammar-trap",4:"c09-stitched-movie",5:"c08-where-light-begins"}
BREC=r"""
if(window.__b)return 'there';
var B=window.__b={f:[],b:null,on:false,e:[]};
B.vis=function(e){var r=e.getBoundingClientRect();return r.width>0&&r.height>0&&getComputedStyle(e).visibility!='hidden'};
B.words=function(e){return (e.getAttribute('aria-label')||e.textContent).replace(/\s+/g,' ').trim()};
B.sig=function(){var o=[];[].forEach.call(document.querySelectorAll('main button,main a.am-soft'),function(e){if(B.vis(e)&&!e.closest('.apx')&&!e.closest('.vh')&&!e.matches('.vh,.peek'))o.push(B.words(e).slice(0,26))});var n=[];[].forEach.call(document.querySelectorAll('#where,#what,main h2'),function(e){if(B.vis(e)&&e.textContent.trim())n.push(e.textContent.replace(/\s+/g,' ').trim().slice(0,40))});return n.join(' / ')+' | '+o.join(', ')};
B.quick=function(){var h=0,s=0;[].forEach.call(document.querySelectorAll('main button,main a.am-soft'),function(e){if(B.vis(e)&&!e.closest('.apx')){var r=e.getBoundingClientRect();s=(s*31+Math.round(r.width)+B.words(e).length*7)%1e9}});return s+(document.querySelector('#where')||{textContent:''}).textContent};
['pointerdown','pointerup','click','keydown','keyup'].forEach(function(n){window.addEventListener(n,function(e){if(B.on)B.e.push([Math.round(performance.now()*10)/10,n,e.isTrusted?1:0,(e.altKey?'Option+':'')+(e.key||'')])},true)});
(function look(t){requestAnimationFrame(look);if(!B.on||!B.b)return;var b=B.b,l=b.querySelector('.am-label'),m=(b.style.getPropertyValue('--am-face-motion').match(/,([\d.]+)\)/)||[0,1])[1],c=getComputedStyle(b,'::before').backgroundColor;
 B.f.push([Math.round(performance.now()*10)/10,b.isConnected&&B.vis(b)?1:0,b.classList.contains('am-over')?1:0,b.classList.contains('am-held')?1:0,+m,c,l?getComputedStyle(l).webkitTextStrokeWidth:'',B.quick(),+getComputedStyle(b).opacity])})(0);
return 'laid'"""
FIND=r"""
var w=arguments[0],k=arguments[1]||0,B=window.__b,l=[].filter.call(document.querySelectorAll('button,a,summary,[role=button]'),function(e){return B.vis(e)&&B.words(e).indexOf(w)==0&&!e.matches(':disabled,[aria-disabled=true]')&&!e.inert&&getComputedStyle(e).opacity>.95&&!e.classList.contains('spent')});var e=l[k];if(!e)return null;
var r=e.getBoundingClientRect(),far=r.top<4||r.bottom>innerHeight-4;if(far){e.scrollIntoView({block:'center',behavior:'instant'});r=e.getBoundingClientRect()}B.b=e;
return {x:r.left+r.width/2,y:r.top+r.height/2,w:r.width,h:r.height,far:far,black:e.classList.contains('am-black'),soft:e.classList.contains('am-soft'),over:e.classList.contains('am-over'),bg:getComputedStyle(e,'::before').backgroundColor,ink:e.querySelector('.am-label')?getComputedStyle(e.querySelector('.am-label')).webkitTextStrokeWidth:'',focus:document.activeElement===e,ring:e.matches(':focus-visible'),t:B.words(e),top:screenY+outerHeight-innerHeight,left:screenX,go:e.tagName=='A'}"""
GREY="var B=window.__b,o=[];[].forEach.call(document.querySelectorAll('main button,main a.am-soft'),function(e){if(B.vis(e)&&!e.closest('.apx')&&(e.matches(':disabled,[aria-disabled=true]')||+getComputedStyle(e).opacity<.9))o.push(B.words(e)+' '+getComputedStyle(e).opacity)});return o"
PLACES="var o=[];[].forEach.call(document.querySelectorAll('main h1,main h2,main p,main button,main img,main li,main .pic,main .card,main .board'),function(e,i){if(!e.__i)e.__i=i+1;if(__b.vis(e)){var r=e.getBoundingClientRect();o.push([e.__i,Math.round(r.left),Math.round(r.top+scrollY),Math.round(r.width),(e.id||e.className||e.tagName)+':'+e.textContent.replace(/\\s+/g,' ').trim().slice(0,22)])}});return o"
def moved(a,b): m={x[0]:x for x in b}; return [f"{x[4]} by {m[x[0]][1]-x[1]},{m[x[0]][2]-x[2]}" for x in a if x[0] in m and (abs(m[x[0]][1]-x[1])>1 or abs(m[x[0]][2]-x[2])>1)][:6]
def at_(p): return "%d %d"%(round(p["left"]+p["x"]),round(p["top"]+p["y"]))
def wait_for(w,t=4,k=0):
    end=time.time()+t
    while time.time()<end:
        try: p=js(FIND,w,k)
        except JSError: p=None; js(BREC)
        if p: return p
        time.sleep(.03)
    return None
SEEN=[]
def tell(F,E,name,p,kind):
    """the way of one press: when it is seen, when the screen changes"""
    d=[e[0] for e in E if e[1] in("pointerdown","keydown")]; 
    if not d or not F: say(f"    {name}: nothing heard"); return
    t0=d[0]; base=F[0][7]; held=[f[0]-t0 for f in F if f[0]>=t0 and (f[4]<.96 or f[3]) and f[1]]; deep=min([f[4] for f in F if f[0]>=t0 and f[1]] or [1]); ch=[f[0]-t0 for f in F if f[0]>t0 and (f[7]!=base or not f[1])]
    before=[x for x in held if not ch or x<ch[0]]; SEEN.append((kind,len(before),held[0] if held else None,ch[0] if ch else None))
    say(f"    press '{name}': seen after {held[0]:.0f} ms, {len(before)} frames before the change, face down to {deep:.2f}, screen changes after {ch[0]:.0f} ms" if held and ch else f"    press '{name}': seen {held[:1]} {len(before)} frames, face {deep:.2f}, change {ch[:1]}","" if before else "NOT SEEN BEFORE THE CHANGE")
def press2(w,how="click",k=0,careful=True,hold=35,note=True):
    p=wait_for(w,k=k)
    if not p: say("    NOT FOUND",w,"|",js("return __b.sig()")); snap("not-found"); return None
    if careful:
        a=js(FIND,w,k); H("m %d %d"%(p["left"]+max(4,p["x"]-p["w"]/2-25),p["top"]+p["y"]+p["h"]/2+18),"w 60"); js("__b.b.blur&&0;return 1"); H("go 90 "+at_(p),"w 260"); h=js(FIND,w,k) or p
        if p["black"]: say(f"    mouse on '{p['t'][:30]}': over {h['over']}, color {p['bg']} to {h['bg']}, ink {p['ink']} to {h['ink']}","" if h["over"] and h["bg"]!="rgb(21, 21, 21)" else "THE MOUSE IS NOT SEEN")
    elif how!="same": H("m "+at_(p))
    js("__b.f=[];__b.e=[];__b.on=true;return 1")
    if how=="double": H("d","w 25","u","w 70","d 2","w 25","u 2")
    elif how=="triple": H("d","w 25","u","w 70","d 2","w 25","u 2","w 70","d 3","w 25","u 3")
    else: H("d",f"w {hold}","u")
    return p
def after(name,p,kind,wait=.75):
    time.sleep(wait)
    try: r=js("var B=window.__b;if(!B)return null;B.on=false;return [B.f,B.e]")
    except JSError: r=None
    if r is None: js(BREC); say(f"    press '{name}': a new page, {js('return document.title')[:50]}"); return None
    if kind and p and p["black"]: tell(r[0],r[1],name,p,kind)
    return r
SEQ5={1:["Start","Found it","Can’t find it","I’m not sure","Behind my eyes","Can’t find it","A thought","#line","See both lines"],2:["Start"]+["Human","Next","Machine","Next"]*3+["Human","Next","Machine","See results"],3:["Lift out “It”","Lift out “The lightning”","Lift out “I” from “I am","Lift out “I” from “I feel","What does this mean?"],4:["Start","Show me","Next picture","Show me","Next picture","Show me","Go to part 2","Close all the gaps","What does this mean?"],5:["#black","#red","What does this mean?"]}
COMES=("Human","Machine","Lift out “I” from “I feel","Show me","Close all the gaps","#red")
def lines5(which,to):
    p=js("var s=document.getElementById('stage'),k=document.getElementById(arguments[0]).querySelector('.knob').getBoundingClientRect(),t=s.getBoundingClientRect(),c=getComputedStyle(s),a=parseFloat(c.paddingTop),b=parseFloat(c.paddingBottom);if(k.top<0||t.bottom>innerHeight)s.scrollIntoView({block:'center',behavior:'instant'});k=document.getElementById(arguments[0]).querySelector('.knob').getBoundingClientRect();t=s.getBoundingClientRect();return [k.left+k.width/2,k.top+k.height/2,t.top+a+(t.height-a-b)*arguments[1]/10,screenX,screenY+outerHeight-innerHeight]",which,to)
    H("m %d %d"%(p[3]+p[0],p[4]+p[1]),"w 120","d","w 40","go 300 %d %d"%(p[3]+p[0],p[4]+p[2]),"w 60","u"); time.sleep(.5)
def go5(i,mode,pics=False):
    """mode careful, fast, double, triple: one experiment from Start to its last screen, and the black button at the end"""
    visit(F_+EXP5[i]+".html",1.6); js(BREC); say(f"  EXPERIMENT {i}, {mode}"); sigs=[js("return __b.sig()")]; g=js(GREY); g and say("    GREY",g)
    for k,w in enumerate(SEQ5[i]):
        if w=="#line":
            time.sleep(.5); q=js("var r=document.getElementById('line').getBoundingClientRect();return [screenX+r.left+60,screenY+outerHeight-innerHeight+r.top+r.height/2]"); H("m %d %d"%tuple(q),"d","w 40","u","w 250",*[f"key {c}" for c in(34,49,3,31,32,45,2)]); time.sleep(.3); continue   # I found
        if w[0]=="#": pl=js(PLACES); lines5(w[1:],4 if w=="#black" else 7); time.sleep(.6); m=moved(pl,js(PLACES)); mode=="careful" and m and say(f"    after {w} moved:",m); g=js(GREY); g and say("    GREY after",w,g); continue
        black=w in("Start","Next","See results","Next picture","Go to part 2","What does this mean?","See both lines")
        pl=js(PLACES) if mode=="careful" and w in COMES else None
        p=press2(w,mode if mode in("double","triple") and black else "click",careful=mode=="careful" and black)
        if not p: return
        r=after(w,p,mode if black else None,{"careful":.9,"fast":.0,"double":1.15,"triple":1.3}[mode] if mode!="fast" else .22)
        if mode!="fast": sigs.append(js("return __b.sig()"))
        if mode=="careful":
            g=js(GREY); g and say(f"    GREY after '{w}':",g)
            if pl: time.sleep(.7); m=moved(pl,js(PLACES)); m and say(f"    after '{w}' moved:",m)
            if pics or w in("Start",): snap(f"x{i}-{k:02d}")
            o=js("var e=document.elementFromPoint(arguments[0],arguments[1]);e=e&&e.closest('button,a.am-soft');return e?[__b.words(e),e.classList.contains('am-over'),e.classList.contains('am-black')]:null",p["x"],p["y"])
            if o: H("m %d %d"%(p["left"]+p["x"]+2,p["top"]+p["y"]+1),"w 180"); say(f"    under the resting mouse now '{o[0][:24]}' over {o[1]}, after a small move",js("var e=document.elementFromPoint(arguments[0],arguments[1]);e=e&&e.closest('button,a.am-soft');return e?e.classList.contains('am-over'):null",p["x"]+2,p["y"]+1))
    time.sleep(.8); end=js("return __b.sig()"); say("    END:",end[:230]); snap(f"x{i}-{mode}-end")
    w="Back to the essay" if i==5 else "Next experiment"
    p=press2(w,"double" if mode in("double","triple") else "click",careful=mode=="careful"); 
    if p: say(f"    '{p['t'][:44]}' at {round(p['y'])}, needed a scroll {p['far']}"); time.sleep(1.8 if mode!="fast" else 1.2); say("    then:",js("return location.pathname.split('/').pop()+location.hash+' '+document.title.slice(0,40)")); js(BREC)
    return sigs
def black():
    window(0,25,1024,740)
    A={i:go5(i,"careful",True) for i in (1,2,3,4,5)}; norm=lambda s: re.sub(r"\d:\d\d","",s)
    globals()["CARE"]=A; say("  seen:",len([x for x in SEEN if x[1]]),"of",len(SEEN))
def quickly():
    window(0,25,1024,740)
    for i in (1,2,3,4,5):
        for r in range(2): go5(i,"fast")
    say("  fast presses seen before the change:",len([x for x in SEEN if x[1]]),"of",len(SEEN),"| first frame, ms:",sorted(round(x[2]) for x in SEEN if x[2]),"| change, ms:",sorted(round(x[3]) for x in SEEN if x[3]))
def twice():   # a double click must never skip a screen: the screens of the double walk beside those of the careful one
    window(0,25,1024,740)
    for i in (1,2,3,4,5):
        a=go5(i,"careful"); 
        for m in("double","triple"):
            b=go5(i,m)
            if a and b:
                for k,(x,y) in enumerate(zip(a,b)):
                    if re.sub(r"\d:\d\d|\d+\.\d+","",x)!=re.sub(r"\d:\d\d|\d+\.\d+","",y): say(f"    {m} DIFFERS at {k}: '{x[:150]}' against '{y[:150]}'")
                say(f"    {m}: {len(b)} screens compared")
def tab_to(w,most=60):
    """Tab until the button has the ring. The ring that a page puts there itself counts as nought steps."""
    for i in range(most):
        p=js("var e=document.activeElement;return [window.__b?__b.words(e).slice(0,60):'',e.matches(':focus-visible'),e.tagName]")
        if p[0].startswith(w) or (w[0]=="#" and js("return document.activeElement.id")==w[1:]): return i,p[1]
        H("key 48 alt" if ALTTAB else "key 48"); time.sleep(.07)
    return None,None
ALTTAB=True
def bykeys():
    global ALTTAB
    window(0,25,1024,740); visit(F_+EXP5[1]+".html",1.5); js(BREC); H("m 600 600","m 620 500"); seen=[]
    for alt in(False,True):
        for i in range(5): H("key 48 alt" if alt else "key 48"); time.sleep(.1); seen.append(js("return document.activeElement.tagName+':'+__b.words(document.activeElement).slice(0,20)"))
        say("  Tab"+(" with Option" if alt else ""),seen); seen=[]
    for key,code in(("Enter",36),("Space",49)):
        for i in (1,2,3,4,5):
            visit(F_+EXP5[i]+".html",1.5); js(BREC); say(f"  EXPERIMENT {i} by keys, {key}")
            for w in SEQ5[i]:
                if w=="#line": H(*[f"key {c}" for c in(34,49,3,31,32,45,2)]) if js("return document.activeElement.id")=="line" else (tab_to("#line"),H("key 34","key 45")); time.sleep(.3); continue
                n,ring=tab_to(w if w[0]!="#" else w)
                if n is None: say("    NOT REACHED by Tab:",w,"| on",js("return document.activeElement.outerHTML.slice(0,90)")); snap("keys-lost"); break
                if w[0]=="#": H(*[f"key {125 if w=='#black' else 126}"]*3); time.sleep(.5); continue
                p=js("var e=document.activeElement;__b.b=e;__b.f=[];__b.e=[];__b.on=true;return {black:e.classList.contains('am-black')}"); H(f"key {code}"); say(f"    '{w[:26]}' after {n} steps, ring {ring}"+("" if ring else " NO RING")); after(w,p,"keys",.95)
            time.sleep(.6); say("    END:",js("return __b.sig()")[:160])
    say("  key presses seen before the change:",len([x for x in SEEN if x[1]]),"of",len(SEEN))
def filmb():   # a film of one round, for the eye
    window(0,25,1024,740); f=os.path.abspath(OUT+"buttons.mov"); visit(F_+EXP5[4]+".html",1.5); js(BREC); q=subprocess.Popen(["screencapture","-v","-V","26","-C","-x",f]); time.sleep(2)
    for w in SEQ5[4]+["Next experiment"]: press2(w); time.sleep(1.1)
    q.wait(); sh("avconvert","--source",f,"--preset","PresetHighestQuality","--output",f.replace(".mov",".mp4"),"--replace",t=120)
# job 4
OTHER={"story":("did-ai-write-this/a-likely-story.html","humanizers","Humanize"),"talk":("artificial-mind-of-your-own/a-talking-machine-of-your-own.html","",""),"finch":("A-Salon-of-Witnesses/who-killed-aldous-finch.html","",""),"canon":("AI-future-canon/ai-future-canon.html","","")}
def other():
    window(0,25,1024,740)
    for k,(path,h,b) in OTHER.items():
        visit(path+("#"+h if h else ""),2.5); js(BREC); say("  PAGE",k); say("    its soft buttons:",js("var o={};[].forEach.call(document.querySelectorAll('.am-soft'),function(e){var t=__b.words(e).slice(0,34)+(__b.vis(e)?'':' (hidden)')+(e.classList.contains('am-black')?' BLACK':'');o[t]=(o[t]||0)+1});return o"))
        say("    all buttons with Load more or Share:",js("var o=[];[].forEach.call(document.querySelectorAll('button'),function(e){var t=__b.words(e);if(/^(Load more|Share)/.test(t))o.push(t+' '+e.className+' '+(__b.vis(e)?'shown':'hidden'))});return o"))
        for w in ["Load more","Share this"]+([b] if b else []):
            for how in("click","double"):
                c0=js("return [document.querySelectorAll('main li,.cr li,#readon li').length,[].filter.call(document.querySelectorAll('.cr-card,.cr li,li'),__b.vis).length,!!document.querySelector('#share-panel:popover-open')]"); p=press2(w,how)
                if not p: continue
                r=after(w,p,None,1.4); c1=js("return [document.querySelectorAll('main li,.cr li,#readon li').length,[].filter.call(document.querySelectorAll('.cr-card,.cr li,li'),__b.vis).length,!!document.querySelector('#share-panel:popover-open'),location.pathname.split('/').pop()]"); cl=len([e for e in (r or [[],[]])[1] if e[1]=="click"]); say(f"    {w} {how}: clicks {cl}, before {c0}, after {c1}"); None
                H("key 53"); time.sleep(.6)
                if not js("return location.pathname").endswith(path.split("/")[-1]): say("      LEFT THE PAGE"); visit(path,2.5); js(BREC)
def own():   # one button of the page itself, once and doubled, and how often it counted
    window(0,25,1024,740)
    ST="var c=document.getElementById('clip-box'),d=document.getElementById('full-table'),s=document.getElementById('share-panel');return {full:c?!c.hidden:null,table:d?d.open:null,chip:[].filter.call(document.querySelectorAll('.chip'),function(e){return e.getAttribute('aria-pressed')=='true'||e.classList.contains('on')||e.classList.contains('active')||e.getAttribute('aria-selected')=='true'}).map(__b.words),shown:[].filter.call(document.querySelectorAll('main li,main article,main .book,main .row'),__b.vis).length,share:!!s&&s.matches(':popover-open'),page:location.pathname.split('/').pop()+location.hash}"
    for k,ws in (("canon",["Fiction","Nonfiction","All 50","See the full ranking"]),("talk",["The whole page at full","Close"]),("finch",["Share this article","Copy link"]),("story",["Humanize"])):
        for how in ("click","double","triple"):
            visit(OTHER[k][0]+("#"+OTHER[k][1] if OTHER[k][1] else ""),2.2); js(BREC); say("  PAGE",k,how)
            for w in ws:
                a=js(ST); q=press2(w,"click" if w in("Share this article",) else how)
                if not q: continue
                r=after(w,q,None,1.2); say(f"    {w} {how}: clicks",len([e for e in (r or [[],[]])[1] if e[1]=="click"]),"| before",a,"| after",js(ST))
def fastest():   # as fast as the page takes it: every button the moment it is there, an answer again and again until it counts
    window(0,25,1024,740); W={}
    for i in (1,2,3,4,5,1,2,4):
        visit(F_+EXP5[i]+".html",1.6); js(BREC); say(f"  EXPERIMENT {i}, as fast as the page takes it"); t0=time.time(); last=t0
        for w in SEQ5[i]:
            if w=="#line":
                time.sleep(.3); q=js("var r=document.getElementById('line').getBoundingClientRect();return [screenX+r.left+60,screenY+outerHeight-innerHeight+r.top+r.height/2]"); H("m %d %d"%tuple(q),"d","w 40","u","w 120",*[f"key {c}" for c in(34,49,3,31,32,45,2)]); last=time.time(); continue
            if w[0]=="#": lines5(w[1:],4 if w=="#black" else 7); last=time.time(); continue
            n=0; s0=js("return __b.sig()"); t=time.time()
            while n<14:
                p=press2(w,careful=False); 
                if not p: break
                n+=1; black=p["black"]; time.sleep(.17); 
                try: s1=js("return __b.sig()")
                except JSError: js(BREC); break
                if s1!=s0: break
            say(f"    '{w[:24]}': press {n} counted, {time.time()-last-.17:.2f} s after the change before it"+(" BLACK" if black else "")); W.setdefault("black" if black else w[:12],[]).append(n); last=time.time()
            if not p: say("      STOPPED"); break
        say(f"    the whole of it in {time.time()-t0:.1f} s"); time.sleep(.5); say("    END:",js("return __b.sig()")[:170]); w="Back to the essay" if i==5 else "Next experiment"; p=press2(w,careful=False); t=time.time(); old=PAGE.get("id")
        while PAGE.get("id")==old and time.time()-t<6: time.sleep(.05)
        say(f"    '{w}': the next page after {time.time()-t:.2f} s"); time.sleep(1); say("    then:",js("return location.pathname.split('/').pop()+location.hash")); js(BREC)
    say("  presses until one counted:",W)
MS="var m=document.querySelector('.modal.open'),s=document.getElementById('share-panel'),d=document.getElementById('full-table');return {book:!!m,share:!!s&&s.matches(':popover-open'),table:d?d.open:null,chip:[].filter.call(document.querySelectorAll('.chip'),function(e){return e.getAttribute('aria-pressed')=='true'}).map(__b.words).join(),cards:document.querySelectorAll('.cr-list>li').length+'/'+[].filter.call(document.querySelectorAll('.cr li'),__b.vis).length,menu:[].filter.call(document.querySelectorAll('#am-mini li'),__b.vis).length,hum:(document.body.innerText.match(/Humanized with/gi)||[]).length,page:location.pathname.split('/').pop()+location.hash,y:Math.round(scrollY)}"
def one(name,path,w,k=0,pre=None):
    for how in ("click","double","triple"):
        visit(path,2.2); js(BREC)
        if pre: press2(*pre); time.sleep(1.2)
        if not js(FIND,w,k): say(f"    {name} {how}: NOT THERE"); continue
        time.sleep(.9); a=js(MS); p=press2(w,how,k)
        if not p: continue
        r=after(w,p,None,1.6); 
        try: b=js(MS)
        except JSError: js(BREC); b=js(MS)
        say(f"    {name} {how}: clicks",len([e for e in (r or [[],[]])[1] if e[1]=="click"]),"| changed:",{q:(a[q],b[q]) for q in b if a[q]!=b[q]})
def own2():   # the same buttons on the four other pages, each from a fresh page, once, twice and three times quickly
    window(0,25,1024,740)
    for k in ("story","talk","finch","canon"):
        path=OTHER[k][0]; say("  PAGE",k); one("Load more at the end",path,"Load more"); one("Share at the end",path,"Share this article",1); one("Share in the bar",path,"Share this article"); one("Load more in the menu",path,"Load more",0,("Menu",)); one("Experiments in the menu",path,"Experiments",0,("Menu",))
    say("  PAGE canon, its own"); path=OTHER["canon"][0]; one("chip Fiction",path,"Fiction",1); one("chip Nonfiction",path,"Nonfiction",1); one("link Fiction at the top",path,"Fiction"); one("link Nonfiction at the top",path,"Nonfiction"); one("the table",path,"See the full ranking")
    say("  PAGE story, its own"); one("Humanize",OTHER["story"][0],"Humanize")
def keys2():
    globals()["SEEN"].clear(); bykeys()
def hum():
    window(0,25,1024,740); p=OTHER["story"][0]+"#humanizers"
    for w in ("Humanize Passage A","Humanize the mixed"): one(w,p,w)
JOBS=dict(hum=hum,fastest=fastest,own2=own2,keys2=keys2,own=own,probe=probe,small=small,full=full,wide=wide,ground=ground,broken=broken,arrows=arrows,second=second,beside=beside,film=film,live=live,heldpic=heldpic,black=black,quickly=quickly,twice=twice,bykeys=bykeys,filmb=filmb,calm=lambda: say('  reduce motion',js("return matchMedia('(prefers-reduced-motion:reduce)').matches")),other=other)
if __name__=="__main__":
    start()
    for j in sys.argv[1:]:
        say("JOB",j); t=time.time()
        try: (j=="probe" or (n==0 and first())) ; JOBS[j]()
        except Exception as e:
            import traceback; say("  STOPPED",j,type(e).__name__,str(e)[:300]); say(traceback.format_exc()[-600:])
        say("  took",round(time.time()-t),"s")
    say("END")
