"""The walk of brief 5. python3 walk6.py PLAN OUTDIR"""
import json,sys,os; sys.path.insert(0,__file__.rpartition('/')[0] or '.')
import walk4, walk5; from walk5 import *; from walk4 import TWELVE
P={}
SWAP=lambda to,fresh=False,**k: dict({"do":"swap","to":to,"fresh":fresh,"name":"swap-"+to,"shot":False,"settle":1.5},**k)
SITE=lambda w: HOST("site",w); KEPT=lambda n: dict(HOST("kept",n),name="kept-"+n)
SETT=lambda n: [ROOT,B("Menu","m",shot=False),T(n,id="menu-settings",settle=1.8)]
QUIT=lambda n="quit": {"do":"terminate","name":n,"shot":False,"settle":1}
READ=lambda i,g,n,secs=2.4: OPENP(i,g)+IN(g,[DOWN(g+"-d%d"%k,shot=False,settle=secs) for k in range(n)]+[S(g+"-left",settle=1.5)])
def widget(n,add=True):
    a=[{"do":"home","name":n+"-home","settle":2}]
    if not add: return a+[SB(S(n+"-widget",settle=3)),{"do":"front","name":"front","shot":False}]
    hold={"do":"pressxy","x":0.5,"y":0.62,"seconds":2.2,"name":n+"-held","settle":1.5,"shot":False}
    return a+[SB(hold),SB(T("e",label="Edit",type="button",wait=3,settle=1.5,shot=False)),SB(T("a",label="Add Widget",type="button",wait=3,settle=3,shot=False)),SB(T("f",type="search",wait=4,settle=1.5,shot=False)),SB(TYPE("Artificial","t",settle=2.5,shot=False)),SB(T("o",has="Artificial Minds",wait=4,settle=3,shot=False)),SB(T(n+"-placed",has="Add Widget",type="button",wait=3,settle=3)),SB(T("dn",label="Done",type="button",wait=3,settle=2,shot=False)),SB(S(n+"-widget",settle=4)),{"do":"front","name":"front","shot":False}]
SAVE=lambda n: [ROOT,tab("Gallery",n+"-gallery",settle=2),T(n+"-picture",id="gallery-today",wait=3,settle=3),B("More",n+"-more",settle=1.2,shot=False),B("Save to Photos",n+"-save",settle=2.0),SB(T(n+"-allowed",id="kTCCServicePhotosAdd-allow-button",type="button",wait=3,settle=0.8)),S(n+"-saved",settle=1.5),T("c",id="viewer-close",wait=2,shot=False,settle=1.5)]
def before(x,end):   # a reader on build 26
    a=[SWAP("b26",True),SITE("site2"),LAUNCH("a-first-open"+x),S("a-first-later"+x,settle=2)]
    a+=READ("4","a-likely"+x,10)+[BACK("b",shot=False)]+READ("2b","a-law"+x,11)+[BACK("b",shot=False)]
    a+=SETT("a-settings"+x)+[T("a-size"+x,id="size-135",wait=2,settle=1.2),{"do":"until","label":"Keep","type":"button","name":"a-keep-seen"+x,"max":4,"from":0.6,"to":0.4,"shot":False},T("a-keep-tapped"+x,label="Keep",type="button",wait=2,settle=6),WAIT(14),S("a-kept"+x),ROOT]
    a+=SAVE("a"+x)+widget("a"+x)
    a+=[ROOT,tab("Home","a-home"+x,settle=2)]
    if end=="article": a+=OPENP("2b","a-again"+x)+IN("a-again"+x,[S("a-again-place"+x,settle=2),WAIT(3)])
    return a+[KEPT("before"+x),QUIT()]
def after(x,to):
    a=[SITE("site"),SWAP(to),KEPT("swapped"+x),{"do":"home","name":"h","shot":False,"settle":1},SB(S("b-widget-first"+x,settle=2))]
    a+=[dict(LAUNCH("b-first-open"+x,settle=0.1),burst=8,gap=0.35),S("b-first-later"+x,settle=2)]+HOME("b-home"+x)
    a+=[{"do":"until","id":"continue-reading","name":"b-strip"+x,"max":3},T("b-strip-open"+x,id="continue-reading",wait=2,settle=3)]
    a+=OPENP("4","b-likely"+x)+IN("b-likely"+x,[S("b-likely-later"+x,settle=2)])+OPENP("2b","b-law"+x)+IN("b-law"+x,[S("b-law-later"+x,settle=2)])
    a+=SETT("b-settings"+x)+[{"do":"until","has":"The gallery's pictures","name":"b-kept"+x,"max":4,"from":0.6,"to":0.4},ROOT]
    a+=[KEPT("opened"+x)]+SAVE("b"+x)+widget("b"+x,False)
    a+=[QUIT(),LAUNCH("c-offline"+x,"-uiTestingOffline",settle=3)]+HOME("c-home"+x)+[tab("Gallery","c-gallery"+x,settle=2),W("c-gallery"+x,max=4)]
    a+=[ROOT,tab("Gallery","g",shot=False),T("c-picture"+x,id="gallery-today",wait=3,settle=2.5)]+[{"do":"drag","x1":0.85,"y1":0.4,"x2":0.15,"y2":0.4,"hold":0,"seconds":0.2,"name":"c-next-%d"%i+x,"settle":1.5} for i in range(1,4)]+[ROOT]
    a+=[QUIT(),LAUNCH("d-again"+x,settle=3),S("d-again-later"+x,settle=1)]+HOME("d-home"+x)+[KEPT("last"+x)]
    return a
P["upd"]=[{"se":before("","home"),"pro":before("","article")},{"se":after("","this"),"pro":after("","next")},{"se":before("-2","article"),"pro":before("-2","home")},{"se":after("-2","next"),"pro":after("-2","this")}]

# 3. a reader who cannot see the screen: every element in its order (dump, whole page), and the system's own audit
ALL=lambda n,**k: dict({"do":"audit","name":n,"settle":0.2,"dump":True,"all":True},**k)
def voice(x="",arts=("2a","2b","3")):
    a=[LAUNCH("open"+x),ROOT,tab("Home","home"+x,settle=2),ALL("v-home"+x),T("card"+x,id="band-6",wait=3,settle=1.8),ALL("v-card"+x)]
    a+=[tab("Latest","latest"+x),ALL("v-latest"+x),tab("Gallery","gallery"+x,settle=2),ALL("v-gallery"+x),T("intro"+x,has="About Still Point",wait=2,settle=2),ALL("v-gallery-intro"+x),T("i2"+x,has="About Still Point",wait=2,shot=False),tab("Experiments","experiments"+x),ALL("v-experiments"+x)]
    a+=[ROOT,tab("Home","h",shot=False),B("Menu","menu"+x,settle=1.8),ALL("v-menu"+x),W("menu-low"+x,max=3),ALL("v-menu-low"+x),B("Full site map","map"+x,settle=1.8,wait=2),ALL("v-map"+x),ROOT]
    a+=[ROOT,B("Search","search"+x,settle=1.8),ALL("v-search"+x),FIELD,TYPE("memory","s-typed"+x),ALL("v-search-typed"+x),FIELD,{"do":"clear","n":24,"name":"c","shot":False},TYPE("zzqx","s-none"+x),ALL("v-search-none"+x),{"do":"clear","n":24,"name":"c","shot":False},ROOT]
    a+=SETT("settings"+x)+[ALL("v-settings"+x),W("settings-low"+x,max=3),T("privacy"+x,has="Privacy policy",hit=True,settle=3),ALL("v-privacy"+x),ROOT]
    a+=SETT("s2"+x)+[W("s2-low"+x,max=3),T("about-open"+x,has="About Artificial Minds",hit=True,settle=3,shot=False),{"do":"audit","name":"v-about"+x,"shot":False},ROOT]
    a+=[tab("Gallery","g",shot=False),T("viewer"+x,id="gallery-today",wait=3,settle=3),ALL("v-viewer"+x),T("note"+x,id="viewer-about",wait=1.5,settle=1.5),ALL("v-viewer-note"+x),B("More","more"+x,settle=1.4),ALL("v-viewer-more"+x),B("Copy link","copied"+x,settle=0.4),D(S("v-copied"+x,settle=0)),ROOT]
    return a
def voiceread(x=""):
    g="rv"+x
    a=OPENP("2b",g)+IN(g,[ALL("v-article"+x),B("Contents","contents"+x,settle=1.6,wait=3),ALL("v-contents"+x),B("Close","cs",wait=2,shot=False,settle=1.2),B("Share","share"+x,settle=1.6),ALL("v-share"+x),T("sc",id="share-close",wait=2,shot=False,settle=1.2),B("Menu","amenu"+x,settle=1.6,wait=3),ALL("v-article-menu"+x),B("Close","ms",wait=2,shot=False),END("f",45,shot=False),ALL("v-article-end"+x),T("lm"+x,label="Load more",type="button",wait=2,settle=1.5),ALL("v-article-more"+x)])
    a+=OPENP("7","bk"+x)+IN("bk"+x,[{"do":"until","has":"Open details for The Lifecycle","name":"book-in-sight"+x,"max":25},T("book-open"+x,has="Open details for The Lifecycle",settle=2.5),ALL("v-book"+x),ROOT])
    return a
def voicepages(ids,x=""): return sum([OPENP(i,NAMES[i]+"-v"+x)+IN(NAMES[i]+"-v"+x,[ALL("v-"+NAMES[i]+x)]) for i in ids],[])
def voiceexps(x=""):
    a=EXP("The Mirror Search","e1"+x)+IN("e1"+x,[ALL("v-e1-start"+x),T("e1-b",label="Begin",shot=False)]+[B("Continue","e1-c%d"%i,shot=False,settle=1.2,wait=30) for i in range(9)]+[ALL("v-e1-field"+x),T("e1-field"+x,has="One line",type="field",wait=8,settle=1.5),TYPE("a small hum behind the words","e1-t",shot=False),T("e1-filed"+x,label="File it",type="button",settle=7),ALL("v-e1-after"+x)])
    for h,k in (("Human or Machine","e2"),("Grammar Trap","e3"),("Stitched Movie","e4"),("Where the Light Begins","e5")): a+=EXP(h,k+x)+IN(k+x,[ALL("v-"+k+x)]+([DOWN("d"),ALL("v-"+k+"-2"+x)] if k!="e5" else []))
    return a
P["voice"]=[{"pro":voice(),"ipad":loose(voice("-i"))},{"pro":voiceread()+voiceexps(),"ipad":loose(voiceread("-i")+voiceexps("-i"))},{"pro":voicepages(ELEVEN[:6]),"ipad":loose(voicepages(ELEVEN[6:],"-i"))}]
# the same again without the system's check, which made the iPad stand still in a long article; with the marks of what VoiceOver stops at
def quiet(st): return [dict(x,do="shot") if x.get("do")=="audit" and x.get("shot",True) else x for x in st if not (x.get("do")=="audit" and not x.get("shot",True))]
P["voice2"]=[{"pro":quiet([LAUNCH("q")]+voicepages(ELEVEN[:6],"-q")),"ipad":loose(quiet([LAUNCH("q")]+voiceread("-q")+voicepages(ELEVEN[6:],"-q")))},{"pro":quiet(voice("-q")+voiceread("-q")),"ipad":loose(quiet(voiceexps("-q")))}]
# the largest text on iPhone SE: every screen
def bigshell(): return AX5+[LAUNCH("big")]+voice("-big")+[ROOT]
def bigtabs():
    a=AX5+[LAUNCH("bigt"),ROOT,tab("Home","home-b"),W("home-b",max=14),tab("Latest","latest-b"),W("latest-b",max=8),tab("Gallery","gallery-b"),W("gallery-b",max=4),tab("Experiments","exp-b"),W("exp-b",max=8),ROOT,B("Menu","menu-b",settle=1.6),W("menu-b",max=14),ROOT]
    a+=[B("Search","map-b",settle=1.6),W("map-b",max=5),ROOT]+SETT("set-b")+[W("set-b",max=8),ROOT]
    return a
def bigread(ids): return sum([OPENP(i,NAMES[i]+"-b")+IN(NAMES[i]+"-b",[ALL("v-"+NAMES[i]+"-b"),W(NAMES[i]+"-b",max=90)]) for i in ids],[])
def bigexps(m=16): return sum([EXP(h,k)+IN(k,[ALL("v-"+k),W(k,max=m)]) for h,k in (("Human or Machine","b2"),("Grammar Trap","b3"),("Stitched Movie","b4"),("Where the Light Begins","b5"))],[])
P["big"]=[{"sea":bigshell(),"seb":AX5+[LAUNCH("big")]+bigread(["2a","2b"]),"sec":AX5+[LAUNCH("big")]+bigread(["6b","7"])},{"sea":bigtabs()+voiceread("-big"),"seb":bigread(["3","4","5"]),"sec":bigread(["8","9","10"])},{"sea":voiceexps("-big")+bigexps(),"seb":bigread(["6a"]),"sec":[S("rest")]}]
# 4. the dead tap on "Load more"
CH=lambda n,**k: dict({"do":"chase","name":n,"label":"Load more","settle":0.3},**k)
def tries(i,k,prep,**c):
    n="t%d"%k; return OPENP(i,n,shot=False)+IN(n,[END("f",45 if i not in ("10","8") else 22,shot=False,settle=0.6)]+prep+[CH(n+"-tap",**c),T(n+"-second",label="Load more",type="button",wait=0.5,settle=1,shot=False)])
FINDL=[{"do":"until","label":"Load more","name":"seen","dir":"down","max":8,"from":0.45,"to":0.6,"shot":False,"settle":1.5}]
FINDQ=[{"do":"until","label":"Load more","name":"seen","dir":"down","max":8,"from":0.45,"to":0.6,"shot":False,"settle":0}]
def chase(k0,ids):
    V=[dict(prep=FINDL),dict(prep=FINDQ)]+[dict(prep=FINDL,y1=0.62,y2=0.52,seconds=s,pause=p) for s in (0.12,0.3) for p in (0,0.15,0.4,0.9)]+[dict(prep=FINDL,y1=0.45,y2=0.53,seconds=s,pause=p) for s in (0.12,0.3) for p in (0,0.15,0.4,0.9)]+[dict(prep=FINDL,taps=2)]+[dict(prep=[])]*2
    a=[LAUNCH("open")]; k=k0
    for v in V:
        i=ids[k%len(ids)]; w=dict(v); a+=tries(i,k,w.pop("prep"),**w); k+=1
    return a
P["chase"]=[{"sea":chase(100,["10","4"]),"seb":chase(200,["9","8"]),"sec":chase(300,["7","3"])},{"sea":chase(400,["8","2b"]),"seb":chase(500,["10","6b"]),"sec":chase(600,["4","5"])}]
GO=lambda n,**k: dict({"do":"chase","go":True,"name":n,"label":"Load more","settle":0.3},**k)
VAR=[{},dict(y1=0.62,y2=0.5,seconds=0.12),dict(y1=0.62,y2=0.5,seconds=0.12,pause=0.15),dict(y1=0.62,y2=0.5,seconds=0.12,pause=0.4),dict(y1=0.62,y2=0.5,seconds=0.12,pause=0.9),dict(y1=0.45,y2=0.55,seconds=0.12),dict(y1=0.45,y2=0.55,seconds=0.12,pause=0.4),dict(taps=2),dict(y1=0.62,y2=0.5,seconds=0.12,taps=2)]
def chase2(k0,ids,count,skip=0):
    a=[LAUNCH("open-%d"%k0)]
    for n in range(count):
        g="t%d"%(k0+n); i=ids[n%len(ids)]; v=VAR[(n+skip)%len(VAR)]
        if n%4==3: a+=[QUIT("q"),LAUNCH("again-%d"%(k0+n),shot=False)]
        a+=OPENP(i,g,shot=False)+IN(g,[GO(g+"-tap",**v),T(g+"-second",label="Load more",type="button",wait=0.4,settle=1,shot=False)])
    return a
P["chase2"]=[{"sea":chase2(100,["4","2a","10"],20),"seb":chase2(200,["8","5","9"],20,3),"sec":chase2(300,["3","6b","2b"],20,6)},{"sea":chase2(400,["8","2b","5"],20,4),"seb":chase2(500,["10","6a","3"],20,7),"sec":chase2(600,["9","4","6b"],20,1)}]

# 5. the Menu with its rows on top (h14), beside the website's at the same widths; review step 5; the icon motions (h15)
NEAR=lambda n: dict({"do":"dump-only"},name=n)
def menu14(x=""):
    M=lambda n: [B("Menu",n+x,settle=2),ALL(n+"-labels"+x,shot=False)]
    a=[LAUNCH("m-open"+x),ROOT,tab("Home","h",shot=False)]+M("m-home")+[W("m-home-low"+x,max=3),{"do":"until","id":"menu-more","name":"m-more-seen"+x,"max":3,"from":0.6,"to":0.45,"shot":False},T("m-home-more"+x,id="menu-more",wait=2,settle=2),ALL("m-home-more-labels"+x,shot=False),W("m-home-all"+x,max=5),ROOT]
    a+=OPENP("2b","m-law"+x)+IN("m-law"+x,M("m-law-menu")+[B("Close","m-law-shut"+x,wait=2,settle=1.2,shot=False)]+[DOWN("d%d"%k,shot=False) for k in range(6)]+[NUDGE("m-up"+x,shot=False)]+M("m-law-far")+[T("m-top"+x,id="menu-top",wait=2,settle=2)]+[DOWN("d",shot=False),NUDGE("u",shot=False)]+M("m-law-again")+[T("m-contents"+x,id="menu-contents",wait=2,settle=2),B("Close","c",wait=2,shot=False)]+M("m-law-third")+[T("m-map"+x,id="menu-map",wait=2,settle=2),B("Close","c",wait=2,shot=False)]+M("m-law-fourth")+[T("m-settings"+x,id="menu-settings",wait=2,settle=2),ROOT])
    a+=[B("Menu","m",shot=False),T("m-about-row"+x,id="menu-about",wait=2,settle=2.5,shot=False),HAS("m-about-open"+x,has="Artificial Minds is an illustrated and interactive guide"),ROOT]
    a+=[ROOT,B("Menu","m",shot=False,settle=1.5),{"do":"tap","type":"field","name":"m-field"+x,"settle":1.2},TYPE("mem","m-typed"+x),ROOT]
    a+=OPENP("10","m-lens"+x) if False else []
    return a
ROWLESS=lambda st: st
P["menu14"]=[{"se":menu14(),"pro":menu14(),"ipad":loose(menu14())},{"se":AX5+menu14("-b")}]
P["menu14b"]=[{"ipad":quiet(P["menu14"][0]["ipad"]),"se":quiet(P["menu14"][1]["se"])}]
FILM=lambda n: {"do":"film","name":n,"shot":False,"settle":0.8}; CUT={"do":"cut","name":"cut","shot":False,"settle":0.3}
def icons(x=""):
    q=lambda s,n,**k: dict(s,settle=1.3,shot=False,**k)
    a=[ROOT,tab("Home","h",shot=False),FILM("home-ink-tabs"+x)]+[tab(t,"ink-"+t.lower()+x,shot=False) for t in ("Latest","Gallery","Experiments","Home","Latest","Home")]+[CUT]
    a+=[FILM("home-ink-menu"+x),B("Menu","ink-menu"+x,settle=1.5,shot=False),T("ink-gear"+x,id="menu-settings",settle=2,shot=False),CUT,S("ink-settings"+x),FILM("home-ink-rows"+x),T("ink-privacy"+x,has="Privacy policy",hit=True,settle=2.5,shot=False),CUT,S("ink-privacy-open"+x),ROOT]
    a+=[ROOT,tab("Home","h",shot=False),T("ink-card"+x,id="band-4",wait=3,settle=1.8),FILM("home-ink-read"+x),T("ink-read"+x,id="open-card-read",wait=2,settle=3,shot=False),CUT,S("ink-reader"+x),FILM("home-ink-contents"+x),B("Contents","ink-contents"+x,settle=2,wait=3,shot=False),CUT,S("ink-contents-open"+x),B("Close","c",wait=2,shot=False),ROOT]
    a+=[ROOT,B("Search","ink-search"+x,settle=1.6),FIELD,FILM("home-ink-lens"+x),TYPE("mem","ink-mem"+x,settle=1.5,shot=False),TYPE("zq","ink-none"+x,settle=2.5,shot=False),CUT,S("ink-lens-end"+x),{"do":"clear","n":12,"name":"c","shot":False},ROOT]
    a+=[tab("Gallery","g",shot=False),T("ink-viewer"+x,id="gallery-today",wait=3,settle=3),FILM("viewer-ink-arrows"+x),T("ink-back"+x,has="Picture 87",type="button",wait=2,settle=1.6,shot=False),T("ink-next"+x,has="Picture 88",type="button",wait=2,settle=1.6,shot=False),CUT,ALL("ink-viewer-labels"+x),ROOT]
    a+=[B("Menu","ink-corner"+x,settle=1.8),ROOT]
    a+=[ROOT,tab("Home","h",shot=False),B("Menu","m",shot=False,settle=1.5),FILM("home-ink-more"+x),T("ink-more"+x,id="menu-more",wait=2,settle=1.8,shot=False),CUT,S("ink-more-open"+x),ROOT]
    a+=[FILM("home-ink-share"+x),B("Share","ink-share"+x,settle=1.5,shot=False),T("ink-share-shut"+x,id="share-close",wait=2,settle=1.5,shot=False),CUT,ROOT]
    a+=OPENP("2b","ink-law"+x)+IN("ink-law"+x,[FILM("home-ink-back"+x),T("ink-logo"+x,id="reader-home",wait=2,settle=2,shot=False),CUT,S("ink-logo-home"+x)])
    a+=[ROOT,tab("Home","h",shot=False),FILM("home-ink-logo"+x),T("ink-title"+x,id="bar-title",wait=2,settle=1.5,shot=False),CUT]
    a+=[tab("Gallery","g",shot=False),T("ink-v2"+x,id="gallery-today",wait=3,settle=3,shot=False),B("More","mo",settle=1.2,shot=False),FILM("viewer-ink-save"+x),B("Save to Photos","ink-save"+x,settle=2.2,shot=False),SB(T("ink-allow"+x,id="kTCCServicePhotosAdd-allow-button",type="button",wait=2,settle=2,shot=False)),CUT,S("ink-saved"+x),ROOT]
    return a
P["icons"]=[{"pro":[LAUNCH("i-open")]+icons(),"se":[LAUNCH("i-open")]+icons()},{"pro":[HOST("motion","reduced"),LAUNCH("i-still")]+icons("-still"),"se":[HOST("motion","reduced"),LAUNCH("i-still")]+icons("-still")}]
def arrows(x=""):   # the viewer's two arrows and Search in the bar, day 84
    a=[ROOT,tab("Gallery","g",shot=False),T("ar-viewer"+x,id="gallery-today",wait=3,settle=3),FILM("viewer-ink-arrows"+x),T("ar-back"+x,label="Picture 83",type="button",wait=2,settle=1.6,shot=False),T("ar-next"+x,label="Picture 84",type="button",wait=2,settle=1.6,shot=False),CUT,S("ar-end"+x),ROOT]
    a+=[ROOT,tab("Home","h",shot=False),FILM("home-ink-search"+x),B("Search","ar-search"+x,settle=1.6,shot=False),CUT,ROOT]
    a+=OPENP("2b","ar-law"+x)+IN("ar-law"+x,[B("Menu","ar-menu"+x,settle=1.8),FILM("home-ink-mcontents"+x),T("ar-contents"+x,id="menu-contents",wait=2,settle=2,shot=False),CUT,B("Close","c",wait=2,shot=False)])
    a+=[ROOT,tab("Gallery","g",shot=False),T("ar-v2"+x,id="gallery-today",wait=3,settle=3,shot=False),B("More","mo",settle=1.2,shot=False),FILM("viewer-ink-save2"+x),B("Save to Photos","ar-save"+x,settle=2.4,shot=False),SB(T("ar-allow"+x,id="kTCCServicePhotosAdd-allow-button",type="button",wait=2,settle=2,shot=False)),CUT,B("More","mo",settle=1.2,shot=False),FILM("viewer-ink-save3"+x),B("Save to Photos","ar-save3"+x,settle=2.4,shot=False),CUT,S("ar-saved"+x),ROOT]
    return a
P["arrows"]=[{"pro":[LAUNCH("a-open")]+arrows(),"se":[LAUNCH("a-open")]+arrows()},{"pro":[HOST("motion","reduced"),LAUNCH("a-still")]+arrows("-still"),"se":[HOST("motion","reduced"),LAUNCH("a-still")]+arrows("-still")}]
def step2(): return [LAUNCH("r2-open"),ROOT,tab("Home","r2-home",settle=1.5),T("r2-band",id="band-4",wait=3,settle=1.8),XY(0.5,0.45,"r2-card-tapped",settle=2.5),HAS("r2-in-reader",id="reader-home"),T("r2-logo",id="reader-home",wait=3,settle=1.8),HAS("r2-card-shut",id="open-card-line"),tab("Latest","r2-latest",shot=False),T("r2-title",id="bar-title",wait=2,settle=1.5)]
def marker(): return [ROOT,tab("Experiments","e",shot=False)]+EXP("Where the Light Begins","r9d")+IN("r9d",[{"do":"until","label":"Crow","name":"r9d-column","shot":False},{"do":"dragel","label":"Crow","ox":-71,"oy":18,"dy":0.12,"name":"r9d-line","settle":1.5},{"do":"until","has":"Marker for artificial","type":"slider","name":"r9d-found","max":4,"from":0.5,"to":0.35,"shot":False},{"do":"dragel","has":"Marker for artificial","type":"slider","dy":-0.2,"name":"r9d-marker","settle":1.5}])
def wid():
    a=[x for x in rev5()[3]["all"]]; n=[x.get("name") for x in a]; i,j=n.index("r10-home"),n.index("r10-large")
    b=[dict(x,name=x["name"].replace("r10","r10b"),shot=x["name"] in ("r10-ours","r10-small","r10-medium","r10-large")) for x in a[i:j+1]]
    k=[x["name"] for x in b].index("r10b-small"); return [ROOT]+b[:k]+[S("r10b-wait-%d"%m,settle=3) for m in range(4)]+b[k:]
P["last3"]=[{d:[LAUNCH("m-open")]+marker()+wid() for d in ("pro","se")}]
def wid2(x):
    b=[y for y in wid() if y.get("name","")!="r10b-large"]; k=[y.get("name") for y in b].index("r10b-wait-3"); 
    b=[dict(y,name=y.get("name","root")+x) for y in b[1:k+1]]
    swipe=lambda n:SB({"do":"drag","x1":0.8,"y1":0.5,"x2":0.2,"y2":0.5,"seconds":0.25,"hold":0,"name":n,"settle":4})
    return b+[S("wm"+x+"-%d"%m,settle=6) for m in range(3)]+[dict(HOST("widgetlog","preview"+x),name="log-p"+x),S("after"+x,settle=8)]+[SB(T("placed"+x,has="Add Widget",type="button",wait=3,settle=4)),{"do":"home","name":"h"+x,"settle":3}]+[S("on"+x+"-%d"%m,settle=5) for m in range(3)]+[dict(HOST("widgetlog","placed"+x),name="log-o"+x),S("on-after"+x,settle=8)]
P["wid"]=[{d:[LAUNCH("w-open"),S("w-first",settle=8),ROOT]+wid2("-a")+[LAUNCH("w-again"),ROOT,tab("Gallery","g"),S("w-g",settle=6)]+[{"do":"home","name":"home2","settle":5}]+wid2("-b") for d in ("sea","seb","proa")}]
def wid3(n,x):
    b=[dict(y,name=y.get("name","root")+x) for y in wid()[1:]]; k=[y["name"] for y in b].index("r10b-wait-0"+x); b=b[:k+1]
    b+=[SB({"do":"drag","x1":0.8,"y1":0.5,"x2":0.2,"y2":0.5,"seconds":0.25,"hold":0,"name":"next%d"%m+x,"settle":4}) for m in range(n)]+[S("size"+x,settle=6)]
    return b+[SB(T("placed"+x,has="Add Widget",type="button",wait=3,settle=4)),{"do":"home","name":"h"+x,"settle":3},S("on"+x,settle=8),S("on2"+x,settle=8),dict(HOST("widgetlog","w"+x),name="log"+x),S("on3"+x,settle=6)]
P["wid3"]=[{"sea":[LAUNCH("w"),S("w1",settle=5),ROOT]+wid3(1,"-medium"),"seb":[LAUNCH("w"),S("w1",settle=5),ROOT]+wid3(2,"-large"),"mini":[LAUNCH("w"),S("w1",settle=5),ROOT]+wid3(0,"-mini"),"ipad":[LAUNCH("w"),S("w1",settle=5),ROOT]+wid3(0,"-ipad")}]
P["last2"]=[{d:step2()+marker()+r[d]+wid() for d in r} for r in P["arrows"][:1]]+P["arrows"][1:]
def newmenu(st):   # since h14 the Menu shows four cards; the others come after Load more
    out=[]
    for x in st:
        if x.get("name","").startswith("menu-to-") and x["name"][8:] not in ("1","2a","2b","3"): out.append(T("menu-all",id="menu-more",wait=1.5,shot=False,settle=0.8))
        out.append(x)
        if x.get("name")=="r5-menu-list": out.append(T("r5-more",id="menu-more",wait=2,settle=1.5))
    return out
P["last6"]=[{"se":newmenu(r["all"]),"pro":newmenu(r["all"])} for r in rev5()]
GAPS=[0.03,0.1,0.2,0.35,0.5,0.7,1.0]
def flicks(k0,i,count,skip=0):
    a=[LAUNCH("open-%d"%k0)]
    for n in range(count):
        g="k%d"%(k0+n); a+=OPENP(i,g,shot=False)+IN(g,([FILM("home-flick-%d"%(k0+n))] if n in (3,5) else [])+[{"do":"flicktap","name":g+"-tap","gap":GAPS[(n+skip)%len(GAPS)],"settle":0.3}]+([CUT] if n in (3,5) else [])+[T(g+"-second",label="Load more",type="button",wait=0.4,settle=1,shot=False)])
    g="p%d"%k0; a+=OPENP(i,g,shot=False)+IN(g,[GO(g+"-go",taps=1) if False else {"do":"fling","times":45,"name":"f","shot":False,"settle":2},FILM("home-probe-%d"%k0)]+[{"do":"probe","name":g+"-probe-%d"%j,"shot":False,"settle":1.2} for j in range(3)]+[CUT])
    return a
P["flick"]=[{"sea":newmenu(flicks(700,"5",14)),"seb":newmenu(flicks(800,"3",14,3))}]
P["rest5"]=[{"sea":AX5+[LAUNCH("big")]+newmenu(bigread(["6a"])),"ipad":loose(quiet([LAUNCH("m")]+menu14()))},{"sea":bigexps(12)+quiet(voiceexps("-big")),"ipad":loose(quiet(newmenu(voicepages(["6a","6b","7"],"-i")+voiceexps("-i"))))}]
W0=lambda: [LAUNCH("w"),S("w1",settle=5),ROOT]
P["wid4"]=[{"sea":W0()+wid3(0,"-small")+wid3(1,"-medium"),"proa":W0()+wid3(0,"-small")+wid3(1,"-medium"),"mini":W0()+wid3(0,"-small")+wid3(1,"-medium"),"seb":W0()+wid3(2,"-large")}]
def swapout(a,first,last,new):
    n=[x.get("name") for x in a]; i=n.index(first); j=len(n)-1-n[::-1].index(last); return a[:i]+new+a[j+1:]
def fresh(ox):
    a=[LAUNCH("n-open"),ROOT,tab("Gallery","g",shot=False),{"do":"until","label":"Eight Hundred Years on One Stone","type":"button","name":"n-found","max":6,"shot":False,"settle":2},FILM("viewer-n-open"),T("n-picture",label="Eight Hundred Years on One Stone",type="button",wait=3,settle=2.5,shot=False),CUT,ALL("n-viewer")]
    a+=[FILM("viewer-n-grip"),{"do":"dragel","id":"viewer-line","ox":ox,"dx":0.3,"name":"n-grip","settle":2.5,"shot":False},CUT,S("n-gripped"),FILM("viewer-n-close"),T("n-closed",id="viewer-close",wait=2,settle=2.5,shot=False),CUT,S("n-back")]
    a+=[{"do":"fling","times":3,"name":"n-far","shot":False,"settle":1.5},B("Menu","n-menu-far",settle=2),T("n-top",id="menu-top",wait=2,settle=2.5),ROOT]
    a+=[tab("Home","h",shot=False),B("Menu","m",shot=False,settle=1.5),T("n-about",id="menu-about",wait=2,settle=3,shot=False),B("Menu","n-about-menu",wait=3,settle=2,shot=False),HAS("n-no-about-row",id="menu-about"),B("Close","c",wait=2,shot=False),ROOT]
    return a
def final():
    R=[r["all"] for r in rev5()]
    R[0]=swapout(R[0],"r2-open","r2-card-shut",step2()); R[2]=R[2][:[x.get("name") for x in R[2]].index("r9b-open")-2]+marker()
    return R
P["final"]=[{"se":newmenu(r),"pro":newmenu(r)} for r in final()]+[{"se":fresh(-140),"pro":fresh(-152)}]
def ends(ids): return [LAUNCH("a-open"),ROOT,tab("Gallery","g",shot=False),T("still-point-open",has="About Still Point",wait=2,settle=2),T("still-point-shut",has="About Still Point",wait=2,settle=1.5)]+newmenu(sum([OPENP(i,"a"+i)+IN("a"+i,[DOWN("a%s-d%d"%(i,k),settle=1.2) for k in (1,2)]+[END("a%s-end"%i),T("a%s-last"%i,label="Artificial Minds",type="link",wait=2,settle=2)]) for i in ids],[]))
P["ends"]=[{"se":ends(TWELVE[1:7]),"pro":ends(TWELVE[7:])},{"se":ends(TWELVE[7:]),"pro":ends(TWELVE[1:7])}]
if __name__=="__main__":
    R=P[sys.argv[1]]; out=sys.argv[2]; os.makedirs(out,exist_ok=True)
    for f in os.listdir(out): os.remove(out+"/"+f)
    for i,d in enumerate(R+[{"end":[]}],1): json.dump(d,open(f"{out}/{i}.json","w"),indent=0)
    print([{k:len(v) for k,v in r.items()} for r in R])
