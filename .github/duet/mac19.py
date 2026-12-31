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
var name=(q('bttl')+q('blast')).replace(/\s+/g,' ');
if(name.indexOf((w.title||'?').replace(/\s+/g,' '))<0)bad.push('name '+name+' is not '+w.title);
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
    for nme,x,y,go,shut in (("beside-line",s["l"]-30,s["gy"],0,True),("within-12",s["l"]-9,s["gy"]-20,0,None),("ground-left",40,s["h"]/2,0,True),("ground-low",60,s["h"]-20,0,True),("ground-drag",40,s["h"]/2,60,False),("ground-top",300,12,0,True)):
        opened(); js(TAKE); H("m "+P(x+5,y+8),"w 80","m "+P(x,y),"w 80","d","w 60"); go and H("go 300 "+P(x+go,y)); H("u"); time.sleep(1); z=js(ST); say(f"  {nme} at {round(x)},{round(y)}: open {z['open']}, picture {z['n']}, heard",[e[1]+'@'+str(e[5]) for e in js(TAKE)["e"]],"" if shut is None or z["open"]!=shut else "NOT AS SAID")
def broken():   # something else happens in the middle of a drag
    window(180,110,760,560); opened(); subprocess.Popen(["open","-a","TextEdit"]); time.sleep(3); front(); time.sleep(1); snap("two-apps")
    def act(kind):
        return {"window":"run open "+os.path.expanduser("~/Documents"),"app":"run open -a TextEdit","notice":"run osascript -e 'display notification \"A test\" with title \"Duet\"'","switch":"key 48 cmd"}.get(kind)
    for rnd in range(3):
        for kind in ("window","app","notice","switch","second"):
            front(); time.sleep(.7); s=begin("middle"); x0,y0=s["gx"],s["gy"]; nme=f"{kind}-{rnd+1}"
            H("m "+P(x0-30,y0-70),"w 40","go 120 "+P(x0,y0),"w 120","d","w 50","go 350 "+P(x0+80,y0))
            if kind=="second": H("rd","w 60","ru","w 300")
            else: H(act(kind),"w 1300")
            m1=js(ST); front=osa('tell application "System Events" to get name of first process whose frontmost is true'); rnd==0 and snap(nme+"-in-the-middle")
            H("go 400 "+P(x0-70,y0-10)); m2=js(ST); H("w 60","u"); time.sleep(.9); z=js(ST); a=js(TAKE)
            say(f"    in front: {front}. After it: held {m1['held']}, marker at {m1['gx']-x0:+.0f} for a hand at +80. After the next move: held {m2['held']}, marker at {m2['gx']-x0:+.0f} for a hand at -70"); judge(nme,s,a,z,0,x0-70)
            rnd==0 and snap(nme+"-after"); H("key 53") if kind=="second" else None; time.sleep(.3)
            if not js(ST)["open"]: opened()
    sh("pkill","TextEdit")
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
def film():   # a film of eight drags, for the eye
    window(180,110,760,560); opened(); f=os.path.abspath(OUT+"drags.mov"); q=subprocess.Popen(["screencapture","-v","-V","24","-C","-x","-R","180,110,760,560",f]); time.sleep(2.5)
    for nme,st,at,pa in (("f1","middle",(0,0),[(1500,90,0)]),("f2","same",(0,0),[(300,-160,0)]),("f3","same",(0,0),[(900,200,-150)]),("f4","same",(24,0),[(600,-120,0)]),("f5","same",(0,0),[(400,("r",120),0)]),("f6","same",(0,0),[(1200,("l",17),0)])): drag(nme,st,at,pa)
    q.wait(); say(sh("ls","-la",f)); sh("avconvert","--source",f,"--preset","PresetHighestQuality","--output",f.replace(".mov",".mp4"),"--replace",t=120)
JOBS=dict(probe=probe,small=small,full=full,wide=wide,ground=ground,broken=broken,arrows=arrows,beside=beside,film=film)
if __name__=="__main__":
    start()
    for j in sys.argv[1:]:
        say("JOB",j); t=time.time()
        try: (j=="probe" or (n==0 and first())) ; JOBS[j]()
        except Exception as e:
            import traceback; say("  STOPPED",j,type(e).__name__,str(e)[:300]); say(traceback.format_exc()[-600:])
        say("  took",round(time.time()-t),"s")
    say("END")
