"""The walk of brief 3. python3 walk4.py PLAN OUTDIR"""
import json,sys,os; sys.path.insert(0,__file__.rpartition('/')[0] or '.')
import layouts; from layouts import *; from walk2 import S,WAIT,HOME,ROT,REST,size
NAMES["1"]="stillpoint"
LAUNCH=lambda n="launch",*a,**k: dict({"do":"launch","name":n,"args":list(a),"settle":2.5},**k)
DOWN=lambda n,**k: dict({"do":"drag","y1":0.72,"y2":0.3,"seconds":0.5,"hold":0.05,"name":n,"settle":0.9},**k)
UP=lambda n,**k: dict({"do":"drag","y1":0.35,"y2":0.77,"seconds":0.5,"hold":0.05,"name":n,"settle":0.9},**k)
NUDGE=lambda n,**k: dict({"do":"drag","y1":0.45,"y2":0.56,"seconds":0.4,"hold":0.05,"name":n,"settle":1.0},**k)   # a small scroll up
BACK=lambda n,**k: dict({"do":"back","name":n,"settle":1.6},**k)
CLOCK=lambda n,**k: dict({"do":"tapxy","x":0.13,"y":0.012,"name":n,"settle":1.6},**k)
TYPE=lambda t,n,**k: dict({"do":"type","text":t,"name":n,"settle":1.3},**k)
XY=lambda x,y,n,**k: dict({"do":"tapxy","x":x,"y":y,"name":n,"settle":1.0},**k)
HAS=lambda n,**k: dict({"do":"exists","name":n,"wait":0.8,"shot":False,"settle":0},**k)
HOST=lambda what,to,**k: dict({"do":"host","what":what,"to":to,"name":what+"-"+to,"settle":1.5,"shot":False},**k)
SB=lambda s: dict(s,**{"in":"springboard"})
def SEE(i,**k): return dict({"do":"until","id":"tile-"+i,"from":0.62,"to":0.4,"max":14,"name":"menu-to-"+i,"shot":False,"settle":0.3},**k)
def OPENP(i,n=None,**k):
    n=n or NAMES[i]
    return [ROOT,B("Menu","menu",shot=False,settle=1.0),SEE(i),T(n+"-open",id="tile-"+i,settle=2.5,need=True,group=n,hit=True,**k)]
def IN(n,steps): return grp(n,steps)
def EXP(has,n,**k): return [ROOT,tab("Experiments","e",shot=False),T(n+"-open",has=has,type="button",settle=2,need=True,group=n,**k)]
END=lambda n,t=40,**k: dict({"do":"fling","times":t,"name":n,"settle":2},**k)
def lastscreens(i,x="",up=2):
    n=NAMES[i]+"-end"+x; return OPENP(i,n)+IN(n,[END(n),W(n+"-up",max=up,**{"from":0.3,"to":0.72})])
TWELVE=["1","2a","2b","3","4","5","6a","6b","7","8","9","10"]
MIRROR=lambda: EXP("The Mirror Search","x1")+IN("x1",[T("x1-begun",label="Begin")]+[B("Continue","x1-c%d"%i,shot=(i in(1,4,8)),settle=1.2,wait=30) for i in range(9)]+[T("x1-field",has="One line",type="field",wait=8,settle=1.5),TYPE("a small hum behind the words","x1-typed"),T("x1-filed",label="File it",type="button",settle=2),W("x1-after",max=6)])
X5=lambda: EXP("Where the Light Begins","x5")+IN("x5",[{"do":"until","label":"Crow","name":"x5-column"},{"do":"dragel","label":"Crow","ox":-71,"oy":18,"dy":0.12,"name":"x5-line","settle":1.5},{"do":"dragel","has":"minds go?","dy":-0.2,"name":"x5-marker","settle":1.5},W("x5-rest",max=5)])
P={}
# 1. the fresh blind half hour
def blind():
    a=[LAUNCH("first-open"),S("first-open-later",settle=0.5),W("home",max=4),ROOT,tab("Home","home-top"),T("card",id="band-4",wait=2,settle=1.8),T("card-read",id="open-card-read",wait=2,settle=2.5)]+[W("read-law-or-likely",max=9),NUDGE("read-bar-back"),B("Contents","read-contents",settle=1.5),DOWN("read-contents-lower",y1=0.7,y2=0.45),B("Close","read-contents-shut",wait=2),B("Share","read-share",settle=1.5),XY(0.5,0.85,"read-share-shut"),B("Menu","read-menu",settle=1.5),W("read-menu",max=3),T("read-top",id="menu-top",wait=1,settle=2),CLOCK("read-clock"),BACK("read-swiped-back")]
    a+=[ROOT,tab("Latest"),W("latest",max=3),tab("Gallery"),W("gallery",max=2),tab("Experiments"),W("experiments",max=3),B("Menu","menu-open",settle=1.5),W("menu",max=4),B("Full site map","site-map",settle=1.5,wait=3),W("site-map",max=3),ROOT,B("Menu","m",shot=False),T("settings",id="menu-settings",settle=1.5),W("settings",max=3),ROOT]
    b=[ROOT,B("Search","search",settle=1.5),TYPE("th","search-th"),TYPE("ermostat","search-thermostat"),{"do":"clear","n":12,"name":"search-cleared","settle":1.2},TYPE("shirt\n","search-shirt",settle=1.5),W("search-shirt",max=2),T("search-open",id="search-row",settle=3),BACK("search-back"),{"do":"clear","n":8,"name":"c","shot":False},ROOT,B("Search","search-2",shot=False,settle=1.2),TYPE("zzqx\n","search-nothing"),ROOT]
    b+=[tab("Gallery","g",shot=False),T("g-about",has="About Still Point",wait=2,settle=2),T("g-about-shut",has="About Still Point",wait=2,settle=1.5),T("pic",id="gallery-today",wait=3,settle=2.5),T("pic-note",id="viewer-about",wait=1.5,settle=1.5),DOWN("pic-note-lower"),{"do":"drag","x1":0.85,"y1":0.35,"x2":0.15,"y2":0.35,"hold":0,"seconds":0.2,"name":"pic-next","settle":2},{"do":"pinch","scale":2.5,"name":"pic-pinched","settle":1.5},{"do":"pinch","scale":0.3,"name":"pic-back","settle":1.5},B("More","pic-more",settle=1.2),XY(0.5,0.12,"pic-more-shut"),ROT("left","pic-left"),ROT("portrait","pic-upright"),T("pic-close",id="viewer-close",wait=2)]
    b+=OPENP("10")+IN("camera",[W("camera",max=30)])+HOME("home-after-end")
    c=MIRROR()+X5()+EXP("Human or Machine","x2")+IN("x2",[T("x2-choice",label="Human",type="button"),T("x2-reveal",has="Reveal",type="button",settle=2),W("x2-after",max=5)])+EXP("Grammar Trap","x3")+IN("x3",[W("x3",max=7)])+EXP("Stitched Movie","x4")+IN("x4",[W("x4",max=6)])
    d=[ROOT]+OPENP("6b")+IN("attention",[W("attention",max=16),ROT("left","attention-left"),DOWN("attention-left-2"),B("Contents","attention-left-contents",settle=1.5),ROT("portrait","attention-upright"),B("Close","shut",wait=1,shot=False)])
    d+=[ROOT,ROT("left","home-left"),tab("Latest","latest-left"),tab("Gallery","gallery-left"),tab("Experiments","experiments-left"),B("Menu","menu-left",settle=1.5),ROT("portrait","menu-upright"),LAUNCH("off","-uiTestingOffline")]+HOME("off-home")+[tab("Gallery","off-gallery")]+OPENP("8","off-essay")+[LAUNCH("on")]
    return [{"all":a},{"all":b},{"all":c},{"all":d}]
P["blind"]=blind()
import re
D=lambda x: dict(x,dump=True)
SL=lambda n,**k: dict({"do":"slide","name":n,"settle":1.6},**k)
def pre(p,steps): return [dict(s,name=p+s["name"]) if s.get("shot",True) and not s["name"].startswith(p) else s for s in steps]
SIZE=lambda to: [HOST("textsize",to)]
AX5=SIZE("accessibility-extra-extra-extra-large"); NORMAL=SIZE("large")
# 2. the eleven steps of the review notes
def review():
    r1=[LAUNCH("r1-first-open"),LAUNCH("r1-airplane","-uiTestingOffline")]+OPENP("2b","r1-essay")+IN("r1-essay",[W("r1-essay",max=4)])+EXP("The Mirror Search","r1-exp")+IN("r1-exp",[T("r1-exp-begun",label="Begin",settle=1.5)])+[ROOT,tab("Home","h",shot=False),B("Search","r1-search",settle=1.5),TYPE("memory\n","r1-search-typed"),T("r1-search-open",id="search-row",settle=3),ROOT,ROOT,tab("Gallery","r1-gallery")]
    r2=[LAUNCH("r2-open"),T("r2-band",id="band-4",wait=3,settle=1.8),dict(S("r2-card"),dump=True),XY(0.5,0.45,"r2-card-tapped",settle=2.5),HAS("r2-in-reader",id="reader-home"),T("r2-logo",id="reader-home",wait=3,settle=1.8),HAS("r2-card-shut",id="open-card-line")]
    r3=OPENP("2b","r3-law")+IN("r3-law",[D(S("r3-law-top")),DOWN("r3-down-1"),DOWN("r3-down-2"),HAS("r3-bar-while-down",id="reader-home"),NUDGE("r3-up"),HAS("r3-bar-after-up",id="reader-home"),B("Contents","r3-contents",settle=1.5,wait=3),D(S("r3-contents-list")),B("Close","r3-contents-shut",wait=2),BACK("r3-edge-swipe"),HAS("r3-gone",id="reader-home")])
    r4=OPENP("2b","r4")+IN("r4",[B("Share","r4-share",settle=1.5),D(S("r4-share-menu",settle=0.2)),B("Copy link","r4-copied",settle=0.6),T("r4-shut",id="share-close",wait=2),B("Share","r4-share-again",settle=1.5,shot=False),B("More options","r4-more",settle=3),{"do":"unshare","name":"away"}])+OPENP("2b","r4b")+IN("r4b",[END("r4-end"),{"do":"until","has":"Share this article","dir":"down","name":"r4-end-share","max":10,"from":0.35,"to":0.6},T("r4-end-share-menu",has="Share this article",wait=2,settle=1.5),D(S("r4-end-menu",settle=0.2)),T("r4-end-shut",id="share-close",wait=2)])
    r5=[ROOT,tab("Home","h",shot=False),B("Menu","r5-menu",settle=1.5),D(S("r5-menu-list",settle=0.2)),W("r5-menu",max=3),D(S("r5-menu-foot",settle=0.2)),B("Full site map","r5-map",settle=1.5),D(S("r5-map-list",settle=0.2))]
    r6=[ROOT,B("Menu","m",shot=False),T("r6-settings",id="menu-settings",settle=1.5),D(S("r6-settings-list",settle=0.2)),T("r6-size-120",id="size-120",wait=2),T("r6-size-100",id="size-100",wait=2),W("r6-settings",max=3),HAS("r6-send",has="Send a message"),D(S("r6-settings-foot",settle=0.2)),T("r6-privacy",has="Privacy policy",settle=3),BACK("r6-privacy-back"),ROOT]
    r7=[tab("Home","r7-home"),B("Search","r7-search",settle=1.5),TYPE("thermostat","r7-typed"),D(S("r7-list")),T("r7-open",id="search-row",settle=3.5),ROOT,ROOT]
    r8=[tab("Gallery","r8-gallery",settle=2.5),T("r8-about",has="About Still Point",wait=2,settle=2),T("r8-about-shut",has="About Still Point",wait=2,settle=1.5),{"do":"until","label":"Nothing Was Poured Here","type":"button","name":"r8-found","max":60,"from":0.72,"to":0.4,"shot":False},T("r8-picture",label="Nothing Was Poured Here",type="button",settle=3),D(S("r8-picture-labels",settle=0.2)),T("r8-note",id="viewer-about",wait=2,settle=1.5),D(S("r8-note-labels",settle=0.2)),B("More","r8-more",settle=1.2),B("Copy link","r8-copied",settle=0.8),B("More","r8-more-2",settle=1.2,shot=False),B("Save to Photos","r8-save",settle=2.5),SB(D(S("r8-permission"))),SB(T("r8-allowed",has="Allow",type="button",wait=3,settle=2)),S("r8-saved"),B("More","r8-more-3",settle=1.2,shot=False),B("Share","r8-share",settle=3),{"do":"unshare","name":"away"},ROOT]
    r9=EXP("Where the Light Begins","r9")+IN("r9",[{"do":"until","label":"Crow","name":"r9-column"},{"do":"dragel","label":"Crow","ox":-71,"oy":18,"dy":0.12,"name":"r9-line","settle":1.5},{"do":"dragel","has":"minds go?","dy":-0.2,"name":"r9-marker","settle":1.5},D(S("r9-after"))])
    hold={"do":"pressxy","x":0.5,"y":0.62,"seconds":2.2,"name":"r10-held","settle":1.5}
    r10=[ROOT,{"do":"home","name":"r10-home","settle":2},SB(D(hold)),SB(T("r10-edit",label="Edit",type="button",wait=3,settle=1.5)),SB(D(S("r10-edit-menu",settle=0.3))),SB(T("r10-add",label="Add Widget",type="button",wait=3,settle=3)),SB(D(S("r10-gallery",settle=0.3))),SB(T("r10-field",type="search",wait=4,settle=1.5)),SB(TYPE("Artificial","r10-typed",settle=2.5)),SB(D(S("r10-found",settle=0.3))),SB(T("r10-ours",has="Artificial Minds",wait=4,settle=3)),SB(D(S("r10-small",settle=1))),SB({"do":"drag","x1":0.8,"y1":0.5,"x2":0.2,"y2":0.5,"seconds":0.25,"hold":0,"name":"r10-medium","settle":2}),SB({"do":"drag","x1":0.8,"y1":0.5,"x2":0.2,"y2":0.5,"seconds":0.25,"hold":0,"name":"r10-large","settle":2}),SB(T("r10-placed",has="Add Widget",type="button",wait=3,settle=3)),SB(T("r10-done",label="Done",type="button",wait=3,settle=2)),SB(D(S("r10-on-screen",settle=1)))]
    r11=[{"do":"home","name":"r11-home","settle":2},SB({"do":"drag","x1":0.5,"y1":0.4,"x2":0.5,"y2":0.75,"seconds":0.3,"hold":0,"name":"r11-pulled","settle":2}),SB(D(S("r11-search-screen",settle=0.3))),dict(TYPE("Aldous Finch","r11-typed",settle=4),**{"in":"spotlight"}),dict(D(S("r11-results",settle=3)),**{"in":"spotlight"}),SB(D(S("r11-results-board",settle=0.3))),dict(T("r11-open",has="Aldous Finch",type="",wait=3,settle=5),**{"in":"spotlight"})]
    return [{"all":r1+r2+r3},{"all":r4+r5+r6},{"all":r7+r8+r9},{"all":r10+r11}]
P["review"]=review()
# 3. the night's changes on one layout; x is the layout's mark
def shell(x):
    s=[ROOT,tab("Home","home"+x),T("card"+x,id="band-6",wait=3,settle=1.8),D(S("card-labels"+x,settle=0.2)),T("logo-tabs"+x,id="bar-title",settle=1.5,wait=2)]
    s+=[B("Menu","menu"+x,settle=1.5),D(S("menu-labels"+x,settle=0.2)),SL("menu-slid"+x,id="tile-2b",dx=60),SL("menu-rested"+x,id="tile-2b",rest=0.4,dx=5,dy=-60),HAS("menu-still"+x,id="menu-settings"),B("Close","menu-shut"+x,wait=2,shot=False)]
    s+=[ROOT,B("Search","search"+x,settle=1.5),TYPE("memory","search-typed"+x),D(S("search-labels"+x,settle=0.2)),SL("search-slid"+x,id="search-row",dx=60),SL("search-rested"+x,id="search-row",rest=0.4,dx=5,dy=-60),{"do":"until","id":"search-more","name":"search-more"+x,"max":12,"from":0.55,"to":0.3},T("search-more-shown"+x,id="search-more",wait=1,settle=1.2),T("search-open"+x,id="search-row",settle=3),BACK("search-back"+x),ROOT]
    s+=[ROOT,tab("Gallery","gallery"+x,settle=2),T("viewer"+x,id="gallery-today",wait=3,settle=2.5),D(S("viewer-labels"+x,settle=0.2)),T("viewer-note"+x,id="viewer-about",wait=1.5,settle=1.5),DOWN("viewer-note-lower"+x),T("viewer-shut"+x,id="viewer-close",wait=2)]
    return s
def reader(x,i="6b"):
    g="rd"+x
    return OPENP(i,g)+IN(g,[D(S("reader-labels"+x,settle=0.2)),DOWN("down-1"+x),DOWN("down-2"+x),HAS("bar-down"+x,id="reader-home"),NUDGE("up"+x),HAS("bar-up"+x,id="reader-home"),B("Contents","contents"+x,settle=1.5,wait=3),D(S("contents-labels"+x,settle=0.2)),SL("contents-slid"+x,has="contents",id="contents-ch2",dx=60) if False else S("contents-again"+x,settle=0.1),
      dict(DOWN("contents-down"+x),y1=0.7,y2=0.5),B("Close","contents-shut"+x,wait=2),DOWN("after-sheet"+x),HAS("bar-after-sheet"+x,id="reader-home"),NUDGE("up-2"+x),
      B("Share","share"+x,settle=1.5,wait=3),D(S("share-labels"+x,settle=0.2)),BACK("share-edge"+x),HAS("still-reading"+x,id="reader-home"),DOWN("after-share"+x),NUDGE("up-3"+x),B("Menu","reader-menu"+x,settle=1.5,wait=3),D(S("reader-menu-labels"+x,settle=0.2)),T("to-top"+x,id="menu-top",wait=2,settle=2),HAS("bar-top"+x,id="reader-home"),
      DOWN("d"+x,shot=False),DOWN("before-clock"+x),CLOCK("clock"+x,settle=2),HAS("bar-clock"+x,id="reader-home"),BACK("swiped-home"+x),HAS("left"+x,id="reader-home")])
def ends12(x="",up=1): return sum([lastscreens(i,x,up) for i in TWELVE],[])
UPR=ROT("portrait","upright"); SIDE=lambda x: ROT("left","turned"+x)
def night_a():   # iPhone Duo folded, then open, with the iPad mini beside it
    d1=[LAUNCH("open-folded")]+shell("-fold")+reader("-fold"); d2=[ROOT]+fold(180,"opened")+shell("-open")+reader("-open")
    m1=[LAUNCH("open-mini")]+shell("-mini")+reader("-mini"); m2=ends12("-mini")
    return [{"duo":d1,"mini":m1},{"duo":d2,"mini":m2},{"duo":ends12("-open"),"mini":[ROOT,SIDE("-mini")]+shell("-miniside")+reader("-miniside")+[ROOT,UPR]}]
def night_b():   # iPad Pro and iPhone 17 Pro on their side
    a=[LAUNCH("open"),SIDE("")]+shell("-side")+reader("-side"); b=[ROOT]+ends12("-side")+[ROOT,UPR]
    return [{"all":a},{"all":b}]
def night_c():   # the largest text, then Reduce Motion
    a=[LAUNCH("open")]+AX5+[ROOT]+shell("-ax5")+reader("-ax5")
    b=NORMAL+[HOST("motion","reduced"),LAUNCH("calm-open"),S("calm-home",settle=1),S("calm-home-2",settle=1.5),T("calm-card",id="band-4",wait=3,settle=0.1,burst=6,gap=0.1),T("calm-card-2",id="band-6",wait=3,settle=0.1,burst=6,gap=0.1)]+shell("-calm")+reader("-calm")
    return [{"all":a},{"all":b},{"all":AX5+ends12("-ax5")}]
def keys(x=""):   # is it the keyboard's room that stays behind on an iPad turned on its side?
    look=lambda n: [ROOT,B("Menu",n+"-menu",settle=1.6),B("Close","s",wait=2,shot=False)]
    typed=lambda n: [ROOT,B("Search",n+"-search",settle=1.6),{"do":"tap","id":"search-field","name":n+"-field","settle":1.5},TYPE("mem",n+"-typed"),ROOT]
    a=[LAUNCH("k1-never-typed"),ROT("left","k1-left")]+look("k1-left")+[ROT("portrait","k1-up")]+look("k1-up")
    a+=[LAUNCH("k2")]+typed("k2-up")+look("k2-up")+[ROT("left","k2-left")]+look("k2-left")+[ROOT,B("Search","k2-left-search",settle=1.6)]
    a+=[LAUNCH("k3-on-its-side",settle=3)]+look("k3")+typed("k3")+look("k3-after")+OPENP("6b","k3-read")+[S("k3-read-later"),ROOT,ROT("portrait","k3-up")]+look("k3-up")
    return a
def catwide(n="cat"): return OPENP("4",n)+IN(n,[B("Contents",n+"-list",settle=1.5,wait=2),T(n+"-jump",id="contents-humanizers",wait=2,settle=2.5),{"do":"until","has":"Next move","type":"button","name":n+"-found","max":30,"from":0.75,"to":0.35},S(n+"-whole",settle=1),T(n+"-next",has="Next move",type="button",wait=1,settle=2),T(n+"-all",has="Show all moves",type="button",wait=1,settle=2)])
GO=lambda n,x1,x2,y=0.5,**k: dict({"do":"drag","x1":x1,"y1":y,"x2":x2,"y2":y,"seconds":0.4,"hold":0.05,"name":n,"settle":1.5},**k)
def zoom(): return [ROOT,tab("Gallery","g",shot=False),T("z-open",id="gallery-today",wait=3,settle=2.5),XY(0.5,0.4,"z-double",double=True,settle=1.5),XY(0.5,0.4,"z-double-back",double=True,settle=1.5)]+[{"do":"pinch","scale":3,"name":"z-pinch","settle":1.2},{"do":"pinch","scale":4,"name":"z-pinch-again","settle":1.2},T("z-shut",id="viewer-close",wait=2)]
def third(x=""):   # a picture with a note, saving with Allow, the marker, and a wide table beside the edge swipe
    r8=[LAUNCH("third"),ROOT,tab("Gallery","r8c-gallery",settle=2),T("r8c-today",id="gallery-today",wait=3,settle=3),T("r8c-next",has="Picture 88",type="button",wait=3,settle=2.5),T("r8c-note",id="viewer-about",wait=2,settle=1.5),B("More","r8c-more",settle=1.2),B("Save to Photos","r8c-save",settle=2.5),SB(T("r8c-allowed",id="kTCCServicePhotosAdd-allow-button",type="button",wait=3,settle=0.6)),S("r8c-saved",settle=0.1),S("r8c-saved-later",settle=2),T("r8c-close",id="viewer-close",wait=2,settle=2)]
    r9=EXP("Where the Light Begins","r9c")+IN("r9c",[{"do":"until","label":"Crow","name":"r9c-column"},{"do":"dragel","label":"Crow","ox":-71,"oy":18,"dy":0.12,"name":"r9c-line","settle":1.5},{"do":"dragel","has":"Marker for artificial","type":"slider","dy":-0.2,"name":"r9c-marker","settle":1.5},D(S("r9c-after",settle=0.3))])
    wide=OPENP("8","wide")+IN("wide",[B("Contents","wide-contents",settle=1.5,wait=3,shot=False),{"do":"until","id":"contents-appx-a","name":"wide-row","max":8,"from":0.7,"to":0.4,"shot":False},T("wide-table",id="contents-appx-a",wait=2,settle=2.5),DOWN("wide-lower"),GO("wide-1",0.85,0.25),GO("wide-2",0.2,0.75),HAS("wide-still",id="reader-home"),NUDGE("wide-n"),HAS("wide-still-2",id="reader-home"),GO("wide-3",0.85,0.25),GO("wide-from-edge",0.045,0.75),HAS("wide-left",id="reader-home")])
    return r8+r9+wide
def pins(x): return OPENP("6a","pins"+x)+IN("pins"+x,[W("pins"+x,max=26)])
P["night_a"]=night_a(); P["night_b"]=night_b()
nc=night_c()
P["night_c"]=[{"duo":nc[0]["all"],"mini":nc[0]["all"],"max":[LAUNCH("open")]+third()+size(135)+pins("-135")},{"duo":nc[1]["all"],"mini":nc[1]["all"],"max":AX5+[ROOT]+shell("-ax5")+reader("-ax5")},{"duo":nc[2]["all"]+NORMAL+[ROOT]+fold(180,"opened")+catwide("cat-open"),"mini":nc[2]["all"]+NORMAL+pins("-mini"),"max":ends12("-ax5")}]

# 4. the eleven leftovers of the second walk
from walk2 import mark,timeline
def glance(): return [ROOT,B("Search","l1-search",settle=1.2,shot=False),{"do":"clear","n":14,"name":"c","shot":False},TYPE("octopus","l1-typed"),T("l1-result",id="search-row",settle=2.5),BACK("l1-back"),ROOT]+OPENP("2b","l1-menu")
def catmouse(): return OPENP("4","l5")+IN("l5",[B("Contents","l5-contents",settle=1.5,shot=False),T("l5-jump",id="contents-humanizers",wait=3,settle=2.5),W("l5-cat",max=12)])
def moving(i,g,n=9): return OPENP(i,g)+IN(g,[END(g+"-end",22,settle=0.2),S(g+"-end-rested",settle=2.5)]+sum([[dict(UP(g+"-up-%d"%k,settle=0.1,seconds=0.3)),S(g+"-up-%d-rested"%k,settle=2.2)] for k in range(1,n)],[]))
def canonback(): return OPENP("7","l7a")+IN("l7a",[W("l7-canon-top",max=2),END("l7-canon-end",45),WAIT(20)])+[ROOT]+OPENP("7","l7")+IN("l7",[S("l7-canon-return",settle=1),UP("l7-canon-return-up"),UP("l7-canon-return-up2")])
def pinch(): return [ROOT,tab("Gallery","g",shot=False),T("p-open",id="gallery-today",wait=3,settle=2.5)]+sum([[{"do":"pinch","scale":2.5,"name":"p-in-%d"%i,"settle":1.5},{"do":"pinch","scale":0.3,"name":"p-back-%d"%i,"settle":1.5}] for i in (1,2)],[])+[ROOT]
def turn(): return [ROOT,tab("Gallery","g",shot=False)]+[DOWN("l11-%d"%i,shot=i==3) for i in range(1,4)]+[ROT("left","l11-left"),ROT("portrait","l11-upright")]
def left():
    r1={"pro":[LAUNCH("open")]+glance()+timeline("l2")+catmouse(),"ipad":[LAUNCH("open")]+glance()+timeline("l2")+catmouse()+pinch()+turn(),"se":[LAUNCH("open")]+glance()+timeline("l2")+OPENP("7","canon")+IN("canon",[W("canon",max=30)])}
    r2={"pro":canonback()+OPENP("6a","finch")+IN("finch",[W("finch",max=30)]),"ipad":mark()+moving("6b","l3att")+moving("6a","l3finch",7),"se":OPENP("6a","finch")+IN("finch",[W("finch",max=30)])}
    r3={"pro":[ROOT]+EXP("Stitched Movie","l4")+IN("l4",[{"do":"until","label":"Start the flicker","name":"l4-before"},DOWN("l4-before-lower"),{"do":"until","label":"Start the flicker","name":"l4-again","dir":"down"},T("l4-started",label="Start the flicker",wait=2,settle=3),DOWN("l4-after-lower")]),
        "ipad":size(135)+OPENP("7","canon135")+IN("canon135",[W("canon-135",max=22)])+size(100)+AX5+[ROOT]+OPENP("7","canonax")+IN("canonax",[W("canon-ax5",max=3)])+NORMAL,"se":AX5+[ROOT]+OPENP("7","canonax")+IN("canonax",[W("canon-ax5",max=8)])+NORMAL}
    return [r1,r2,r3]
P["left"]=left()
SP=lambda s: dict(s,**{"in":"spotlight"})
CELL=lambda n,has: SP({"do":"tap","type":"cell","has":has,"name":n,"settle":5,"wait":3})
def again(se):   # the steps of the review notes that the first try didn't settle
    r1=[LAUNCH("r1-airplane-2","-uiTestingOffline",settle=3)]+EXP("The Mirror Search","r1x")+IN("r1x",[T("r1x-begun",label="Begin",settle=1.5),W("r1x",max=2)])+[ROOT,tab("Home","h",shot=False),B("Search","r1-search-2",settle=1.5),TYPE("memory","r1-search-typed-2"),T("r1-search-open-2",id="search-row",settle=3),ROOT]
    r2=[LAUNCH("r2-open-2"),ROOT,tab("Home","r2-home",settle=1.5),T("r2-band-2",id="band-4",wait=3,settle=1.8),XY(0.5,0.45,"r2-card-tapped-2",settle=2.5),HAS("r2-in-reader-2",id="reader-home"),T("r2-logo-2",id="reader-home",wait=3,settle=1.8),HAS("r2-card-shut-2",id="open-card-line")]
    r8=[tab("Gallery","r8-gallery-2",settle=2.5),{"do":"until","label":"The Brightest Place Was in Its Shadow","type":"button","name":"r8-found-2","max":6,"from":0.7,"to":0.4,"shot":False},T("r8-picture-2",label="The Brightest Place Was in Its Shadow",type="button",settle=3),T("r8-note-2",id="viewer-about",wait=2,settle=1.5),T("r8-note-shut",id="viewer-about",wait=2,settle=1),B("More","r8-more-4",settle=1.2),B("Save to Photos","r8-save-2",settle=2.5),SB(T("r8-allowed-2",id="kTCCServicePhotosAdd-allow-button",type="button",wait=3,settle=0.8)),S("r8-saved-2",settle=0.1),S("r8-saved-3",settle=2),D(S("r8-saved-labels",settle=0.2)),T("r8-close",id="viewer-close",wait=2,shot=False)]
    r9=EXP("Where the Light Begins","r9b")+IN("r9b",[{"do":"until","label":"Crow","name":"r9b-column"},D(S("r9b-labels",settle=0.2)),{"do":"dragel","label":"Crow","ox":-71,"oy":18,"dy":0.12,"name":"r9b-line","settle":1.5},{"do":"until","has":"Marker for artificial","name":"r9b-marker-found","max":4,"from":0.5,"to":0.35},{"do":"dragel","has":"Marker for artificial","dy":-0.2,"name":"r9b-marker","settle":1.5},D(S("r9b-after",settle=0.3))])
    pull=lambda n: SB({"do":"drag","x1":0.5,"y1":0.4,"x2":0.5,"y2":0.75,"seconds":0.3,"hold":0,"name":n,"settle":2})
    r11=[LAUNCH("r11-app","-uiTesting",settle=8),D(S("r11-trace",settle=1)),{"do":"home","name":"r11-home-2","settle":2},pull("r11-pulled-2"),SP(TYPE("Aldous Finch","r11-typed-2",settle=10)),SP({"do":"drag","x1":0.5,"y1":0.5,"x2":0.5,"y2":0.15,"seconds":0.5,"hold":0.05,"name":"r11-lower","settle":2}),SP({"do":"drag","x1":0.5,"y1":0.7,"x2":0.5,"y2":0.2,"seconds":0.5,"hold":0.05,"name":"r11-lower-2","settle":2}),SP(D(S("r11-lower-labels",settle=0.3))),CELL("r11-ours","Aldous Finch"),
         {"do":"home","name":"r11-home-3","settle":2},{"do":"home","name":"r11-home-4","settle":2},pull("r11-pulled-3"),SP({"do":"clear","n":14,"name":"c","shot":False}),SP(TYPE("Who Killed Aldous Finch","r11-full",settle=10)),SP(D(S("r11-full-labels",settle=0.3))),SP({"do":"drag","x1":0.5,"y1":0.5,"x2":0.5,"y2":0.15,"seconds":0.5,"hold":0.05,"name":"r11-full-lower","settle":2}),SP(D(S("r11-full-lower-labels",settle=0.3))),CELL("r11-full-ours","Who Killed")]
    return r1+r2+r8+r9+r11
def edge():   # the swipe back beside the sideways scrolls of a page
    return OPENP("7","edge")+IN("edge",[W("edge-canon",max=5)])
P["left"]=P["left"]+[{"pro":again(False),"se":again(True),"ipad":[ROOT]+shell("-pro13")+reader("-pro13")}]
# 5. the four newest changes, beside the site's own page in the simulator's Safari (the copy on this Mac)
ST=lambda s: dict(s,**{"in":"site"})
def fresh(x):   # the app
    a=[LAUNCH("open"+x),ROOT,tab("Home","home"+x,settle=2),D(S("home-labels"+x,settle=0.2)),{"do":"until","id":"continue-reading","name":"home-strip"+x,"max":3},B("Share","tab-share"+x,settle=1.5,wait=3),D(S("tab-share-labels"+x,settle=0.2)),T("tab-share-shut"+x,id="share-close",wait=2)]
    a+=[B("Menu","cards"+x,settle=2),D(S("cards-labels"+x,settle=0.2)),W("cards"+x,max=4),SL("cards-slid"+x,id="tile-2b",dx=60),SL("cards-rested"+x,id="tile-2b",rest=0.4,dx=5,dy=-60),HAS("cards-still"+x,id="menu-settings"),B("Close","s",wait=2,shot=False)]
    g="law"+x
    a+=OPENP("2b",g)+IN(g,[HAS("law-arrow"+x,id="reader-back"),B("Share","law-share"+x,settle=1.5,wait=3),D(S("law-share-labels"+x,settle=0.2)),B("Copy link","law-copied"+x,settle=0.5),XY(0.06,0.12,"law-share-outside"+x),HAS("law-still"+x,id="reader-home"),B("Share","law-share-2"+x,settle=1.5,wait=3,shot=False),B("More options","law-more"+x,settle=3),{"do":"unshare","name":"away"}])
    a+=OPENP("2b",g+"b")+IN(g+"b",[B("Menu","law-cards"+x,settle=1.5,wait=3),D(S("law-cards-labels"+x,settle=0.2)),B("Close","s",wait=2,shot=False),NUDGE("n",shot=False),B("Contents","law-contents"+x,settle=1.5,wait=3),B("Close","s2",wait=2,shot=False),END("law-end"+x,45),{"do":"until","label":"Continue reading","dir":"down","name":"law-continue"+x,"max":16,"from":0.35,"to":0.7},D(S("law-continue-labels"+x,settle=0.3)),W("law-continue"+x,max=5),{"do":"until","label":"Load more","name":"law-load"+x,"max":10,"from":0.6,"to":0.4},T("law-loaded"+x,label="Load more",wait=2,settle=2),W("law-loaded"+x,max=6),
      {"do":"until","label":"Continue reading","dir":"down","name":"law-continue-again"+x,"max":20,"from":0.3,"to":0.72},T("law-card"+x,has="Who Learns Faster",type="link",wait=2,settle=3.5),HAS("second-arrow"+x,id="reader-back"),D(S("second-labels"+x,settle=0.2)),DOWN("second-down"+x),NUDGE("second-up"+x),T("second-back"+x,id="reader-back",wait=3,settle=2.5),HAS("first-arrow"+x,id="reader-back"),BACK("edge-home"+x)])
    a+=[ROOT,tab("Home","home-after"+x,settle=2),{"do":"until","id":"continue-reading","name":"strip-after"+x,"max":3},ROOT,B("Search","s3",shot=False,settle=1.2),TYPE("octopus","arrow-typed"+x),T("arrow-from-search"+x,id="search-row",settle=3),HAS("arrow-search"+x,id="reader-back"),T("arrow-back"+x,id="reader-back",wait=3,settle=2),ROOT]
    return a
def twin(x,menu=False):    # the site at the same width; its menu stays open over a jump to #sources, so it goes last
    P2="artificial-minds-and-the-law/artificial-minds-and-the-law.html"
    a=[HOST("browse",P2),ST(D(S("site-law"+x,settle=5))),ST(T("site-share"+x,label="Share this article",type="",wait=8,settle=1.5)),ST(D(S("site-share-labels"+x,settle=0.2))),
       HOST("browse","index.html"),S("site-home"+x,settle=4),ST(DOWN("site-home-1"+x)),ST(DOWN("site-home-2"+x)),
       HOST("browse",P2+"#sources"),S("site-end"+x,settle=4),ST(END("site-foot"+x,25)),ST({"do":"until","label":"Continue reading","dir":"down","name":"site-continue"+x,"max":12,"from":0.35,"to":0.7}),ST(D(S("site-continue-labels"+x,settle=0.3))),ST(DOWN("site-continue-1"+x)),ST(DOWN("site-continue-2"+x)),
       ST({"do":"until","label":"Load more","name":"site-load"+x,"max":8,"from":0.6,"to":0.45}),ST(T("site-loaded"+x,label="Load more",type="button",wait=2,settle=2)),ST(DOWN("site-loaded-1"+x)),ST(DOWN("site-loaded-2"+x))]
    return a
def catopen(): return [LAUNCH("cat-start")]+fold(180,"opened")+OPENP("4","cat")+IN("cat",[B("Contents","cat-list",settle=1.5,wait=2,shot=False),T("cat-jump",id="contents-humanizers",wait=2,settle=2.5,shot=False),{"do":"until","has":"Next move","type":"button","name":"cat-found","max":30,"from":0.75,"to":0.35},UP("cat-whole-1"),UP("cat-whole-2"),T("cat-next",has="Next move",type="button",wait=1,settle=2),T("cat-all",has="Show all moves",type="button",wait=1,settle=2),UP("cat-all-up"),UP("cat-all-up2")])
P["twin"]=[{"pro":[LAUNCH("open")]+twin("")+[LAUNCH("open-2"),ROOT,tab("Gallery","g",shot=False),ROT("left","v-turned"),{"do":"drag","y1":0.6,"y2":0.3,"seconds":0.5,"hold":0.05,"name":"v-lower","settle":1},XY(0.5,0.35,"v-viewer-side",settle=2.5),ROT("portrait","v-up")],"se":[LAUNCH("open")]+twin(""),"ipad":[LAUNCH("open")]+twin("")}]
def appcards(): return [LAUNCH("open"),ROOT,tab("Home","h",shot=False),B("Menu","cards",settle=2),D(S("cards-labels",settle=0.2)),W("cards",max=4),SL("cards-slid",id="tile-2b",dx=60),SL("cards-rested",id="tile-2b",rest=0.4,dx=5,dy=-60),HAS("cards-still",id="menu-settings"),TYPE("toddler","cards-typed"),{"do":"clear","n":10,"name":"cards-cleared","settle":1},B("Full site map","cards-map",settle=1.5,wait=3),D(S("cards-map-labels",settle=0.2)),W("cards-map",max=3)]+OPENP("2b","law")+IN("law",[DOWN("law-down"),NUDGE("law-n",shot=False),B("Menu","law-cards",settle=1.5,wait=3),D(S("law-cards-labels",settle=0.2)),T("law-top",id="menu-top",wait=2,settle=2)])
P["cards"]=[{k:appcards()+v[1:]+(third() if k!="ipad" else []) for k,v in P["twin"][0].items()}]
P["newest"]=[{"all":fresh("")},{"all":twin("")}]
P["cat"]=[{"duo":catopen()}]
def panel(x,i="2b"):   # the share panel, the end of an article and the arrow on one layout
    g="pn"+x
    return OPENP(i,g)+IN(g,[B("Share","share"+x,settle=1.5,wait=3),D(S("share-labels"+x,settle=0.2)),DOWN("share-lower"+x),T("share-shut"+x,id="share-close",wait=2,settle=1.2),HAS("still"+x,id="reader-home"),B("Contents","contents"+x,settle=1.5,wait=3),B("Close","s",wait=2,shot=False),END("end"+x,45),{"do":"until","label":"Continue reading","dir":"down","name":"continue"+x,"max":14,"from":0.35,"to":0.7},DOWN("continue-1"+x),{"do":"until","label":"Load more","name":"load"+x,"max":8,"from":0.6,"to":0.42},T("loaded"+x,label="Load more",type="button",wait=2,settle=2),DOWN("loaded-1"+x),{"do":"until","has":"Who Learns Faster","type":"link","name":"card-found"+x,"dir":"down","max":8,"from":0.4,"to":0.6},T("card"+x,has="Who Learns Faster",type="link",wait=2,settle=3.5),HAS("arrow"+x,id="reader-back"),T("back"+x,id="reader-back",wait=3,settle=2.5)])
P["after"]=[{"se":[LAUNCH("open")]+AX5+[ROOT]+panel("-ax5"),"ipad":[LAUNCH("open")]+keys("")+[ROOT,SIDE("")]+panel("-side")+[ROOT,UPR],"duo":[LAUNCH("open")]+panel("-fold")+[ROOT]+fold(180,"opened")+panel("-open")}]
def sitecont():
    P2="artificial-minds-and-the-law/artificial-minds-and-the-law.html"
    return [LAUNCH("open"),HOST("browse",P2+"#cr-h"),S("site-first",settle=6),ST(D(S("site-continue",settle=0.5))),ST(NUDGE("site-continue-up")),ST({"do":"until","label":"Load more","name":"site-load","max":10,"from":0.6,"to":0.45}),ST(T("site-loaded",label="Load more",type="button",wait=2,settle=2)),ST(DOWN("site-loaded-1")),ST(DOWN("site-loaded-2")),ST(END("site-foot",6))]
P["after"]=[dict(P["after"][0],pro=sitecont()+glance()),{"se":sitecont()}]
P["glance"]=[{"pro":[LAUNCH("open")]+glance(),"duo":[LAUNCH("open")]+OPENP("2b","ld")+IN("ld",[END("ld-end",45),WAIT(3),{"do":"until","label":"Load more","name":"ld-found","max":8,"from":0.6,"to":0.45},WAIT(3),S("ld-still",settle=1),T("ld-tap",label="Load more",type="button",wait=2,settle=3),DOWN("ld-after"),WAIT(2),T("ld-tap-2",label="Load more",type="button",wait=2,settle=3),DOWN("ld-after-2")])}]
# the seams the brief names, and the app beside the site's newest pages
FILM=lambda n: {"do":"film","name":"still-"+n,"shot":False,"settle":0.5}
CUT={"do":"cut","name":"cut","shot":False,"settle":0.5}
def seams(x=""):
    a=[LAUNCH("old-pages"+x,"-uiTestingSiteDown",settle=4)]+OPENP("3","place"+x)+IN("place"+x,[DOWN("p%d"%i,shot=False,settle=0.5) for i in range(12)]+[S("place-left"+x,settle=2),BACK("place-out"+x)])
    a+=[LAUNCH("place-after"+x,settle=4)]+HOME("place-home"+x)+OPENP("3","place2"+x)+IN("place2"+x,[S("place-again"+x,settle=5),UP("place-again-up"+x)])
    a+=[{"do":"terminate","name":"quit"},LAUNCH("place-relaunch"+x,settle=6),S("place-relaunch-later"+x)]
    a+=OPENP("2b","side"+x)+IN("side"+x,[B("Contents","side-contents"+x,settle=1.5,wait=3,shot=False),{"do":"until","id":"contents-appx-a","name":"side-row"+x,"max":4,"from":0.7,"to":0.5,"shot":False},T("side-table"+x,id="contents-appx-a",wait=2,settle=2.5),DOWN("side-table-lower"+x),GO("side-1"+x,0.85,0.25),GO("side-2"+x,0.85,0.25),GO("side-back-inside"+x,0.2,0.75),HAS("side-still"+x,id="reader-home"),NUDGE("side-n"+x),HAS("side-still-2"+x,id="reader-home"),GO("side-3"+x,0.85,0.25),GO("side-from-edge"+x,0.045,0.75),S("side-from-edge-later"+x,settle=1),HAS("side-gone"+x,id="open-card-line")])
    a+=OPENP("2b","pull"+x)+IN("pull"+x,[FILM("pull-top"+x),dict(UP("pull-top-1"+x),hold=0.8,shot=False),dict(UP("pull-top-2"+x),hold=0.8,shot=False),CUT,END("pull-end"+x,45),FILM("pull-foot"+x),dict(DOWN("pull-foot-1"+x),hold=0.8,shot=False),dict(DOWN("pull-foot-2"+x),hold=0.8,shot=False),CUT,S("pull-foot-after"+x),UP("pull-foot-up"+x)])
    return a
P["seams"]=[{"all":seams()}]
P["left5"]=P["left"]+[{"pro":seams(),"se":seams(),"ipad":seams()}]
def tops(x=""): return sum([OPENP(i,NAMES[i]+"-top"+x)+[dict(BACK("b"),shot=False,settle=0.8)] for i in ("2b","3","7","10")],[])
def loose(steps):   # the iPad on its side has a column in place of the row of tabs, and its rows are no buttons
    return [{k:v for k,v in s.items() if k!="type"} if s.get("label") in ("Home","Latest","Gallery","Experiments") and s["do"]=="tap" else s for s in steps]
nb=night_b(); P["night_b"]=[{"pro":third()+r["all"] if i==0 else r["all"],"ipad":(loose(keys())+[LAUNCH("z")]+zoom()+catwide() if i==0 else [])+loose(r["all"])} for i,r in enumerate(nb)]
for r in P["night_a"]:
    if "-miniside" in json.dumps(r.get("mini","")): r["mini"]=loose(r["mini"])

na=P["night_a"]; P["night_a2"]=[dict(na[0],pro=[LAUNCH("site-today",settle=8)]+tops()+seams()),dict(na[1],pro=again(False)),dict(na[2],pro=left()[0]["pro"][1:])]
L=left(); O=[LAUNCH("site-today",settle=8)]+tops()
P["six"]=[{"pro":O+seams(),"se":O+again(True),"ipad":O+L[0]["ipad"][1:]},{"pro":again(False),"se":seams(),"ipad":L[1]["ipad"]},{"pro":L[0]["pro"]+L[2]["pro"][1:],"se":L[0]["se"]+L[1]["se"],"ipad":L[2]["ipad"]},{"pro":L[1]["pro"],"se":L[2]["se"],"ipad":[ROOT]+shell("-pro13")+reader("-pro13")+seams()[:0]}]
P["twin2"]=[{"se":[LAUNCH("open")]+twin(""),"pro":[LAUNCH("open")]+twin(""),"duo":[LAUNCH("open")]+fold(180,"opened")+catwide("cat-open")}]
if __name__=="__main__":
    R=P[sys.argv[1]]; out=sys.argv[2]
    os.makedirs(out,exist_ok=True)
    for f in os.listdir(out): os.remove(out+"/"+f)
    for i,d in enumerate(R+[{"end":[]}],1): json.dump(d,open(f"{out}/{i}.json","w"),indent=0)
    print([{k:len(v) for k,v in r.items()} for r in R])
