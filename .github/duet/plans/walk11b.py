"""The launch day, rehearsed (job 1 of brief 11). python3 walk11b.py PLAN OUTDIR"""
import json,sys,os; sys.path.insert(0,__file__.rpartition('/')[0] or '.')
import walk11; from walk11 import *
P={}
ASK=lambda n: dict(HOST("asked",n),name="asked-"+n,settle=0)
NET=lambda to: HOST("net",to,settle=0.2)
PULL=lambda n: dict({"do":"drag","y1":0.3,"y2":0.85,"seconds":0.6,"hold":0.5,"name":n,"settle":3})
TODAY=lambda n: HAS(n,id="gallery-today")
H=lambda: [ROOT,tab("Home","h",shot=False)]
def ready(n,essay,downs=8,keep=True,wid=False,pad=False):   # an app as it is installed from the store, and a reader who has begun
    a=[ROT("portrait","up",shot=False),SITE("site"),NET("fast"),FRESH,ASK(n+"-x"),LAUNCH(n+"-a",settle=4),ASK(n+"-a")]
    a+=SETT(n+"-set")+[SLIDE(n+"-size",stop=2)]+([T(n+"-keep",id="keep-gallery",settle=1,shot=False),WAIT(20),S(n+"-kept")] if keep else [])+[ROOT]
    if wid: a+=addwid(n)
    a+=newmenu(READ(essay,n+"-e",downs,3))+[NUDGE(n+"-place"),WAIT(2.5),ROOT]+H()+[HAS(n+"-strip",id="continue-reading"),S(n+"-home0"),ASK(n+"-before")]
    return a
def addwid(n):
    hold={"do":"pressxy","x":0.5,"y":0.7,"seconds":2.2,"name":n+"-w1","settle":1.5,"shot":False}
    return [ROOT,WAIT(3),{"do":"home","name":"hh","settle":2,"shot":False},SB(hold),SB(T("w2",label="Edit",type="button",wait=3,settle=1.5,shot=False)),SB(T("w3",label="Add Widget",type="button",wait=3,settle=3,shot=False)),SB(T("w4",type="search",wait=4,settle=1.5,shot=False)),SB(TYPE("Artificial","w5",settle=2.5,shot=False)),SB(T("w6",has="Artificial Minds",wait=4,settle=4,shot=False)),SB(T("w7",has="Add Widget",type="button",wait=3,settle=4,shot=False)),SB(T("w8",label="Done",type="button",wait=3,settle=2,shot=False)),SB(S(n+"-widget0",settle=5)),SB(LIST(n+"-widget0-l")),{"do":"front","name":"fr","settle":2,"shot":False}]
def wid_(n): return [{"do":"home","name":"hh","settle":6,"shot":False},SB(S(n+"-widget",settle=1)),SB(LIST(n+"-widget-l")),{"do":"front","name":"fr","settle":2,"shot":False}]
def look(n,q,has=None,essay=None,tile=None,places=True):   # do the app's screens agree with each other?
    a=H()+[S(n+"-home",settle=1),LIST(n+"-home-l"),HAS(n+"-strip",id="continue-reading")]
    if places: a+=[T(n+"-strip-open",id="continue-reading",wait=2,settle=3.5),S(n+"-place",settle=0.5),ROOT]
    a+=[tab("Latest",n+"-latest",settle=2),LIST(n+"-latest-l"),tab("Experiments",n+"-exp",settle=1.5),LIST(n+"-exp-l"),tab("Gallery",n+"-gal",settle=2.5),TODAY(n+"-today"),LIST(n+"-gal-l")]
    a+=H()+[B("Menu",n+"-menu",settle=1.6),T("mm",id="menu-more",wait=1.5,shot=False,settle=0.8),S(n+"-menu2",settle=0.5),LIST(n+"-menu-l"),ROOT]
    for k,w in enumerate(q): a+=H()+[B("Search","s",shot=False,settle=1.4),FIELD,{"do":"clear","n":24,"name":"c","shot":False},TYPE(w,n+"-q%d"%k,settle=2),LIST(n+"-q%d-l"%k),T(n+"-q%d-open"%k,id="search-row",wait=2,settle=3.5),ROOT]
    a+=SETT(n+"-set")+[VALUE(n+"-size-v","size-slider"),VALUE(n+"-keep-v","keep-gallery"),ROOT]
    return a
FIRST=lambda n: [dict(LAUNCH(n+"-b",settle=0.2),burst=8,gap=0.4),S(n+"-b2",settle=3),ASK(n+"-b")]
AGAIN_=lambda n: [LAUNCH(n+"-c",settle=5),ASK(n+"-c")]
OFFL=lambda n: [LAUNCH(n+"-off","-uiTestingOffline",settle=3)]+H()+[HAS(n+"-off-strip",id="continue-reading"),tab("Gallery",n+"-off-gal",settle=2.5),T(n+"-off-pic",id="gallery-today",wait=3,settle=2.5)]+[{"do":"drag","x1":0.85,"y1":0.4,"x2":0.15,"y2":0.4,"hold":0,"seconds":0.2,"name":n+"-off-n%d"%j,"settle":1.5} for j in range(1,4)]+[ROOT]
def s_first(p): return ready("f","2b",wid=True)+[SITE("starter")]+FIRST("fs")+[SITE("first")]+FIRST("f1")+AGAIN_("f1")+look("f1",["zephyrquill","octopus"])+wid_("f1")+OFFL("f1")
def s_word(p):
    a=ready("w","10",10)
    a+=[SITE("word")]+([PULL("w-pull"),S("w-pull2",settle=2),ASK("w-b")] if p else FIRST("w"))+look("w",["zephyrquill"])
    return a+newmenu(OPENP("10","w-again"))+IN("w-again",[S("w-again2",settle=2),{"do":"until","has":"Zephyrquill","web":True,"dir":"down","name":"w-new","max":16,"from":0.35,"to":0.75}])+[ROOT]+SETT("w-ab")+[T("ab",id="menu-about",wait=1,shot=False) if False else HAS("w-about-row",has="About Artificial Minds"),ROOT]+AGAIN_("w")
def s_essay(p):
    a=ready("n","3")+[SITE("essay")]+FIRST("n")+look("n",["marrowlight"])
    a+=H()+[T("n-card",has="A Test of the Launch",type="button",wait=2,settle=2),T("n-card-open",id="open-card-read",wait=2,settle=4)]+[LIST("n-new-l"),DOWN("n-new-d1"),DOWN("n-new-d2"),NUDGE("n-new-n"),B("Contents","n-new-contents",wait=2,settle=1.6),ROOT]
    return a+H()+[tab("Latest","l",shot=False),T("n-latest-open",has="A Test of the Launch",wait=2,settle=3.5),ROOT]+OPENP("a-test-of-the-launch","n-tile")+[S("n-tile2",settle=1),ROOT]+AGAIN_("n")
def s_exper(p):
    a=ready("x","2a")+[SITE("exper")]+FIRST("x")+look("x",["lanternfold"])
    return a+EXP("The Launch Test","x-new")+IN("x-new",[S("x-new2",settle=2),T("x-new-begun",label="Begin",settle=1.5)])+[ROOT]+newmenu(OPENP("2a","x-again"))+IN("x-again",[S("x-again2",settle=2),RE("x-r",has="The Launch Test",type="link",web=True),S("x-card",settle=1),T("x-card-open",has="The Launch Test",type="link",web=True,wait=2,settle=3,hit=False)])+[ROOT]+AGAIN_("x")
def s_pics(p):
    a=ready("p","9",wid=True)+[SITE("pics")]+FIRST("p")+[WAIT(15)]+look("p",["launch test","two standing"])+wid_("p")
    a+=H()+[tab("Gallery","g",shot=False),tab("Gallery","g",shot=False,settle=1.5),{"do":"until","label":"First Launch Test Picture","type":"button","name":"p-seen","max":4,"from":0.7,"to":0.4},T("p-new",label="First Launch Test Picture",type="button",wait=3,settle=3),T("p-new-i",id="viewer-about",wait=2,settle=1.5),ROOT]
    a+=[{"do":"openurl","url":"https://artificial-minds.org/stillpoint/collection.html#two-standing-one-lying-down","name":"p-gone-link","settle":4},ROOT]
    return a+AGAIN_("p")+OFFL("p")
def s_gone(p):
    a=ready("g","8",12)+newmenu(OPENP("8","g-mid"))+[S("g-mid2",settle=2)]
    a+=[SITE("gone")]+[dict(HOST("start","plain"),name="g-start",settle=6,shot=True),S("g-b2",settle=2),ASK("g-b")]
    a+=[DOWN("g-down"),NUDGE("g-nudge"),B("Contents","g-contents",wait=2,settle=1.6),ROOT]+look("g",["sherpa","truck"],places=True)
    a+=[{"do":"openurl","url":"https://artificial-minds.org/feeding-an-ai-agent-the-facts/your-order-is-on-the-truck.html","name":"g-link","settle":4},ROOT]
    a+=newmenu(OPENP("7","g-other",shot=False))+[ROOT]+AGAIN_("g")
    b=ready("h","8",12,keep=False)+[SITE("gone")]+H()+[PULL("h-pull"),S("h-pull2",settle=2),HAS("h-strip",id="continue-reading"),ASK("h-b")]
    return a+b
def s_moved(p):
    a=ready("m","4",10)+newmenu(OPENP("4","m-mid"))+[SITE("moved")]+[dict(HOST("start","plain"),name="m-start",settle=6,shot=True),S("m-b2",settle=2),ASK("m-b"),DOWN("m-down"),B("Share","m-share",wait=2,settle=1.6),SHUTS,ROOT]+look("m",["steamboatman"])
    return a+[{"do":"openurl","url":"https://artificial-minds.org/did-ai-write-this/a-likely-story.html","name":"m-link","settle":4},ROOT]+AGAIN_("m")
def s_bad(p):
    a=ready("b","5")
    for k in ("half","empty","errpage"): a+=[SITE(k)]+[LAUNCH("b-"+k,settle=4),ASK("b-"+k)]+H()+[HAS("b-%s-strip"%k,id="continue-reading"),S("b-%s-home"%k),tab("Latest","b-%s-latest"%k,settle=1.5),PULL("pl") if False else S("b-%s-l2"%k,settle=0.2)]
    a+=look("bq",["zephyrquill"])
    a+=[SITE("dead")]+FIRST("bd")+H()+[T("bd-card",has="A Test of the Launch",type="button",wait=2,settle=2),T("bd-open",id="open-card-read",wait=2,settle=5),S("bd-open2",settle=6),LIST("bd-l"),SITE("essay"),T("bd-again",label="Try again",type="button",wait=2,settle=4),ROOT]
    return a+look("be",["marrowlight"],places=True)
def s_line(p):   # no connection, and a connection that ends in the middle
    a=ready("l","6b")+[SITE("word"),NET("cutindex")]+FIRST("lc")+look("lc",["zephyrquill"])
    a+=[NET("cutall"),LAUNCH("la",settle=5),ASK("la")]+newmenu(OPENP("10","la-10"))+[S("la-10b",settle=2),ROOT]+[tab("Gallery","la-gal",settle=2),ROOT]
    a+=[NET("none"),LAUNCH("ln",settle=6),ASK("ln")]+H()+[S("ln-home"),tab("Latest","ln-latest",settle=2)]+newmenu(OPENP("7","ln-7"))+[S("ln-7b",settle=3),ROOT]
    a+=[NET("fast")]+H()+[PULL("lf-pull"),S("lf-pull2",settle=3),ASK("lf")]+look("lf",["zephyrquill"])
    a+=newmenu(OPENP("10","lf-10"))+[S("lf-10b",settle=2),ROOT]
    return a+[SITE("all"),NET("cutall")]+FIRST("lx")+[NET("fast"),LAUNCH("ly",settle=6),ASK("ly")]+look("ly",["marrowlight"])
def s_back(p):
    a=ready("k","10",10,wid=True)+[SITE("all")]+FIRST("ka")+look("ka",["zephyrquill","lanternfold"])+wid_("ka")
    a+=newmenu(OPENP("a-test-of-the-launch","k-new") if not p else OPENP("a-test-of-the-launch","k-new"))+[DOWN("d%d"%j,shot=False,settle=4) for j in range(6)]+[NUDGE("k-new-place"),ROOT]
    a+=[SITE("first")]+FIRST("kb")+look("kb",["marrowlight","zephyrquill"])+wid_("kb")
    return a+newmenu(OPENP("10","k-again"))+[S("k-again2",settle=2),ROOT]+AGAIN_("kb")+OFFL("kb")
def w_(k,*fs):
    pad=k in("mini","ipad"); a=[]
    for f in fs: a+=f(pad)
    return allcards(loose(a)) if pad else a
P["day1"]=[{"proa":w_("proa",s_first),"prob":w_("prob",s_pics),"mini":w_("mini",s_first),"ipad":w_("ipad",s_pics)},{"proa":w_("proa",s_word),"prob":w_("prob",s_gone),"mini":w_("mini",s_word),"ipad":w_("ipad",s_gone)}]
P["day2"]=[{"proa":w_("proa",s_essay),"prob":w_("prob",s_moved),"mini":w_("mini",s_essay),"ipad":w_("ipad",s_moved)},{"proa":w_("proa",s_exper),"prob":w_("prob",s_bad),"mini":w_("mini",s_exper),"ipad":w_("ipad",s_bad)}]
P["day3"]=[{"proa":w_("proa",s_line),"prob":w_("prob",s_back),"mini":w_("mini",s_line),"ipad":w_("ipad",s_back)}]
if __name__=="__main__":
    R=P[sys.argv[1]]; out=sys.argv[2]; os.makedirs(out,exist_ok=True)
    for f in os.listdir(out): os.remove(out+"/"+f)
    for i,d in enumerate(R+([] if "live" in sys.argv else [{"end":[]}]),1): json.dump(d,open(f"{out}/{i}.json","w"),indent=0)
    print([{k:len(v) for k,v in r.items()} for r in R])
