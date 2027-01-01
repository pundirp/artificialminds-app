"""mac22.py JOB...: brief 22, job 4, in real Safari on GitHub's own Mac. Stands on mac19.py. The page is the site's copy at the live commit, compared with the live one by the job."""
import os,sys
exec(open(os.path.dirname(os.path.abspath(__file__))+"/mac19.py").read().split('\nif __name__=="__main__":')[0])
SPY=[]; AGENT=AGENT+"\n"+open(os.path.dirname(os.path.abspath(__file__))+"/menuspy.js").read()
_post=Srv.do_POST
def do_POST(s):
    if s.path=="/__spy":
        b=s.rfile.read(int(s.headers.get("Content-Length") or 0)).decode("utf8","replace"); SPY.extend(json.loads(l) for l in b.splitlines() if l.startswith("[")); return s.out(200,b"{}")
    return _post(s)
Srv.do_POST=do_POST
CANON="AI-future-canon/ai-future-canon.html"; STILL="stillpoint/collection.html"; TWO="can-artificial-minds-feel/c03-two-reports.html"
MIDJ="""var o=[],q=arguments[0],m=innerHeight/2,b=null,s=1e9;[].forEach.call(document.querySelectorAll(q),function(e){var r=e.getBoundingClientRect();if(!r.height)return;var d=r.top<=m&&r.bottom>=m?0:Math.min(Math.abs(r.top-m),Math.abs(r.bottom-m));if(d<s){s=d;b=e}});var r=b.getBoundingClientRect();return [(b.getAttribute('alt')||b.textContent||(b.querySelector('img')||{}).alt||'').replace(/\\s+/g,' ').trim().slice(0,40),Math.round((m-r.top)/r.height*100)/100,Math.round(scrollY),innerWidth]"""
def jump22():   # the two links at the top of the Canon, once, twice, three times; then an honest press on a book after the jump; Humanize the same way
    window(0,25,1024,740)
    for r in range(3): one("link Fiction at the top",CANON,"Fiction"); one("link Nonfiction at the top",CANON,"Nonfiction")
    for r in range(2): one("Humanize Passage A",OTHER["story"][0]+"#humanizers","Humanize Passage A"); one("Humanize the mixed",OTHER["story"][0]+"#humanizers","Humanize the mixed")
def widths():   # the window made narrow and wide again, in the Canon and in Still Point
    for page,q in((CANON,".card"),(STILL,"#gallery > *")):
        for f in(.12,.35,.6,.85):
            window(0,25,1024,740); visit(page+"?n=%d"%random.randrange(10**6),2.4); js("scrollTo({top:document.documentElement.scrollHeight*arguments[0],behavior:'instant'});return 1",f); time.sleep(1); a=js(MIDJ,q); l=[]
            for w in(620,1024,780,1024): window(0,25,w,740); time.sleep(1.2); l.append(js(MIDJ,q))
            say("  ",page.split("/")[0],f,"before",a,"then",l,"right" if all(x[0]==a[0] for x in l) else "NOT THE SAME")
def keys22():   # with the menu open the arrows belong to nobody in Human or Machine?
    window(0,25,1024,740); visit(TWO+"?n=1",2.4); top()
    def at(sel): return js("var e=[].filter.call(document.querySelectorAll('button,a'),function(b){return b.textContent.trim().indexOf(arguments[0])==0&&b.getClientRects().length},0)[0];return e?1:0",sel)
    say(js("var b=[].filter.call(document.querySelectorAll('button'),function(b){return b.textContent.trim()=='Start'})[0];b&&b.click();return !!b")); time.sleep(1.5)
    N="return [document.querySelectorAll('[aria-pressed=true]').length,document.body.innerText.replace(/\\s+/g,' ').slice(0,200),!!document.querySelector(':popover-open')]"
    a=js(N); b=js("var r=document.querySelector('.am-burger').getBoundingClientRect();return [r.left+r.width/2,r.top+r.height/2]"); H("go 200 "+P(*b),"w 100","d","w 60","u","w 700"); m=js(N); H("key 123","w 500","key 124","w 500"); c=js(N); H("key 53","w 500","key 123","w 900"); d=js(N); say("  before",a); say("  menu open",m); say("  arrows with the menu open",c,"NOTHING HAPPENED" if m==c else "CHANGED"); say("  menu shut, left arrow",d)
def pics22(sizes=(("wide",1100,760),("mid",600,700))):   # the bare engine, where a picture of a page is not white: Figure 9 and each corrected place, wide and narrow
    sh("swiftc","-swift-version","5","-O",".github/duet/web.swift","-o",".duet/web",t=240); import mac14; w=mac14.E(); F=json.load(open(".github/duet/finds.json"))
    for name,wd,ht in sizes:
        w.do("POST","/window/rect",{"width":wd,"height":ht}); 
        for f,l in F.items():
            for x in l:
                w.do("POST","/url",{"url":LOCAL+f+"?z=%d#find-%d"%(random.randrange(10**6),x["n"])}); time.sleep(1.7); w.shot(f"{name}-w{x['n']:02d}")
        time.sleep(.3)
        for r in SPY:
            if r[2]=="FIND" and (r[4]!="there" or "WIDER" in str(r) or r[10:]): say("    ",name,json.dumps(r[3:],ensure_ascii=False)[:300])
        say("  ",name,"places found",len([r for r in SPY if r[2]=="FIND" and r[4]=="there"]),"of",len([r for r in SPY if r[2]=="FIND"])); SPY.clear()
    w.p.kill()
JOBS["phone22"]=lambda: pics22((("phone",375,640),("tablet",744,1000)))
def hum22():   # Humanize pressed once, twice, three times, each time on a fresh page
    window(0,25,1024,740)
    for r in range(4):
        for w,l in(("Humanize Passage A","Humanize Passage A"),("Humanize the mixed","Humanize the mixed")): one(w,OTHER["story"][0],l)
JOBS.update(hum22=hum22,jump22=jump22,widths=widths,keys22=keys22,pics22=pics22)
if __name__=="__main__":
    start()
    for j in sys.argv[1:]:
        say("JOB",j); t=time.time()
        try: (n==0 and first()); JOBS[j]()
        except Exception as e:
            import traceback; say("  STOPPED",j,type(e).__name__,str(e)[:300]); say(traceback.format_exc()[-600:])
        say("  took",round(time.time()-t),"s")
    say("END")
