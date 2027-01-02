"""Build 70, every screen on every set-up, in the same state (1 January 2027). python3 walk25.py PLAN OUTDIR.
Each set-up starts with the app installed anew, and takes the same steps in the same order."""
import sys,os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import walk23 as b
from walk23 import w,ROT,DUO,write
P={}
SH=lambda n,t=1.2,**k: dict({"do":"shot","name":n,"settle":t,"dump":True},**k)
HAS=lambda n,**k: w.HAS(n,**dict(dict(wait=1.2),**k))
Q=dict(shot=False)
def END(n,t): return w.END("q",t,settle=1.8,shot=False)
def tab(l,**k): d=dict(w.tab(l,"t",shot=False,settle=1.8),**k); d.pop("type"); return d
def walk(wide,pad,side,phone=False,parts="abcde"):
    """wide: Home is the list beside the card. pad: Contents is a column."""
    MENU=lambda: w.B("Menu","m",wait=4,settle=1.6,**Q)
    UPHOME={"do":"dragel","id":"band-2" if side and phone else "band-4","dy":-.45 if side and phone else -.35,"name":"homelist","settle":1.2,"shot":False}
    DOWN=w.DOWN("d",**Q)
    a=[w.FRESH,w.LAUNCH("open",settle=6,shot=False)]
    if "a" in parts:
        a+=[SH("home"),HAS("h-x",id="intro-close"),HAS("h-intro",has="Getting to know"),HAS("h-continue",id="continue-reading"),HAS("h-b1",id="band-1")]
        a+=([UPHOME,UPHOME] if wide else [DOWN,DOWN])+[SH("home-down"),HAS("h-b1-down",id="band-1"),tab("Home",settle=2.2),SH("home-tab-again",.3),HAS("h-b1-again",id="band-1")]
        a+=[w.T("logo",id="bar-title",wait=3,settle=2,**Q),HAS("h-b1-logo",id="band-1"),{"do":"until","id":"band-4","name":"b4","max":4,"from":.6,"to":.45,"shot":False} if not wide else w.WAIT(.1),w.T("b4t",id="band-4",wait=2,settle=2.5,**Q),SH("home-card"),HAS("h-intro-card",has="Getting to know"),HAS("h-continue-card",id="continue-reading"),HAS("h-read-card",id="open-card-read")]
        a+=[w.T("logo2",id="bar-title",wait=3,settle=2,**Q),SH("home-logo",.3)]
        a+=[w.T("x",id="intro-close",wait=1.5,settle=1.5,**Q),SH("home-closed",.3),HAS("h-intro-closed",has="Getting to know")]
    if "b" in parts:
        a+=[tab("Latest"),SH("latest"),HAS("l-first",idhas="latest-",first=True),END("q",5),SH("latest-foot"),tab("Latest",settle=2.2),HAS("l-again",idhas="latest-",first=True),SH("latest-tab-again",.2)]
        a+=[tab("Experiments"),SH("experiments"),HAS("e-first",id="experiment-mirror-search"),END("q",4),SH("experiments-foot"),HAS("e-foot",id="experiment-mirror-search"),tab("Experiments",settle=2.2),HAS("e-again",id="experiment-mirror-search"),SH("experiments-tab-again",.2)]
        a+=[w.T("xp",id="experiment-mirror-search",wait=3,settle=4,**Q),SH("experiment"),DOWN,DOWN,SH("experiment-down"),w.B("Close","c",wait=3,settle=1.5,**Q)]
        a+=[tab("Gallery",settle=3.5),SH("gallery"),HAS("g-first",label="Still Point Gallery"),w.T("about",label="About Still Point",type="button",wait=2,settle=1.6,**Q),SH("gallery-story"),w.T("about2",label="About Still Point",type="button",wait=2,settle=1.6,**Q)]
        a+=[DOWN,DOWN,SH("gallery-down",2.5),HAS("g-down",label="Still Point Gallery"),tab("Gallery",settle=2.2),HAS("g-again",label="Still Point Gallery"),SH("gallery-tab-again",.2),w.T("logo3",id="bar-title",wait=2,settle=1.5,**Q)]
    if "c" in parts:
        a+=[tab("Gallery",settle=2.5),{"do":"until","label":"Held Up to the Window","type":"button","name":"pic","max":8,"from":.7,"to":.35,"shot":False},w.T("pict",label="Held Up to the Window",type="button",wait=3,settle=3,**Q),SH("picture"),w.T("note",id="viewer-about",wait=2,settle=1.5,**Q),SH("picture-note"),w.T("more",label="More",wait=2,settle=1.5,**Q),SH("picture-more"),w.XY(.5,.3,"off",settle=1.2,**Q)]
        a+=[w.T("n1",has="Next picture, 4",wait=2,settle=1.5,**Q),w.T("n2",has="Next picture, 5",wait=2,settle=2.2,**Q),SH("picture-wide"),w.T("vc",id="viewer-close",wait=3,settle=1.5,**Q)]
    if "d" in parts:
        a+=w.newmenu(w.OPENP("2a","feel",**Q))+[SH("essay",3),HAS("r-contents",label="Contents",type="button"),HAS("r-list",id="contents-list")]
        COL={"do":"drag","x1":.14,"x2":.14,"y1":.8,"y2":.25,"seconds":.4,"hold":.05,"name":"col","settle":1.0,"shot":False}
        if pad: a+=[SH("contents",.5),COL,COL,SH("contents-foot"),w.B("Close","cc",wait=2,settle=1.8,**Q),SH("essay-wide"),DOWN,DOWN,DOWN,SH("essay-wide-down"),w.NUDGE("nn",**Q),w.B("Contents","co",wait=3,settle=1.8,**Q),SH("essay-down")]
        else: a+=[DOWN,DOWN,DOWN,SH("essay-down"),w.NUDGE("nn",**Q),SH("essay-up"),w.B("Contents","co",wait=3,settle=1.8,**Q),SH("contents"),END("q",3),SH("contents-foot"),w.B("Close","cc",wait=3,settle=1.6,**Q)]
        a+=[w.NUDGE("nn",**Q),MENU(),SH("menu-essay"),HAS("m-top",id="menu-top"),HAS("m-contents",id="menu-contents"),w.B("Close","mc",wait=3,settle=1.5,**Q),w.END("q",45,settle=2,shot=False),SH("essay-foot"),w.ROOT,tab("Home"),SH("home-after")]
    if "e" in parts:
        a+=[w.ROOT,tab("Home"),MENU(),SH("menu"),END("q",2),SH("menu-foot"),w.T("mm",id="menu-more",wait=2,settle=1.5,**Q),SH("menu-all"),END("q",5),SH("menu-all-foot"),w.B("Close","mc",wait=3,settle=1.5,**Q)]
        a+=[MENU(),w.T("map",id="menu-map",wait=2,settle=1.6,**Q),SH("menu-map"),w.B("Close","mc",wait=3,settle=1.5,**Q)]
        a+=[w.B("Search","s",wait=3,settle=2.4,**Q),SH("search"),w.TYPE("octopus","ty",settle=2,**Q),SH("search-typed"),w.TYPE("\n","ent",settle=2,**Q),SH("search-results"),END("q",3),SH("search-foot"),w.ROOT]
        a+=[tab("Home"),MENU(),w.T("st",id="menu-settings",wait=2,settle=2,**Q),SH("settings"),END("q",2),SH("settings-foot"),w.ROOT]
        a+=[tab("Gallery",settle=2.5),MENU(),SH("menu-gallery"),w.B("Close","mc",wait=3,settle=1.5,**Q),w.ROOT]
    return a
up=lambda **k: {"pro":walk(False,False,False,True,**k),"ipad":walk(True,True,False,**k),"mini":walk(True,True,False,**k),"duo":[DUO(180)]+walk(True,False,False,**k)}
side=lambda **k: {"pro":[ROT("left")]+walk(True,False,True,True,**k),"ipad":[ROT("left")]+walk(True,True,True,**k),"mini":[ROT("left")]+walk(True,True,True,**k),"duo":[DUO(180),ROT("left")]+walk(True,False,True,**k)}
P["up"]=[up(parts="abc"),up(parts="de")]
P["side"]=[side(parts="abc"),side(parts="de")]
def gaps(wide,phone=False):
    """What the first two runs left: the story under the gallery, a wide picture, the Home tab pressed again three times."""
    DOWN=w.DOWN("d",**Q); UPHOME={"do":"dragel","id":"band-4","dy":-.35,"name":"homelist","settle":1.2,"shot":False}
    a=[w.FRESH,w.LAUNCH("open",settle=6,shot=False),tab("Gallery",settle=3.5),w.T("story",label="About Still Point",type="button",wait=2,settle=1.8,**Q),SH("gallery-story"),w.T("story2",label="About Still Point",type="button",wait=2,settle=1.6,**Q)]
    a+=[{"do":"until","label":"Held Up to the Window","type":"button","name":"pic","max":8,"from":.7,"to":.35,"shot":False},w.T("pict",label="Held Up to the Window",type="button",wait=3,settle=3,**Q),w.T("n1",has="Next picture, 4",wait=2,settle=1.5,**Q),w.T("n2",has="Next picture, 5",wait=2,settle=2.2,**Q),SH("picture-wide"),w.T("vc",id="viewer-close",wait=3,settle=1.5,**Q),tab("Home")]
    for i in "123": a+=([UPHOME] if wide else [DOWN])+[HAS("h%s-down"%i,id="band-1"),tab("Home",settle=2.2),HAS("h%s-again"%i,id="band-1")]
    a+=w.newmenu(w.OPENP("2a","feel",**Q))+[DOWN]*6+[SH("essay-figure"),w.ROOT,tab("Home")]
    if phone: a+=[w.T("x",id="intro-close",wait=3,settle=1.5,**Q),SH("closed-upright"),ROT("left"),SH("closed-turned",2),HAS("turned-intro",has="Getting to know"),HAS("turned-x",id="intro-close"),ROT("portrait"),SH("closed-back",2),HAS("back-intro",has="Getting to know")]
    return a
def turnedhome(phone=False):
    """On its side: the Home tab pressed again three times, and a card chosen with a finger clear of the tab bar."""
    b="band-2" if phone else "band-4"
    a=[w.FRESH,w.LAUNCH("open",settle=6,shot=False)]
    for i in "123": a+=[{"do":"dragel","id":b,"dy":-.25,"name":"homelist","settle":1.5,"shot":False},SH("home-down") if i=="1" else w.WAIT(.1),HAS("h%s-down"%i,id=b),tab("Home",settle=2.2),HAS("h%s-again"%i,id=b)]
    return a+[w.T("bt",id="band-2",wait=2,settle=2.5,**Q),SH("home-card"),HAS("h-intro-card",has="Getting to know"),HAS("h-read-card",id="open-card-read"),w.T("logo",id="bar-title",wait=3,settle=2,**Q),SH("home-logo"),HAS("h-intro-logo",has="Getting to know")]
P["gaps"]=[{"pro":[ROT("left")]+turnedhome(True),"ipad":[ROT("left")]+turnedhome(),"mini":[ROT("left")]+turnedhome(),"duo":[DUO(180),ROT("left")]+turnedhome()},{"pro":gaps(False,True),"ipad":gaps(True),"mini":gaps(True),"duo":[DUO(180)]+gaps(True)}]
FILM=lambda n: [{"do":"film","name":n,"settle":.5,"shot":False}]
CUT=[{"do":"cut","name":"cut","settle":.5,"shot":False}]
first=lambda n: [w.FRESH]+FILM(n)+[w.LAUNCH("open",settle=9,shot=False)]+CUT+[SH("home")]   # does Home draw its slices from the top down as it first shows?
P["film"]=[{"pro":first("film-pro"),"ipad":first("film-ipad"),"mini":first("film-mini")}]
def figure(pad=False):   # the first diagrams of the essay, with Contents closed
    DOWN=w.DOWN("d",**Q)
    a=[w.FRESH,w.LAUNCH("open",settle=6,shot=False)]+w.newmenu(w.OPENP("2a","feel",**Q))
    if pad: a+=[w.B("Close","cc",wait=3,settle=1.8,**Q)]
    return a+[DOWN]*(5 if pad else 4)+[SH("figure-a"),DOWN,SH("figure-b"),DOWN,SH("figure-c"),DOWN,SH("figure-d"),DOWN,SH("figure-e")]
P["figure"]=[{"pro":[ROT("left")]+figure(),"mini":[ROT("left")]+figure(True)}]
RP=[ROT("portrait")]   # the simulators keep the turn of the round before
P["last"]=[{"pro":RP+gaps(False,True),"ipad":RP+gaps(True),"mini":RP+gaps(True),"duo":[DUO(180)]+RP+gaps(True)},
 {"pro":RP+first("film-pro"),"ipad":RP+first("film-ipad"),"mini":RP+first("film-mini"),"duo":[]},
 {"pro":[ROT("left")]+figure(),"ipad":[],"mini":[ROT("left")]+figure(True),"duo":[]}]
P["end"]=[{"end":[]}]
if __name__=="__main__": write(P[sys.argv[1]],sys.argv[2])
