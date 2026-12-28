"""The walk of brief 7. python3 walk7.py PLAN OUTDIR"""
import json,sys,os; sys.path.insert(0,__file__.rpartition('/')[0] or '.')
import walk6; from walk6 import *
P={}
START=lambda n,how="plain",**k: dict({"do":"host","what":"start","to":how,"name":n,"settle":0,"shot":False},**k)
RESUME=lambda n,**k: dict({"do":"host","what":"resume","to":"","name":n,"settle":0.3},**k)
CRASHES=lambda n: {"do":"host","what":"crashes","to":n,"name":"crashes-"+n,"shot":False,"settle":0}
SLIDE=lambda n,how="tap",**k: dict({"do":"slider","id":"size-slider","how":how,"name":n,"settle":0.8},**k)
VALUE=lambda n,i,**k: dict({"do":"value","id":i,"name":n,"shot":False,"settle":0},**k)
TOUCH=lambda x,y,n,**k: dict({"do":"touch","x":x,"y":y,"name":n,"settle":0.6},**k)
AWAY=lambda n="away",s=1.5: {"do":"home","name":n,"shot":False,"settle":s}
Q=lambda s,**k: dict(s,shot=False,**k)
SHUT=lambda n="s": B("Close",n,wait=2,shot=False,settle=1.2)
def last(a,name): return len(a)-1-[x.get("name") for x in a][::-1].index(name)
def r6(x=""):
    a=[ROOT,B("Menu","m",shot=False),T("r6-settings"+x,id="menu-settings",settle=1.6),ALL("r6-settings-list"+x)]
    a+=[SLIDE("r6-stop-3"+x,stop=3),SLIDE("r6-stop-1"+x,stop=1),SLIDE("r6-small"+x,"small"),SLIDE("r6-large"+x,"large"),SLIDE("r6-drag"+x,"drag",**{"from":1,"stop":2}),SLIDE("r6-back-0"+x,"drag",**{"from":2,"stop":0})]
    a+=[VALUE("r6-keep-before"+x,"keep-gallery"),T("r6-keep-on"+x,id="keep-gallery",settle=1),VALUE("r6-keep-after"+x,"keep-gallery"),WAIT(12),{"do":"until","has":"Send a message","name":"r6-foot"+x,"max":4,"from":0.7,"to":0.4},HAS("r6-send"+x,has="Send a message"),HAS("r6-about"+x,has="About Artificial Minds"),T("r6-privacy"+x,has="Privacy policy",settle=3),BACK("r6-privacy-back"+x),ROOT]
    return a
def review():
    R=[r["all"] for r in final_()]
    a=R[1]; i=[x.get("name") for x in a].index("r6-settings")-2; R[1]=a[:i]+r6()
    R[3]=R[3]+[CRASHES("review")]
    return R
def final_(): return [{"all":r} for r in walk6.final()]
P["review"]=[{"se":newmenu(r),"pro":newmenu(r)} for r in review()]

# the five sheets, the same steps on every device
def sheets(x="",wide=False):
    a=[LAUNCH("s-open"+x),ROOT,tab("Home","s-home"+x,settle=1.5),B("Menu","s-menu"+x,settle=1.8),ALL("s-menu-l"+x,shot=False),W("s-menu-low"+x,max=3),ROOT]
    a+=[B("Menu","m",shot=False),{"do":"tap","id":"menu-field","name":"s-menu-field"+x,"settle":1.2},TYPE("shirt","s-menu-typed"+x),ALL("s-menu-typed-l"+x,shot=False),T("s-menu-clear"+x,label="Clear",wait=2,settle=0.8),B("Full site map","s-map"+x,settle=1.5,wait=3),W("s-map-low"+x,max=4),T("s-map-back"+x,id="menu-articles",wait=1.5,settle=1),ROOT]
    a+=[B("Share","s-share"+x,settle=1.6,wait=3),ALL("s-share-l"+x,shot=False),B("Copy link","s-share-copied"+x,settle=0.5),T("s-share-shut"+x,id="share-close",wait=2,settle=1,shot=False),ROOT]
    g="sr"+x
    a+=OPENP("9",g)+IN(g,[DOWN("d",shot=False),DOWN("d2",shot=False),NUDGE("n",shot=False),B("Contents","s-contents"+x,settle=1.6,wait=3),ALL("s-contents-l"+x,shot=False),W("s-contents-low"+x,max=3),SHUT(),B("Share","s-rshare"+x,settle=1.6,wait=3),T("sc",id="share-close",wait=2,shot=False,settle=1.2),B("Menu","s-rmenu"+x,settle=1.8,wait=3),ALL("s-rmenu-l"+x,shot=False),SHUT("s2")])
    return a+[ROOT]
def search(x=""):
    C={"do":"clear","n":24,"name":"c","shot":False,"settle":0.5}
    a=[ROOT,tab("Home","h",shot=False),B("Search","q-open"+x,settle=1.8),ALL("q-open-l"+x,shot=False),W("q-map"+x,max=3),ROOT,B("Search","q2",shot=False,settle=1.5),FIELD]
    for w in ("th","thermostat","memory","shirt","Still Point","zzqx"): a+=[C,TYPE(w,"q-"+w.replace(" ","-").lower()+x,settle=1.6),ALL("q-"+w.replace(" ","-").lower()+"-l"+x,shot=False)]
    a+=[C,TYPE("memory\n","q-key"+x,settle=1.6),W("q-list"+x,max=5),{"do":"until","id":"search-more","name":"q-more"+x,"max":10,"dir":"down","from":0.35,"to":0.6},T("q-more-shown"+x,id="search-more",wait=1,settle=1.2),T("q-hit"+x,id="search-row",settle=3.5),BACK("q-back"+x),T("q-card"+x,id="search-group",wait=2,settle=3.5),BACK("q-back-2"+x),ROOT]
    return a
def settings(x="",u=1):
    a=[ROOT,B("Menu","m",shot=False),T("t-settings"+x,id="menu-settings",settle=1.6),ALL("t-settings-l"+x,shot=False)]
    a+=[SLIDE("t-stop%d"%k+x,stop=k,unit=u) for k in (3,2,1)]+[SLIDE("t-large"+x,"large",unit=u),SLIDE("t-small"+x,"small",unit=u),SLIDE("t-drag"+x,"drag",unit=u,**{"from":0,"stop":3}),SLIDE("t-drag-back"+x,"drag",unit=u,**{"from":3,"stop":0})]
    # a finger that scrolls over the slider or the switch sets nothing
    a+=[{"do":"dragel","id":"size-slider","ox":0,"oy":20,"dy":-0.2,"name":"t-scrolled-on-slider"+x,"settle":1},VALUE("t-size-kept"+x,"size-slider"),{"do":"dragel","id":"keep-gallery","dy":0.2,"name":"t-scrolled-on-switch"+x,"settle":1},VALUE("t-switch-kept"+x,"keep-gallery")]
    a+=[T("t-on"+x,id="keep-gallery",settle=0.8),VALUE("t-on-v"+x,"keep-gallery"),T("t-off"+x,id="keep-gallery",settle=0.8),VALUE("t-off-v"+x,"keep-gallery"),W("t-low"+x,max=3),T("t-privacy"+x,has="Privacy policy",hit=True,settle=3),BACK("t-privacy-back"+x),S("t-back-later"+x,settle=1),ROOT]
    return a

def viewer(x="",n=28,far=("Two Kinds of Air",)):
    a=[ROOT,tab("Gallery","v-gallery"+x,settle=2),FILM("viewer-open"+x),T("v-1"+x,label="Eight Hundred Years on One Stone",type="button",wait=3,settle=2,shot=False),CUT,ALL("v-1-l"+x),FILM("viewer-note"+x),T("v-1-i"+x,id="viewer-about",wait=2,settle=1.4,shot=False),T("v-1-x"+x,id="viewer-about",wait=2,settle=1.2,shot=False),CUT]
    for k in range(2,n+1):
        a+=[T("v-%d"%k+x,has="Next picture, %d of"%k,type="button",wait=1.5,settle=1.2)]
        if k not in (14,22,25,28): a+=[T("v-%d-i"%k+x,id="viewer-about",wait=1,settle=0.7)]
        if k in (9,17,27): a+=[ALL("v-%d-i-l"%k+x,shot=False),{"do":"dragel","id":"viewer-note","dy":-0.08,"name":"v-%d-i-scrolled"%k+x,"settle":0.8},{"do":"drag","x1":0.85,"y1":0.35,"x2":0.15,"y2":0.35,"hold":0,"seconds":0.2,"name":"v-%d-swiped"%k+x,"settle":1.5},{"do":"drag","x1":0.15,"y1":0.35,"x2":0.85,"y2":0.35,"hold":0,"seconds":0.2,"name":"v-%d-swiped-back"%k+x,"settle":1.5}]
    a+=[{"do":"pinch","scale":2.5,"name":"v-pinched"+x,"settle":1.2},T("v-pinched-i"+x,id="viewer-about",wait=1,settle=1),{"do":"pinch","scale":0.3,"name":"v-unpinched"+x,"settle":1.2},FILM("viewer-close"+x),T("v-shut"+x,id="viewer-close",wait=2,settle=2,shot=False),CUT,S("v-after"+x)]
    return a
def side(x=""):   # the viewer and the sheets on a device held sideways
    return [ROOT,tab("Gallery","g",shot=False),T("w-pic"+x,id="gallery-today",wait=3,settle=2.5,shot=False),ROT("left","w-left"+x),T("w-left-i"+x,id="viewer-about",wait=1.5,settle=1),ALL("w-left-l"+x,shot=False),ROT("portrait","w-up"+x),T("vc",id="viewer-close",wait=2,shot=False),ROOT]
SIDES=lambda n: [ROT("left",n+"-left"),ROT("right",n+"-right"),ROT("portrait",n+"-up")]
def turns(x=""):   # the iPad turned with each sheet open; one film of each
    a=[LAUNCH("u-open"+x),ROOT,tab("Home","h",shot=False)]
    a+=[B("Menu","u-menu"+x,settle=1.8),FILM("home-turn-menu"+x)]+SIDES("u-menu"+x)+[CUT,ROOT]
    a+=[B("Share","u-share"+x,settle=1.6,wait=3),FILM("home-turn-share"+x)]+SIDES("u-share"+x)+[CUT,T("sc",id="share-close",wait=2,shot=False)]
    a+=[B("Search","u-search"+x,settle=1.8),FIELD,TYPE("memory","u-search-typed"+x),FILM("home-turn-search"+x)]+SIDES("u-search"+x)+[CUT,ROOT]
    a+=[B("Menu","m",shot=False),T("u-settings"+x,id="menu-settings",settle=1.6),FILM("home-turn-settings"+x)]+SIDES("u-settings"+x)+[CUT,SLIDE("u-settings-then"+x,stop=2),SLIDE("u-settings-then0"+x,stop=0),ROOT]
    g="ur"+x
    a+=OPENP("9",g)+IN(g,[DOWN("d",shot=False),NUDGE("n",shot=False),B("Contents","u-contents"+x,settle=1.6,wait=3),FILM("home-turn-contents"+x)]+SIDES("u-contents"+x)+[CUT,SHUT(),B("Share","u-rshare"+x,settle=1.6,wait=3)]+SIDES("u-rshare"+x)+[T("sc",id="share-close",wait=2,shot=False),B("Menu","u-rmenu"+x,settle=1.8,wait=3)]+SIDES("u-rmenu"+x)+[SHUT("s3")])
    a+=[ROOT,ROT("left","u-side"+x)]+[B("Menu","u-side-menu"+x,settle=1.8),W("u-side-menu-low"+x,max=2),B("Full site map","u-side-map"+x,wait=2,settle=1.5),ROOT,B("Search","u-side-search"+x,settle=1.8),FIELD,TYPE("shirt","u-side-typed"+x),ROOT,B("Menu","m",shot=False),T("u-side-settings"+x,id="menu-settings",settle=1.6),ROOT,B("Share","u-side-share"+x,settle=1.6),T("sc",id="share-close",wait=2,shot=False),ROT("portrait","u-side-up"+x)]
    return a
def tour(x=""):   # what every reader sees, for the eye
    a=[LAUNCH("a-open"+x),S("a-home"+x,settle=2),W("a-home"+x,max=5),ROOT]
    for k in (2,3,10,12): a+=[ROOT,tab("Home","h",shot=False),{"do":"until","id":"band-%d"%k,"name":"b","max":8,"from":0.7,"to":0.45,"shot":False},T("a-card-%d"%k+x,id="band-%d"%k,wait=2,settle=1.8),ROOT,T("t",id="bar-title",wait=1,shot=False,settle=1)]
    a+=[tab("Latest","a-latest"+x),W("a-latest"+x,max=4),tab("Gallery","a-gallery"+x,settle=2),W("a-gallery"+x,max=2),tab("Experiments","a-exp"+x),W("a-exp"+x,max=3),ROOT]
    return a
P["sheets"]=[{"se":sheets()+search(),"pro":sheets()+search(),"ipad":loose(sheets()+search())},{"se":settings()+side(),"pro":settings()+side(),"ipad":loose(settings()+side())},{"se":viewer(),"pro":viewer(),"ipad":loose(turns())},{"se":tour(),"pro":tour(),"ipad":loose(viewer(n=18))},{"ipad":loose(tour())}]
def cold(n,how="plain",secs=4.6,mid=[],**k): return [Q(ROOT),Q(tab("Home","h")),QUIT("q"),FILM("home-open-"+n),START("start-"+n,how)]+mid+[WAIT(secs),CUT,S("o-"+n+"-end",settle=0.2)]
def opening(ipad=False):
    a=[SWAP("this",True),FILM("home-open-first"),START("start-first"),WAIT(6),CUT,S("o-first-end"),ROOT]
    a+=cold("again")+cold("tap",secs=2.5,mid=[WAIT(0.6),TOUCH(0.5,0.55,"o-tapped",settle=0.1)])+[ALL("o-tap-l",shot=False)]
    a+=[Q(ROOT),Q(tab("Home","h")),FILM("home-open-warm"),AWAY(),RESUME("back",shot=False),WAIT(3),CUT,S("o-warm-end")]
    a+=[QUIT("q"),FILM("home-open-link"),{"do":"openurl","url":"https://artificial-minds.org/did-ai-write-this/a-likely-story.html","name":"o-link","settle":3,"shot":False},CUT,S("o-link-end"),ROOT]
    a+=OPENP("2b","o-law")+[QUIT("q"),FILM("home-open-article"),START("start-article"),WAIT(5),CUT,S("o-article-end"),ROOT]
    a+=[tab("Gallery","g",shot=False),QUIT("q"),FILM("home-open-gallery"),START("start-gallery"),WAIT(4),CUT,S("o-gallery-end"),Q(tab("Home","h"))]
    a+=cold("offline","offline")
    b=[HOST("appearance","dark")]+cold("dark")+[HOST("appearance","light"),HOST("motion","reduced")]+cold("still")+[HOST("motion","full")]+AX5+cold("largest")+NORMAL
    b+=[Q(ROOT),Q(tab("Home","h")),QUIT("q"),START("slow","SLOWOPENING"),WAIT(1)]+[S("o-slow-%02d"%i,settle=0.7) for i in range(6)]+[ALL("o-slow-l",shot=False)]+[S("o-slow-%02d"%i,settle=0.7) for i in range(6,22)]+[WAIT(6),S("o-slow-end")]
    if ipad:
        b+=cold("turn",secs=4,mid=[WAIT(0.3),dict(ROT("left","o-turn"),settle=0.2,shot=False)])+[ROT("portrait","o-turn-up")]
        b+=cold("turnlate",secs=4,mid=[WAIT(1.3),dict(ROT("left","o-turnlate"),settle=0.2,shot=False)])+[ROT("portrait","o-turnlate-up")]
        b+=[Q(ROOT),Q(tab("Home","h")),QUIT("q"),START("slow2","SLOWOPENING"),WAIT(5),dict(ROT("left","o-slowturn-left"),settle=1),S("o-slowturn-2",settle=2),dict(ROT("right","o-slowturn-right"),settle=1),S("o-slowturn-3",settle=2),dict(ROT("portrait","o-slowturn-up"),settle=1),S("o-slowturn-4",settle=2),WAIT(14),S("o-slowturn-end")]
        b+=[ROT("left","o-side")]+cold("side")+[ROT("right","o-side-r")]+cold("sidetap",secs=2.5,mid=[WAIT(0.6),TOUCH(0.5,0.55,"o-side-tapped",settle=0.1)])+[ROT("portrait","o-side-up")]
    return [a,b]
def leave(k=1):
    L=lambda n,d,**q: dict({"do":"leave","name":n,"delays":d,"settle":0.5},**q)
    steps=[0.3,0.5,0.7,0.8,0.9,1.0,1.1,1.2,1.35,1.5,1.7,1.9,2.2,2.6,3.0,3.5]
    return [Q(ROOT),Q(tab("Home","h")),QUIT("q"),L("l-plain",steps*k),L("l-slowstart",[1,2,3,4,5,6,7,8.2,8.6,9]*k,force="SLOWSTART"),L("l-quickback",[0.6,0.9,1.2,1.6,2.0,2.5]*k,away=0.15),L("l-turned",[0.6,1.0,1.4,1.9,2.4]*k,turn=1),CRASHES("leave")]
O=opening(); I=opening(True)
P["opening"]=[{"se":O[0],"pro":O[0],"ipad":loose(I[0])},{"se":O[1],"pro":O[1],"ipad":loose(I[1])},{d:leave() for d in ("se","pro","ipad")}]
P["leave"]=[{"ipad":leave(5)}]
def adjust(x=""):
    s=lambda who,ways: [START("a-"+who,"adjust:"+who),WAIT(3.5),Q(ROOT),B("Menu","m",shot=False,wait=5),T("a-settings-"+who+x,id="menu-settings",settle=1.6),VALUE("a-before-"+who+x,who),{"do":"until","id":"adjust-press","name":"a-foot","max":5,"from":0.7,"to":0.4,"shot":False}]+sum([[T("a-%s-%s%d"%(who,w,i)+x,id="adjust-"+w,wait=2,settle=0.9,shot=False),HAS("a-said-%s-%d"%(who,i)+x,id="adjust-seen")] for i,w in enumerate(ways)],[])+[ALL("a-all-"+who+x),ROOT]
    return s("size-slider",["up","up","up","up","down","press"])+s("keep-gallery",["press","press"])+[SLIDEBACK]
SLIDEBACK=WAIT(0.1)
def large(x="-ax",ipad=False):
    a=AX5+[LAUNCH("big")]+settings(x,1.353)+sheets(x)+[Q(ROOT)]
    b=[ROOT,tab("Gallery","g",shot=False),T("v-1"+x,label="Eight Hundred Years on One Stone",type="button",wait=3,settle=2)]
    for k in range(1,11):
        if k>1: b+=[T("v-%d"%k+x,has="Next picture, %d of"%k,type="button",wait=1.5,settle=1.2)]
        b+=[T("v-%d-i"%k+x,id="viewer-about",wait=1,settle=1),{"do":"drag","y1":0.8,"y2":0.6,"seconds":0.4,"hold":0.1,"name":"v-%d-low"%k+x,"settle":0.7}]
    b+=[ALL("v-10-l"+x,shot=False),ROT("left","v-10-left"+x),ROT("portrait","v-10-up"+x),ROOT]+search(x)
    if ipad: b+=turns(x)
    return [a,b]
G=large(); GI=large(ipad=True)
P["large"]=[{"se":[LAUNCH("v")]+adjust(),"pro":[LAUNCH("v")]+adjust(),"ipad":loose([LAUNCH("v")]+adjust())},{"se":G[0],"pro":G[0],"ipad":loose(GI[0])},{"se":G[1],"pro":G[1],"ipad":loose(GI[1])}]
def was(tag,site,end,x):
    a=before(x,end); a[0]=SWAP(tag,True); a[1]=SITE(site); return a
P["upd"]=[{"se":was("b46","site","home",""),"pro":was("b26","site2","home","")},{"se":after("","this"),"pro":after("","this")},{"se":was("b26","site2","article","-2"),"pro":was("b46","site","article","-2")},{"se":after("-2","this"),"pro":after("-2","this")}]
def bur(s,n=10,g=0.25): return dict(s,burst=n,gap=g)
def homeside(x=""):   # Home on a phone, turned and turned back: open, opening, and after leaving it on its side
    a=[SWAP("this",True),LAUNCH("h-open"+x),FILM("home-side-a"+x),bur(dict(ROT("left","h-a-left"+x),settle=2)),bur(dict(ROT("portrait","h-a-up"+x),settle=3)),CUT,S("h-a-later"+x,settle=2)]
    a+=[QUIT("q"),FILM("home-side-b"+x),START("start-b"),WAIT(0.8),dict(ROT("left","h-b-left"+x),settle=4),bur(dict(ROT("portrait","h-b-up"+x),settle=3)),CUT,S("h-b-later"+x,settle=2)]
    for k,d in enumerate((1.1,1.5,1.9,2.4)):
        n="%d"%k+x; a+=[QUIT("q"),FILM("home-side-c"+n),START("start-c"+n),WAIT(d-0.3),dict(ROT("left","h-c-left"+n),shot=False,settle=0),AWAY("a",1.2),RESUME("h-c-back"+n,settle=1.2),bur(dict(ROT("portrait","h-c-up"+n),settle=3)),CUT,S("h-c-later"+n,settle=2)]
    a+=[LAUNCH("h-d"),FILM("home-side-d"+x),dict(ROT("left","h-d-left"+x),settle=1.5),AWAY("a",1.2),dict(ROT("portrait","h-d-r"+x),settle=1,shot=False),RESUME("h-d-back"+x,settle=2.5),CUT,S("h-d-later"+x,settle=2)]
    return a
for _p in ("sheets","large"):
    for r in P[_p]:
        for d in r: r[d]=newmenu(r[d])
def onlyc(x=""): a=sheets(x); i=[q.get("name") for q in a].index("menu-to-9")-2; return [LAUNCH("k")]+a[i:]
def orphans():   # the last word of a description, and whether a finger brings it up
    a=[ROOT,tab("Gallery","g",shot=False),T("e-1",label="Eight Hundred Years on One Stone",type="button",wait=3,settle=2,shot=False)]
    for k in range(1,9):
        if k>1: a+=[T("e-%d"%k,has="Next picture, %d of"%k,type="button",wait=1.5,settle=1,shot=False)]
        if k in (1,3,8): a+=[T("e-%d-i"%k,id="viewer-about",wait=1,settle=1),{"do":"dragel","id":"viewer-note","dy":-0.06,"name":"e-%d-i-up"%k,"settle":1}]
    return a+[ROOT]
def two(k=27):   # two lines of words over a title of two lines on the small phone: does a finger on the words move them?
    a=[ROOT,tab("Gallery","g",shot=False),T("f-1",label="Eight Hundred Years on One Stone",type="button",wait=3,settle=2,shot=False)]
    a+=[T("f-%d"%i,has="Next picture, %d of"%i,type="button",wait=1.5,settle=0.4,shot=False) for i in range(2,k+1)]
    a+=[T("f-i",id="viewer-about",wait=1,settle=1),{"do":"dragel","id":"viewer-note","ox":0,"oy":-45,"dy":-0.08,"name":"f-i-up","settle":1}]
    return a+[{"do":"dragel","id":"viewer-note","ox":0,"oy":-45,"dy":-0.08,"name":"f-i-up2","settle":1},ROOT]
P["left"]=[{"se":newmenu(onlyc()+two()),"pro":newmenu(onlyc()+orphans()),"ipad":loose(newmenu(onlyc()+turns()))}]+P["large"]
P["homeside"]=[{"se":homeside(),"pro":homeside(),"ipad":loose(homeside())}]
# one simulator at work at a time: how long is it white, and does the drop hang?
def alone(k): return [WAIT(k*46)]+sum([[QUIT("q"),WAIT(3),FILM("home-alone-%d"%i),START("start-%d"%i),WAIT(5),CUT] for i in range(4)],[])+[S("alone-end")]
P["homeside"].append({"se":alone(0),"pro":alone(1),"ipad":alone(2)})
def place(x="",app="this"):   # does Home keep its place on a phone that is turned, and at the next start?
    turn=lambda n,k,sec=2.5: [q for i in range(1,k+1) for q in (ROT("left","%s-left%d"%(n,i)+x),dict(settle=sec)) if 0]+sum([[dict(ROT("left","%s-left%d"%(n,i)+x),settle=sec),dict(ROT("portrait","%s-up%d"%(n,i)+x),settle=sec)] for i in range(1,k+1)],[])
    again=lambda n,k: sum([[QUIT("q"),START("start"),WAIT(5),S("%s-start%d"%(n,i)+x)] for i in range(1,k+1)],[])
    a=[SWAP(app,True),LAUNCH("p-top"+x)]+turn("p-top",3)+again("p-top",1)
    a+=[{"do":"drag","y1":0.8,"y2":0.2,"seconds":0.6,"hold":0.3,"name":"p-list-0"+x,"settle":1.5},{"do":"drag","y1":0.7,"y2":0.55,"seconds":0.6,"hold":0.3,"name":"p-list-1"+x,"settle":2.5}]+turn("p-list",3)+again("p-list",3)
    a+=[tab("Home","p-home-tap"+x,settle=2.5)]+again("p-home",2)
    a+=[QUIT("q"),FILM("p-early"+x),START("start"),WAIT(0.8),dict(ROT("left","p-early-left"+x),settle=5),dict(ROT("portrait","p-early-up"+x),settle=3),CUT]+again("p-early",2)
    return a
def padset(x,n=2):   # Settings on the iPad, filmed from the tap for seven seconds: does the panel change its size?
    return sum([[ROOT,B("Menu","m",shot=False),FILM("home-pad-set%d"%i+x),T("pad-set%d"%i+x,id="menu-settings",settle=1),WAIT(5),CUT,S("pad-set%d-later"%i+x),ROOT] for i in range(1,n+1)],[])
def pads():
    a=[LAUNCH("pad")]+padset("")+OPENP("9","pr")+IN("pr",[FILM("home-pad-column")]+SIDES("pad-column")+[CUT])+[ROT("left","pad-left")]+padset("-side",1)+[ROT("portrait","pad-up")]
    return a+[ROOT]+AX5+[LAUNCH("pad-ax")]+padset("-ax")+NORMAL
P["place"]=[{"se":place(),"pro":place()},{"se":place("-46","b46"),"pro":place("-46","b46")}]
P["upd"][0]["ipad"]=loose(newmenu(pads()))
_b=G[1]; _k=[q.get("name") for q in _b].index("v-10-up-ax")+1
P["upd"].append({"se":AX5+[SWAP("this",True),LAUNCH("big"),ROOT,tab("Gallery","g",shot=False),tab("Gallery","g2",shot=False,settle=2)]+_b[2:_k]+[ROOT]+NORMAL})
P["sebig"]=[{"se":AX5+[SWAP("this",True),LAUNCH("big"),ROOT,tab("Gallery","g",shot=False,settle=2),{"do":"until","label":"Eight Hundred Years on One Stone","type":"button","name":"g-seen","max":10,"from":0.6,"to":0.35,"shot":False}]+_b[2:_k]+[ROOT]+NORMAL}]
if __name__=="__main__":
    R=P[sys.argv[1]]; out=sys.argv[2]; os.makedirs(out,exist_ok=True)
    for f in os.listdir(out): os.remove(out+"/"+f)
    for i,d in enumerate(R+[{"end":[]}],1): json.dump(d,open(f"{out}/{i}.json","w"),indent=0)
    print([{k:len(v) for k,v in r.items()} for r in R])
