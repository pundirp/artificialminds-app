"""The walk of brief 9. python3 walk9.py PLAN OUTDIR"""
import json,sys,os; sys.path.insert(0,__file__.rpartition('/')[0] or '.')
import walk8; from walk8 import *
P={}
FRESH=SWAP("this",True)
SET=lambda s: dict(s,**{"in":"settings"})
GAL2=[ROOT,tab("Gallery","g1",shot=False),tab("Gallery","g2",shot=False,settle=1.5)]
def galturn(n,x=""):   # the Gallery's place after turns, from n screens down
    g="t%d"%n
    a=GAL2+[DOWN(g+"-d%d"%k+x,shot=False,settle=1.3) for k in range(n)]+[S(g+"-0"+x,settle=1),LIST(g+"-0-l"+x)]
    for k,to in enumerate(("left","portrait","right","portrait")): a+=[dict(ROT(to,g+"-%d-%s"%(k+1,to)+x),settle=2.5)]+([LIST(g+"-%d-l"%(k+1)+x)] if to=="portrait" else [])
    return a+AGAIN(g+"-start"+x)
def cures(gal=(1,3,9),ipad=False):
    a=[]
    if ipad!="duo": a+=clock8()
    a+=[LAUNCH("gal")]
    for n in gal: a+=galturn(n)
    return a
WIN=[dict({"do":"home"},name="w-home",settle=2,shot=False),SET({"do":"openapp","name":"w-settings","settle":2.5}),SET(LIST("w-settings-l")),SET(T("w-multi",has="Multitasking",wait=3,settle=2)),SET(LIST("w-multi-l"))]
P["cures"]=[{"se":cures(),"pro":cures(),"duo":[FRESH]+cures(ipad="duo"),"ipad":loose(cures(ipad=True))+WIN}]
# 2. the eleven steps on an iPad, each on a fresh install, by their own words
def NEW(n): return [FRESH,LAUNCH(n+"-first-open",settle=5)]
HM=lambda n="h": [ROOT,tab("Home",n,shot=False)]
BAND=lambda k,n,**kw: T(n,id="band-%d"%k,wait=4,settle=1.8,**kw)
CARD=lambda n: T(n,id="open-card-read",wait=3,settle=3)
def OPENB(k,n,g): return HM()+[{"do":"until","id":"band-%d"%k,"name":"b","max":6,"from":0.7,"to":0.45,"shot":False},BAND(k,n+"-card"),dict(CARD(n+"-open"),need=True,group=g)]
SHUTS=T("shs",id="share-close",wait=2,shot=False,settle=1.2)
MARK=[{"do":"until","label":"Crow","name":"cr","shot":False}]
def light(n): return EXP("Where the Light Begins",n)+IN(n,[S(n+"-top",settle=1.5),{"do":"until","label":"Crow","name":n+"-column","from":0.65,"to":0.45},LIST(n+"-l"),{"do":"dragel","has":"The line where experience","type":"slider","dy":0.12,"name":n+"-line","settle":1.5},{"do":"dragel","has":"Marker for artificial","type":"slider","dy":-0.2,"name":n+"-marker","settle":1.5},LIST(n+"-l2"),DOWN(n+"-lower")])
def st(x=""):
    r={}
    r[1]=NEW("r1"+x)+[{"do":"launch","args":["-uiTestingOffline"],"name":"r1-airplane"+x,"settle":4}]+OPENB(3,"r1-essay"+x,"r1"+x)+IN("r1"+x,[DOWN("r1-essay-down"+x)])+EXP("The Mirror Search","r1x"+x)+IN("r1x"+x,[T("r1-exp-begun"+x,label="Begin",settle=1.5)])+HM()+[B("Search","r1-search"+x,settle=1.5),FIELD,TYPE("memory\n","r1-search-typed"+x),T("r1-search-open"+x,id="search-row",settle=3),ROOT,ROOT]
    r[2]=NEW("r2"+x)+HM("r2-home"+x)+[BAND(4,"r2-band"+x),LIST("r2-card-l"+x),T("r2-card-tapped"+x,id="open-card-line",wait=2,settle=3),HAS("r2-in-reader",id="reader-home"),T("r2-logo"+x,id="reader-home",wait=3,settle=1.8),HAS("r2-card-shut",id="open-card-line"),tab("Latest","r2-latest"+x),T("r2-title"+x,id="bar-title",wait=2,settle=1.5)]
    g="r3"+x
    r[3]=NEW("r3"+x)+[ROOT,B("Menu","m",shot=False),SEE("2b"),T("r3-law"+x,id="tile-2b",settle=3,need=True,group=g,hit=True)]+IN(g,[LIST("r3-law-l"+x),HAS("r3-no-arrow",id="reader-back"),DOWN("r3-down-1"+x),DOWN("r3-down-2"+x),HAS("r3-bar-while-down",id="reader-home"),NUDGE("r3-up"+x),HAS("r3-bar-after-up",id="reader-home"),B("Contents","r3-contents"+x,settle=1.6,wait=3),LIST("r3-contents-l"+x),B("Contents","r3-contents-again"+x,settle=1.6,wait=2),BACK("r3-edge-swipe"+x),HAS("r3-gone",id="reader-home")])
    r[3]+=[ROOT,B("Search","s",shot=False,settle=1.5),FIELD,TYPE("octopus","t",shot=False),T("r3-from-search"+x,id="search-row",settle=3.5),HAS("r3-arrow",id="reader-back"),T("r3-arrow-tapped"+x,id="reader-back",wait=2,settle=2),ROOT]
    g="r4"+x
    r[4]=NEW("r4"+x)+[B("Share","r4-tab-share"+x,settle=1.6,wait=3),SHUTS]+OPENB(3,"r4-essay"+x,g)+IN(g,[B("Share","r4-share"+x,settle=1.6),LIST("r4-share-l"+x),B("Copy link","r4-copied"+x,settle=0.6),SHUTS,B("Share","sa",settle=1.5,shot=False),B("More options","r4-more"+x,settle=3),{"do":"unshare","name":"away"}])
    r[4]+=OPENP("2b",g+"b",shot=False)+IN(g+"b",[END("r4-end"+x),{"do":"until","has":"Share this article","dir":"down","name":"r4-end-share"+x,"max":10,"from":0.35,"to":0.6},T("r4-end-panel"+x,has="Share this article",wait=2,settle=1.6),SHUTS])+EXP("The Mirror Search",g+"x",shot=False)+IN(g+"x",[B("Share","r4-exp-share"+x,settle=1.6,wait=3),SHUTS])
    r[5]=NEW("r5"+x)+HM()+[B("Menu","r5-menu"+x,settle=1.8),LIST("r5-menu-l"+x),{"do":"until","id":"menu-more","name":"r5-more-seen"+x,"max":4,"from":0.62,"to":0.42,"shot":False},T("r5-more"+x,id="menu-more",wait=2,settle=1.8),W("r5-all"+x,max=4),LIST("r5-all-l"+x),ROOT,B("Menu","m",shot=False),B("Full site map","r5-map"+x,settle=1.8,wait=3),W("r5-map"+x,max=3),ROOT,B("Menu","m",shot=False),T("ab",id="menu-about",wait=2,settle=2.5,shot=False),HAS("r5-about-open",has="Artificial Minds is an illustrated and interactive guide"),ROOT]
    r[6]=NEW("r6"+x)+HM()+[B("Menu","m",shot=False),T("r6-settings"+x,id="menu-settings",settle=1.8),LIST("r6-l"+x)]+[SLIDE("r6-stop-3"+x,stop=3),SLIDE("r6-stop-1"+x,stop=1),SLIDE("r6-small"+x,"small"),VALUE("r6-keep-before","keep-gallery"),T("r6-keep-on"+x,id="keep-gallery",settle=1),VALUE("r6-keep-after","keep-gallery"),WAIT(10),S("r6-kept"+x),HAS("r6-send",has="Send a message"),HAS("r6-about-row",has="About Artificial Minds"),T("r6-privacy"+x,has="Privacy policy",settle=3),BACK("r6-privacy-back"+x),ROOT]
    r[7]=NEW("r7"+x)+HM()+[B("Search","r7-search"+x,settle=1.8),FIELD,TYPE("thermostat","r7-typed"+x,settle=1.8),LIST("r7-l"+x),T("r7-open"+x,id="search-row",settle=3.5),ROOT,ROOT]
    r[8]=NEW("r8"+x)+[tab("Gallery","r8-gallery"+x,settle=2.5),T("r8-about-still-point"+x,has="About Still Point",wait=2,settle=2),T("r8-about-shut"+x,has="About Still Point",wait=2,settle=1.5),SEEN,T("r8-picture"+x,label="Eight Hundred Years on One Stone",type="button",settle=3),LIST("r8-l"+x),T("r8-note"+x,id="viewer-about",wait=2,settle=1.5),T("ns",id="viewer-about",wait=2,settle=1,shot=False),B("More","r8-more"+x,settle=1.2),LIST("r8-more-l"+x),B("Copy link","r8-copied"+x,settle=0.6),B("More","mm",settle=1.2,shot=False),B("Save to Photos","r8-save"+x,settle=2.5),SB(T("r8-allowed"+x,id="kTCCServicePhotosAdd-allow-button",type="button",wait=3,settle=0.8)),S("r8-saved"+x,settle=1.5),B("More","mm3",settle=1.2,shot=False),B("Share","r8-share"+x,settle=3),{"do":"unshare","name":"away"},ROOT]
    r[9]=NEW("r9"+x)+light("r9"+x)
    hold={"do":"pressxy","x":0.5,"y":0.7,"seconds":2.2,"name":"r10-held"+x,"settle":1.5}; sw=lambda n: SB({"do":"drag","x1":0.62,"y1":0.5,"x2":0.38,"y2":0.5,"seconds":0.25,"hold":0,"name":n,"settle":3})
    r[10]=NEW("r10"+x)+[ROOT,WAIT(5),{"do":"home","name":"r10-home"+x,"settle":2},SB(hold),SB(T("r10-edit"+x,label="Edit",type="button",wait=3,settle=1.5)),SB(T("r10-add"+x,label="Add Widget",type="button",wait=3,settle=3)),SB(T("r10-field"+x,type="search",wait=4,settle=1.5)),SB(TYPE("Artificial","r10-typed"+x,settle=2.5)),SB(T("r10-ours"+x,has="Artificial Minds",wait=4,settle=4)),SB(LIST("r10-l"+x)),sw("r10-medium"+x),sw("r10-large"+x),sw("r10-more"+x),SB(T("r10-placed"+x,has="Add Widget",type="button",wait=3,settle=4)),SB(T("r10-done"+x,label="Done",type="button",wait=3,settle=2)),SB(S("r10-on-screen"+x,settle=5))]
    r[11]=NEW("r11"+x)+[ROOT,WAIT(12),{"do":"home","name":"r11-home"+x,"settle":2},SB({"do":"drag","x1":0.5,"y1":0.45,"x2":0.5,"y2":0.75,"seconds":0.3,"hold":0,"name":"r11-pulled"+x,"settle":2}),SP(TYPE("Aldous Finch","r11-typed"+x,settle=5)),SP(LIST("r11-l"+x)),SP(CELL("r11-ours"+x,"Aldous Finch")),{"do":"frames","name":"r11-then"+x,"settle":1},CRASHES("st"+(x or "-up"))]
    return r
U=st(); X=st("-side")
P["review"]=[{k:loose(sum([U[i] for i in ids],[])) for k in ("ipad","mini")} for ids in ((1,2,3),(4,5,6),(7,8,9),(10,11))]+[{k:loose([ROT("left","side")]+sum([X[i] for i in ids],[])+[ROT("portrait","up",shot=False)]) for k in ("ipad","mini")} for ids in ((1,2,3),(4,5,6),(7,8,9))]
def clock9(x="",deep=2):   # Home far down, the clock, then a turn and a start
    d=lambda n: [{"do":"drag","y1":0.75,"y2":0.3,"seconds":0.5,"hold":0.2,"name":n+"-%d"%i+x,"settle":1.5,"shot":i==deep} for i in range(1,deep+1)]
    a=[Q(ROOT),Q(tab("Home","h"))]+d("c-down")+[CLOCK("c-clock"+x,settle=3)]+AGAIN("c-start"+x)+[Q(tab("Home","h"))]+d("c-down2")+[CLOCK("c-clock2"+x,settle=3),dict(ROT("portrait" if x else "left","c-turn1"+x),settle=2.5),dict(ROT("left" if x else "portrait","c-turn2"+x),settle=2.5)]+AGAIN("c-turned-start"+x)
    return a+d("c-down3")+AGAIN("c-kept-start"+x)
# 4. every page from its top to its end
def page(i,x="",most=150): return newmenu(OPENP(i,NAMES[i]+x))+IN(NAMES[i]+x,[LIST(NAMES[i]+"-l"+x),W(NAMES[i]+x,max=most)])
P["review"][0]["se"]=[FRESH,LAUNCH("se-open",settle=4)]+clock9()+page("2a")
for k,ids in enumerate((("2b",),("3",),("6a","10"),("4",),("5",),("6b",)),1): P["review"][k]["se"]=[LAUNCH("se-%d"%k)]+sum([page(i) for i in ids],[])
P["review"][4]["ipad"]=[ROT("left","sc"),LAUNCH("side-clock",settle=4)]+loose(clock9("-side"))+P["review"][4]["ipad"]
P["review"][4]["mini"]=[ROT("left","sc"),LAUNCH("side-clock",settle=4)]+loose(clock9("-side"))+P["review"][4]["mini"]
# 3. the iPad as people use it
RSZ=lambda n,w,h,**k: dict({"do":"resize","w":w,"h":h,"name":n,"settle":2},**k)
ARR=lambda n,to,**k: dict({"do":"arrange","to":to,"name":n,"settle":2},**k)
KEY=lambda n,*c,**k: dict({"do":"key","codes":list(c),"name":n,"settle":0.8,"ask":True},**k)
TAB,ESC,RET,SPC,RT,LF,DN,UPK,PGD=43,41,40,44,79,80,81,82,78
FULL=RSZ("full",2000,2000)
BESIDE=[SET({"do":"openapp","name":"beside","settle":2,"shot":False}),{"do":"front","name":"front","settle":1.5,"shot":False}]
def tour9(x):   # every screen in the window as it stands
    g="u"+x
    a=[ROOT,tab("Home","u-home"+x,settle=1.8),{"do":"until","id":"band-3","name":"b","max":6,"from":0.7,"to":0.45,"shot":False},BAND(3,"u-card"+x),dict(CARD("u-essay"+x),need=True,group=g)]
    a+=IN(g,[HAS("u-bar",id="reader-home"),DOWN("u-essay-1"+x),NUDGE("u-essay-2"+x),B("Contents","u-contents"+x,settle=1.6,wait=2),B("Contents","u-contents-2"+x,settle=1.4,wait=1),B("Share","u-share"+x,settle=1.6,wait=2),SHUTS,B("Menu","u-emenu"+x,settle=1.6,wait=2),T("sm",label="Close",wait=2,shot=False,settle=1),T("u-logo"+x,id="reader-home",wait=2,settle=1.8),HAS("u-logo-went-home",id="reader-home")])
    a+=[ROOT,tab("Latest","u-latest"+x),tab("Gallery","u-gallery"+x,settle=2),T("u-picture"+x,id="gallery-today",wait=2,settle=2.5),T("u-note"+x,id="viewer-about",wait=1.5,settle=1.4),B("More","u-pmore"+x,settle=1.2),T("vc",id="viewer-close",wait=2,shot=False,settle=1.5),ROOT,tab("Experiments","u-exp"+x)]
    a+=[ROOT,tab("Home","h",shot=False),B("Search","u-search"+x,settle=1.6),FIELD,TYPE("memory","u-typed"+x,settle=1.6),T("u-result"+x,id="search-row",settle=3),HAS("u-arrow",id="reader-back"),T("u-arrow-tapped"+x,id="reader-back",wait=2,settle=1.8),ROOT,B("Menu","u-menu"+x,settle=1.6),T("u-settings"+x,id="menu-settings",settle=1.6),SLIDE("u-size"+x,stop=2),SLIDE("u-size0"+x,stop=0),ROOT]
    return a
def sizes(n,steps_before,x=""):   # one screen, and the window made narrow, wide and full again while it stands
    return steps_before+[S(n+"-0"+x),RSZ(n+"-narrow"+x,420,900),RSZ(n+"-mid"+x,640,900),RSZ(n+"-wide"+x,930,1000),dict(FULL,name=n+"-full"+x)]
def resizes():
    a=[LAUNCH("z-open",settle=4),dict(FULL,shot=False)]
    a+=sizes("z-home",[ROOT,tab("Home","h",shot=False),BAND(9,"z-card9")])
    a+=sizes("z-essay",OPENP("2b","z")+[DOWN("d%d"%k,shot=False) for k in range(6)])+[ROOT]
    a+=sizes("z-gallery",[ROOT,tab("Gallery","g",shot=False),tab("Gallery","g",shot=False)]+[DOWN("d%d"%k,shot=False) for k in range(3)])
    a+=sizes("z-picture",[SEEN if False else T("z-pic",id="gallery-today",wait=2,settle=2.5,scroll=True),T("i",id="viewer-about",wait=1.5,shot=False)])+[T("vc",id="viewer-close",wait=2,shot=False,settle=1.5),ROOT]
    a+=sizes("z-search",[ROOT,tab("Home","h",shot=False),B("Search","s",shot=False),FIELD,TYPE("memory","t",shot=False)])+[ROOT]
    a+=sizes("z-settings",[B("Menu","m",shot=False),T("st",id="menu-settings",settle=1.6,shot=False)])+[ROOT]
    a+=sizes("z-exp",EXP("Where the Light Begins","zx")+MARK)+[ROOT]
    return a
P["window"]=[{k:loose([LAUNCH("n-open",settle=4)]+BESIDE+[RSZ("n-small",380,500),ARR("n-half","Left")]+tour9("-half")) for k in ("ipad","mini")},
 {k:loose([LAUNCH("n2-open",settle=4),RSZ("n-tiny",380,500)]+tour9("-tiny")) for k in ("ipad","mini")},{k:loose(resizes()) for k in ("ipad","mini")}]
def keysk(x=""):
    k=lambda n,*c,**q: KEY("k-"+n+x,*c,**q)
    a=[LAUNCH("k-open"+x,settle=4),ROOT,tab("Home","h",shot=False)]
    a+=[k("home-tab1",TAB),k("home-tab2",TAB),k("home-tab3",TAB),k("home-down",DN),k("home-down2",DN),k("home-space",SPC,settle=2),k("home-ret",RET,settle=3),k("home-esc",ESC,settle=2),ROOT]
    a+=OPENP("2b","ke"+x)+[k("essay-space",SPC),k("essay-space2",SPC),k("essay-shiftspace",225,SPC),k("essay-down",DN),k("essay-pgdn",PGD),k("essay-tab1",TAB),k("essay-tab2",TAB),k("essay-tab3",TAB),k("essay-tab4",TAB),B("Contents","kc",wait=2,shot=False),B("Menu","kem",wait=2,settle=1.5),k("essay-menu-esc",ESC,settle=1.5),k("essay-esc",ESC,settle=2),HAS("k-left-essay",id="reader-home"),ROOT]
    a+=[tab("Gallery","g",shot=False),k("gal-tab1",TAB),k("gal-tab2",TAB),k("gal-right",RT),k("gal-down",DN),k("gal-space",SPC,settle=2),T("k-pic"+x,id="gallery-today",wait=2,settle=2.5),k("pic-right",RT,settle=1.5),k("pic-left",LF,settle=1.5),k("pic-tab",TAB),k("pic-tab2",TAB),k("pic-space",SPC,settle=1.5),k("pic-esc",ESC,settle=2),ROOT]
    a+=[tab("Home","h",shot=False),B("Search","ks",shot=False,settle=1.6),FIELD,TYPE("memory","t",shot=False),k("search-tab",TAB),k("search-tab2",TAB),k("search-down",DN),k("search-down2",DN),k("search-ret",RET,settle=3),k("search-esc",ESC,settle=2),ROOT]
    a+=[B("Menu","m",shot=False),T("st",id="menu-settings",settle=1.6,shot=False),k("set-tab1",TAB),k("set-right",RT),k("set-tab2",TAB),k("set-space",SPC),k("set-tab3",TAB),k("set-tab4",TAB),k("set-esc",ESC,settle=1.5),ROOT]
    a+=[tab("Experiments","e",shot=False),k("exp-tab1",TAB),k("exp-down",DN),k("exp-ret",RET,settle=2.5)]+EXP("Where the Light Begins","kx"+x)+[k("light-tab1",TAB),k("light-tab2",TAB),k("light-down",DN),k("light-tab3",TAB),k("light-up",UPK),k("light-esc",ESC,settle=2),ROOT]
    return a
AC=lambda has,n,**k: SET(T(n,has=has,wait=3,settle=1.6,**k))
FKA=[SET({"do":"openapp","name":"fk-settings","settle":2}),AC("Accessibility","fk-acc"),SET({"do":"until","has":"Keyboards","name":"fk-u","max":6,"from":0.7,"to":0.45,"shot":False}),AC("Keyboards","fk-kb"),AC("Full Keyboard Access","fk-fka"),AC("Full Keyboard Access","fk-on",type="switch"),{"do":"front","name":"fk-front","settle":1.5}]
HV=lambda n,**k: dict({"do":"hover","name":n,"settle":0.9},**k)
def pointer():
    a=[LAUNCH("m-open",settle=4),ROOT,tab("Home","h",shot=False),HV("m-band",id="band-5"),HV("m-band2",id="band-8"),HV("m-tab",label="Latest"),HV("m-menu",label="Menu"),HV("m-click",id="band-7",click=True,settle=1.8),HV("m-read",id="open-card-read"),HV("m-read-click",id="open-card-read",click=True,settle=3)]
    a+=[{"do":"wheel","dy":-500,"name":"m-wheel","settle":1.2},{"do":"wheel","dy":-900,"name":"m-wheel2","settle":1.2},HV("m-contents",label="Contents"),{"do":"wheel","dy":300,"name":"m-wheel-up","settle":1.2},HV("m-logo",id="reader-home",click=True,settle=2),ROOT]
    a+=[tab("Gallery","g",shot=False),{"do":"wheel","dy":-600,"name":"m-gwheel","settle":1.2},{"do":"hover","x":0.4,"y":0.5,"name":"m-gpic","settle":1},{"do":"hover","x":0.4,"y":0.5,"click":True,"name":"m-gpic-click","settle":2.5},HV("m-next",has="Next picture",click=True),HV("m-i",id="viewer-about",click=True),HV("m-x",id="viewer-close",click=True,settle=1.5),ROOT]
    a+=[tab("Experiments","e",shot=False),HV("m-exp",has="The Mirror Search"),HV("m-exp-click",has="The Mirror Search",click=True,settle=2.5),HV("m-begin",label="Begin",click=True),ROOT,B("Menu","m",shot=False),HV("m-tile",id="tile-2b"),HV("m-settings",id="menu-settings",click=True,settle=1.6),HV("m-keep",id="keep-gallery"),ROOT]
    return a
P["keys"]=[{k:loose(keysk()) for k in ("ipad","mini")},{"ipad":loose(pointer()),"mini":loose(pointer())},{"ipad":loose(FKA+keysk("-fka"))}]
def big135(x=""): return [ROOT,B("Menu","m",shot=False),T("xl-set"+x,id="menu-settings",settle=1.6),SLIDE("xl-3"+x,stop=3),ROOT]
LONG=lambda n,**k: W(n,**dict({"from":0.86,"to":0.17,"seconds":0.9,"settle":0.5},**k))   # about seven tenths of a screen a step
def pagew(i,x="",most=190): return newmenu(OPENP(i,NAMES[i]+x))+IN(NAMES[i]+x,[LONG(NAMES[i]+x,max=most)])
def expsw(x="",m=14): return sum([EXP(h,k+x)+IN(k+x,[S(k+x+"-first",settle=2),LONG(k+x,max=m)]) for h,k in (("The Mirror Search","x1"),("Human or Machine","x2"),("Grammar Trap","x3"),("Stitched Movie","x4"),("Where the Light Begins","x5"))],[])
pg=lambda *ids,x="": sum([pagew(i,x) for i in ids],[])
P["read2"]=[{"sea":[LAUNCH("a")]+pg("7"),"seb":[LAUNCH("a")]+pg("8"),"mini":[LAUNCH("a")]+pg("2a","2b")},{"sea":pg("9"),"seb":expsw(),"mini":pg("3","4","5")},{"sea":[S("rest")],"seb":[S("rest")],"mini":pg("6a","6b","7")},{"sea":[S("rest")],"seb":[S("rest")],"mini":pg("8","9","10")+expsw()}]
P["xl"]=[{"sea":[LAUNCH("a")]+big135()+pg("2a","2b","6a",x="-xl"),"seb":[LAUNCH("a")]+big135()+pg("8","10",x="-xl"),"sec":[LAUNCH("a")]+big135()+pg("4","6b",x="-xl")},{"sea":pg("3","5",x="-xl"),"seb":pg("7",x="-xl"),"sec":pg("9",x="-xl")}]
for k,i in enumerate(("7","8","9")): P["window"][k]["se"]=[LAUNCH("se-w%d"%k)]+pagew(i)
def light2(x=""):   # step 9 again: a finger on the dots of the line, on its handle, on a row, and the marker
    g="l9"+x; LN=dict(has="The line where experience",type="slider"); MK=dict(has="Marker for artificial",type="slider")
    st=lambda n: VALUE(n,"") if False else HAS(n,**LN)
    a=[LAUNCH("l9-open"+x)]+EXP("Where the Light Begins",g)+IN(g,[WAIT(1.5),{"do":"until","label":"Bee","name":g+"-col","from":0.65,"to":0.45,"max":4},HAS(g+"-at0",**LN),
      {"do":"dragel","dy":0.1,"name":g+"-dots","settle":1.2,**LN},HAS(g+"-at1",**LN),{"do":"dragel","label":"Crow","ox":-71,"oy":18,"dy":0.1,"name":g+"-knob","settle":1.2},HAS(g+"-at2",**LN),{"do":"dragel","dy":-0.08,"name":g+"-dots2","settle":1.2,**LN},HAS(g+"-at3",**LN),
      {"do":"until","has":"Marker for artificial","type":"slider","name":g+"-mk","max":5,"from":0.6,"to":0.4},{"do":"dragel","dy":-0.15,"name":g+"-marker","settle":1.5,**MK},LIST(g+"-l"),DOWN(g+"-low")])
    return a+[ROOT]
for k in ("ipad","mini","se"): P["window"][0][k]=loose(light2())+P["window"][0][k]
# 4. what a finger can do on the pages
RE=lambda n,**k: dict({"do":"reach","name":n,"shot":False,"settle":0.6},**k)
def RT_(n,**k): return [RE(n+"-r",**k),T(n,wait=2,settle=k.pop("st",1.4),hit=False,**{a:b for a,b in k.items() if a!="st"})]
BT=lambda l: dict(label=l,type="button")
def touch(x=""):
    P_={}
    g="tlaw"+x; P_["law"]=newmenu(OPENP("2b",g,shot=False))+IN(g,RT_("t-idaho"+x,**BT("Idaho"))+[LIST("t-law-l"+x),{"do":"drag","y1":0.4,"y2":0.75,"seconds":0.5,"hold":0.2,"name":"t-map"+x,"settle":1},XY(0.42,0.3,"t-map-tap"+x),XY(0.3,0.38,"t-map-tap2"+x),XY(0.62,0.42,"t-map-tap3"+x)]+RT_("t-ohio"+x,**BT("Ohio"))+RT_("t-fifty"+x,has="All 50 states, in a list")+[DOWN("t-fifty-2"+x)])
    g="ttod"+x; P_["toddler"]=newmenu(OPENP("3",g,shot=False))+IN(g,RT_("t-45"+x,label="45 million")+RT_("t-117"+x,label="11.7 trillion"))
    g="tlik"+x; L=["Passage B","Not sure","Run Pangram on Passage A","Run Pangram on Passage B"]
    P_["likely"]=newmenu(OPENP("4",g,shot=False))+IN(g,sum([RT_("t-lik%d"%i+x,has=l,type="button") for i,l in enumerate(L)],[])+[DOWN("t-lik-d"+x)]+RT_("t-sent"+x,has="That was, to be a steamboatman",type="button")+RT_("t-sep"+x,has="Separate Twain",type="button")+[DOWN("t-sep-d"+x)]+sum([RT_("t-lik%d"%(i+6)+x,has=l,type="button")+[DOWN("t-lik%d-d"%(i+6)+x)] for i,l in enumerate(["Run Pangram on the mixed","Humanize Passage A","Run Pangram on the rewrite of Passage A","Humanize the mixed","Run Pangram on the rewrite of the mixed"])],[])+RT_("t-move"+x,has="Next move",type="button")+[T("t-move2"+x,has="Next move",type="button",wait=1)]+RT_("t-moves"+x,has="Show all moves",type="button")+[UP("t-moves-u"+x),LIST("t-lik-l"+x)])
    g="ttal"+x; P_["talking"]=newmenu(OPENP("5",g,shot=False))+IN(g,RT_("t-clip"+x,has="The whole page at full size",type="link")+[S("t-clip-later"+x,settle=1),{"do":"drag","x1":0.7,"y1":0.6,"x2":0.3,"y2":0.35,"seconds":0.5,"name":"t-clip-moved"+x},B("Close","t-clip-shut"+x,wait=2)])
    g="tcan"+x; P_["canon"]=newmenu(OPENP("7",g,shot=False))+IN(g,RT_("t-fic"+x,**BT("Fiction"))+RT_("t-non"+x,**BT("Nonfiction"))+RT_("t-all"+x,**BT("All 50"))+RT_("t-book"+x,has="Open details for Exhalation")+[S("t-book-2"+x,settle=1),DOWN("t-book-d"+x),B("Close","t-book-shut"+x,wait=2)]+RT_("t-table"+x,has="See the full ranking as a table")+[DOWN("t-table-d"+x)])
    g="ttru"+x; P_["truck"]=newmenu(OPENP("8",g,shot=False))+IN(g,RT_("t-kimi"+x,**BT("Kimi K2"))+RT_("t-gemma"+x,**BT("Gemma 3"))+RT_("t-white"+x,**BT("Show the white text"))+RT_("t-deny"+x,**BT("Deny"))+RT_("t-approve"+x,**BT("Approve"))+[DOWN("t-approve-d"+x),LIST("t-truck-l"+x)])
    g="ttru"+x; 
    g="tfin"+x; P_["finch"]=newmenu(OPENP("6a",g,shot=False))+IN(g,sum([[{"do":"reach","has":"Drag the row sideways","nth":k,"first":True,"name":g+"-r%d"%k,"settle":0.8}]+[{"do":"drag","x1":0.85,"y1":0.33,"x2":0.15,"y2":0.33,"seconds":0.4,"hold":0,"name":g+"-row%d-%d"%(k,j),"settle":1.2} for j in (1,2,3)] for k in (0,1,2)],[]))
    return P_
def exper(x=""):   # each experiment to its end
    a=EXP("The Mirror Search","e1"+x)+IN("e1"+x,[T("e1-begun"+x,label="Begin")]+[B("Continue","e1-c%d"%i+x,shot=i in (1,8),settle=1.2,wait=30) for i in range(9)]+[T("e1-field"+x,has="One line",type="field",wait=8,settle=1.5),TYPE("a small hum behind the words","e1-typed"+x),T("e1-filed"+x,label="File it",type="button",settle=2.5),T("e1-no"+x,label="No",type="button",wait=6,settle=3),LONG("e1-after"+x,max=6)])
    g="e2"+x; a+=EXP("Human or Machine",g)+IN(g,sum([[{"do":"reach","label":w,"type":"button","nth":k,"name":g+"-r","shot":False,"settle":0.3},T(g+"-pick%d"%k,label=w,type="button",nth=k,settle=0.7,shot=k in (0,9))] for k,w in enumerate(["Human","Machine"]*5)],[])+[S(g+"-end",settle=2),LONG(g+"-after",max=9),RE(g+"-top",has="Ten sentences",wait=1),LONG(g+"-again",max=9)])
    g="e3"+x; a+=EXP("Grammar Trap",g)+IN(g,[LIST(g+"-l")]+[T(g+"-w%d"%i,label=w,type="button",wait=3,settle=1.8,hit=True) for i,w in enumerate(["It","The lightning","I","I"])]+[S(g+"-end",settle=1.5),LONG(g+"-after",max=6)]+RT_(g+"-back",**BT("Put them back")))
    g="e4"+x; a+=EXP("Stitched Movie",g)+IN(g,RT_(g+"-start",**BT("Start the flicker"))+[S(g+"-f%d"%i,settle=0.7) for i in range(3)]+[B("Pause",g+"-pause",wait=2)]+RT_(g+"-blank",**BT("Remove the blank"))+[S(g+"-b%d"%i,settle=0.7) for i in range(3)]+[DOWN(g+"-d")]+RT_(g+"-gaps",**BT("Close the gaps"))+[S(g+"-gaps2",settle=2),LONG(g+"-after",max=9)])
    return a
def fig9(x,order): 
    t=touch(x); return sum([t[k] for k in order],[])
P["touch"]=[{"sea":[LAUNCH("t-a")]+fig9("",("law","toddler","talking","finch")),"seb":[LAUNCH("t-b")]+fig9("",("likely","truck","canon")),"mini":[LAUNCH("t-m")]+loose(fig9("",("law","toddler","talking","likely","finch")))},{"sea":exper(),"seb":light2("-e")+pagew("9"),"mini":loose(fig9("",("truck","canon"))+exper())}]
for _r in (U,X): _r[11]=[dict(q,has="Who Killed Aldous") if q.get("name","").startswith("r11-ours") else q for q in _r[11]]
def r9fix(n): return [LAUNCH(n+"-first-open",settle=4)]+light2("-side")
_side=lambda ids: loose([ROT("left","side")]+sum([X[i] for i in ids],[])+[ROT("portrait","up",shot=False)])
P["side"]=[{k:loose([ROT("left","sc"),LAUNCH("side-clock",settle=4)]+clock9("-side"))+_side((1,2,3)) for k in ("ipad","mini")},{k:_side((4,5,6)) for k in ("ipad","mini")},{k:_side((7,8))+loose([ROT("left","s9")]+light2("-side")+[ROT("portrait","up",shot=False)])+U[11] for k in ("ipad","mini")}]
for k,ids in enumerate((("4","10"),("5",),("6b",))): P["side"][k]["se"]=[LAUNCH("se-s%d"%k)]+sum([pagew(i) for i in ids],[])
P["hmini"]=[{"mini":[LAUNCH("a")]+pg(*ids)} for ids in (("2a","6a"),("2b",),("3","10"),("4",),("5",),("6b",),("7",),("8",),("9",))]
P["hmini"][0]["mini"]+=expsw()
# the back arrow in half a screen: what is left to a reader, and the share panel and the Menu there; and the experiments' X
def halfback():
    s=lambda n: [ROOT,tab("Home","h",shot=False),B("Search","s",shot=False),FIELD,TYPE("memory","t",shot=False),T(n,id="search-row",settle=3)]
    return [LAUNCH("hb-open",settle=4)]+BESIDE+[RSZ("hb-small",380,500),ARR("hb-half","Left")]+s("hb-essay")+[{"do":"back","name":"hb-swipe","settle":2},HAS("hb-swiped",id="reader-home")]+s("hb-essay2")+[B("Share","hb-share",settle=1.6),SHUTS,B("Menu","hb-menu",settle=1.6),T("mc",label="Close",wait=2,shot=False,settle=1),T("hb-name",id="reader-home",wait=2,settle=2),HAS("hb-went-home",id="reader-home")]+EXP("The Mirror Search","hb-exp")+[S("hb-exp"),HAS("hb-exp-arrow",id="reader-back"),HAS("hb-exp-x",label="Close",type="button"),T("hb-exp-shut",label="Close",type="button",wait=2,settle=2),dict(FULL,name="hb-full")]
P["keys"][1]["mini"]=loose(halfback())+P["keys"][1]["mini"]
P["keys"][1]["ipad"]=loose(halfback())+P["keys"][1]["ipad"]
# 6. the largest system text on iPad mini
def bigmini():
    a=AX5+[LAUNCH("bm-open",settle=4),ROOT,tab("Home","bm-home"),W("bm-home",max=9),HM()[1],BAND(3,"bm-card"),W("bm-card",max=3),ROOT,tab("Latest","bm-latest"),W("bm-latest",max=8),tab("Gallery","bm-gallery"),W("bm-gallery",max=2),T("bm-about",has="About Still Point",wait=2,settle=2,shot=False),ROOT,tab("Gallery","g",shot=False),tab("Gallery","g",shot=False),T("bm-picture",id="gallery-today",wait=2,settle=2.5,scroll=True),T("bm-note",id="viewer-about",wait=2,settle=1.4),B("More","bm-pmore",settle=1.2),T("vc",id="viewer-close",wait=2,shot=False,settle=1.5),ROOT,tab("Experiments","bm-exp"),W("bm-exp",max=6),ROOT]
    a+=[B("Menu","bm-menu",settle=1.6),W("bm-menu",max=8),ROOT,B("Menu","m",shot=False),B("Full site map","bm-map",settle=1.8,wait=3),W("bm-map",max=6),ROOT,B("Search","bm-search",settle=1.6),FIELD,TYPE("memory","bm-typed",settle=1.6),W("bm-results",max=4),ROOT,B("Menu","m",shot=False),T("bm-set",id="menu-settings",settle=1.6),W("bm-set",max=6),ROOT]
    a+=OPENP("2b","bm")+[B("Contents","bm-contents",settle=1.6),W("bm-contents",max=4),ROOT]+OPENP("2b","bm2",shot=False)+[B("Share","bm-share",settle=1.6),SHUTS,W("bm-law",max=8),ROOT]+EXP("Where the Light Begins","bm-light")+[W("bm-light",max=7),B("Share","bm-xshare",settle=1.6),ROOT]
    return loose(a)
P["bigmini"]=[{"mini":bigmini()}]
# the window resized over Search, Settings and an experiment, with no keyboard in the way
def resizes2():
    a=[LAUNCH("y-open",settle=4),dict(FULL,shot=False)]
    a+=sizes("y-search",[ROOT,tab("Home","h",shot=False),B("Search","s",shot=False),FIELD,TYPE("memory\n","t",shot=False)])+[LAUNCH("y-open2",settle=3),ROOT]
    a+=sizes("y-settings",[B("Menu","m",shot=False),T("st",id="menu-settings",settle=1.6,shot=False)])+[LAUNCH("y-open3",settle=3),ROOT]
    a+=sizes("y-exp",EXP("Where the Light Begins","yx")+MARK)+[ROOT]
    return a
for k in ("ipad","mini"): P["keys"][1][k]=P["keys"][1][k]+loose(resizes2())
def clockside():   # Home on an iPad's side: a tap on the clock itself, and on the middle of the status bar
    a=[ROT("left","cs"),LAUNCH("cs-open",settle=4),ROOT,tab("Home","h",shot=False)]
    for n,x in (("clock",0.02),("middle",0.5),("right",0.75)): a+=[DOWN("cs-d1",shot=False),DOWN("cs-down-"+n),dict(XY(x,0.012,"cs-"+n),settle=1.5)]
    return a+[{"do":"terminate","name":"q","shot":False},WAIT(3),LAUNCH("cs-again",settle=3),ROT("portrait","up",shot=False)]
P["touch"][0]["mini"]=loose(clockside())+P["touch"][0]["mini"]
P["touch"][1]["sea"]=newmenu(OPENP("10","tcam",shot=False))+IN("tcam",[{"do":"reach","has":"Swipe the table sideways","name":"tcam-r","settle":0.8}]+[{"do":"drag","x1":0.85,"y1":0.6,"x2":0.2,"y2":0.6,"seconds":0.4,"hold":0,"name":"tcam-%d"%j,"settle":1.2} for j in (1,2,3)])+P["touch"][1]["sea"]
_r11=[dict(q) for q in U[11]]; _k=next(j for j,q in enumerate(_r11) if q.get("name","").startswith("r11-ours"))
P["bigmini"][0]["ipad"]=loose(_r11[:_k+1]+[S("r11-later1",settle=2),S("r11-later2",settle=6)]+_r11[_k+1:])
P["touch"][0]["sea"]+=newmenu(OPENP("6b","tatt",shot=False))+IN("tatt",sum([[{"do":"reach","has":"Scroll sideways to see the whole figure","nth":k,"name":"tatt-r%d"%k,"settle":0.8}]+[{"do":"drag","x1":0.85,"y1":0.35,"x2":0.15,"y2":0.35,"seconds":0.4,"hold":0,"name":"tatt-%d-%d"%(k,j),"settle":1} for j in (1,2)] for k in (0,2,3)],[]))
# iPad mini's pages beside the Extra large pages of iPhone SE
_A=lambda: [LAUNCH("a")]
P["m4a"]=[{"mini":_A()+pg("2a","2b"),"sea":_A()+big135()+pg("2a","2b",x="-xl"),"seb":_A()+big135()+pg("8","10",x="-xl")},{"mini":_A()+pg("3","4","5"),"sea":_A()+pg("3","5",x="-xl"),"seb":_A()+pg("7","6a",x="-xl")}]
P["m4b"]=[{"mini":_A()+pg("6a","6b","7"),"sea":_A()+big135()+pg("4","6b",x="-xl"),"seb":_A()+big135()+pg("9",x="-xl")},{"mini":_A()+pg("8","9","10")+expsw(),"sea":_A()+[S("rest")],"seb":_A()+expsw(x="-xl")}]
def escs():   # Escape with a panel over an essay and over an experiment: what is left
    a=[]
    a+=OPENP("2b","es1",shot=False)+[DOWN("d",shot=False),B("Share","es-share",wait=2,settle=1.5),KEY("es-share-esc",ESC,settle=2),HAS("es-share-left",id="reader-home"),ROOT]
    a+=OPENP("2b","es2",shot=False)+[DOWN("d",shot=False),B("Menu","m",wait=2,settle=1.5,shot=False),T("st",id="menu-settings",settle=1.6,shot=False),KEY("es-set-esc",ESC,settle=2),HAS("es-set-left",id="reader-home"),ROOT]
    a+=OPENP("2b","es3",shot=False)+[DOWN("d",shot=False),B("Menu","es-menu",wait=2,settle=1.5),KEY("es-menu-esc",ESC,settle=2),HAS("es-menu-left",id="reader-home"),ROOT]
    a+=EXP("The Mirror Search","es4")+[B("Share","es-xshare",wait=2,settle=1.5),KEY("es-xshare-esc",ESC,settle=2),ROOT]
    return a
P["touch"][0]["mini"]=P["touch"][0]["mini"]+loose(escs())
def fka2():   # Full Keyboard Access, switched on at the switch itself, then Tab and the arrows on five screens
    z=lambda n,*c,**q: KEY("f-"+n,*c,**q)
    a=[SET({"do":"openapp","name":"fk-settings","settle":2}),AC("Accessibility","fk-acc"),SET({"do":"until","has":"Keyboards","name":"fk-u","max":6,"from":0.7,"to":0.45,"shot":False}),AC("Keyboards","fk-kb"),AC("Full Keyboard Access","fk-fka"),SET(dict(XY(0.935,0.0945,"fk-on"),settle=2)),{"do":"front","name":"fk-front","settle":1.5}]
    a+=[LAUNCH("f-open",settle=4),ROOT,tab("Home","h",shot=False)]+[z("home-%d"%j,TAB) for j in range(1,5)]+[z("home-down",DN),z("home-down2",DN),z("home-space",SPC,settle=2),z("home-tab",TAB),z("home-esc",ESC),ROOT]
    a+=[tab("Gallery","g",shot=False)]+[z("gal-%d"%j,TAB) for j in range(1,4)]+[z("gal-down",DN),z("gal-space",SPC,settle=2.5),z("pic-tab",TAB),z("pic-tab2",TAB),z("pic-esc",ESC,settle=2),ROOT]
    a+=[tab("Experiments","e",shot=False),z("exp-1",TAB),z("exp-2",TAB),z("exp-down",DN),z("exp-space",SPC,settle=2.5),z("exp-tab",TAB),ROOT]
    a+=[tab("Home","h",shot=False),B("Menu","m",shot=False),T("st",id="menu-settings",settle=1.6,shot=False),z("set-1",TAB),z("set-2",TAB),z("set-right",RT),z("set-3",TAB),z("set-space",SPC),z("set-esc",ESC),ROOT]
    a+=OPENP("2b","fe",shot=False)+[z("essay-1",TAB),z("essay-2",TAB),z("essay-3",TAB),z("essay-down",DN),z("essay-space",SPC),ROOT]
    return a
P["bigmini"][0]["ipad"]=P["bigmini"][0]["ipad"]+loose(fka2())
# the introduction of Still Point holds a person's name: its pictures go out sealed
SP_=lambda x="": [ROOT,tab("Gallery","g",shot=False),tab("Gallery","g",shot=False),T("sp-sealedpic-open"+x,has="About Still Point",wait=2,settle=2),LONG("sp-sealedpic"+x,max=14),ROOT]
for k in ("sea","mini"): P["touch"][1][k]=[LAUNCH("a2")]+loose(SP_())+P["touch"][1][k]
P["touch"][1]["seb"]=P["touch"][1]["seb"]+big135()+loose(SP_("-xl"))
P["touch"][1]["seb"]=[LAUNCH("a3")]+big135()+pg("5",x="-xl")+P["touch"][1]["seb"]
P["bigmini"].append({"mini":NORMAL+[LAUNCH("a4")]+pg("3"),"ipad":[S("rest")]})
# the largest text on iPad mini has a rest of time: the clock on an iPad's side too, if touch did not reach it; the Escape trial stays in touch
# what the first touch run missed: rows and figures that move sideways, the map, the truck's models, the canon's filters and table
def side_(hint,k,n,oy,dy0=0): return [{"do":"reach","has":hint,"nth":k,"first":True,"name":n+"-r","settle":0.8,"shot":False}]+[{"do":"dragel","has":hint,"nth":k,"first":True,"ox":60,"oy":oy,"dx":-0.55,"name":n+"-%d"%j,"settle":1.2} for j in (1,2,3)]
def touch2():
    a=newmenu(OPENP("6a","u-fin",shot=False))+IN("u-fin",side_("Drag the row sideways",0,"u-row0",-50)+side_("Drag the row sideways",2,"u-row2",-50))
    a+=newmenu(OPENP("6b","u-att",shot=False))+IN("u-att",side_("Scroll sideways to see",0,"u-att0",-70)+side_("Scroll sideways to see",1,"u-att1",-120))
    a+=newmenu(OPENP("2b","u-law",shot=False))+IN("u-law",[{"do":"reach","has":"Point at a state","name":"u-map-r","settle":0.8}]+[T("u-map%d"%j,has="Point at a state",ox=x,oy=y,wait=2,settle=1.2,hit=False) for j,(x,y) in enumerate(((-60,95),(80,140)))]+RT_("u-fifty",has="All 50 states, in a list")+[DOWN("u-fifty-2")])
    return a
def touch3():
    a=newmenu(OPENP("8","u-tru",shot=False))+IN("u-tru",[RE("u-gemma-r",label="Gemma 3",type="switch"),T("u-gemma",label="Gemma 3",type="switch",wait=2,settle=1.4,hit=False),T("u-kimi",label="Kimi K2",type="switch",wait=2,settle=1.4,hit=False),DOWN("u-kimi-d")])
    a+=newmenu(OPENP("7","u-can",shot=False))+IN("u-can",[RE("u-all-r",label="Nonfiction",type="switch"),LIST("u-can-l"),T("u-fic",label="Fiction",type="switch",wait=2,settle=1.4,hit=False),T("u-non",label="Nonfiction",type="switch",wait=2,settle=1.4,hit=False),RE("u-table-r",has="full ranking as a table"),T("u-table",has="full ranking as a table",wait=2,settle=1.5,hit=False),DOWN("u-table-d")])
    return a
def clockmid(): return [ROT("left","cm"),LAUNCH("cm-open",settle=4),ROOT,tab("Home","h",shot=False),DOWN("cm-d1",shot=False),DOWN("cm-down"),dict(XY(0.5,0.012,"cm-middle"),settle=1.5),{"do":"terminate","name":"q","shot":False},WAIT(3),LAUNCH("cm-again",settle=3),DOWN("cm-d3",shot=False),DOWN("cm-down2"),dict(XY(0.5,0.012,"cm-middle2"),settle=1.5),dict(ROT("portrait","cm-up"),settle=2.5),dict(ROT("left","cm-left"),settle=2.5),{"do":"terminate","name":"q","shot":False},WAIT(3),LAUNCH("cm-again2",settle=3),ROT("portrait","up",shot=False)]
def touch4(): return newmenu(OPENP("4","u-lik",shot=False))+IN("u-lik",[RE("u-tw-r",has="Separate Twain"),T("u-tw1",has="When I was a boy",type="switch",wait=2,settle=1,hit=False),T("u-tw2",has="That was, to be a steam",type="switch",wait=2,settle=1,hit=False),T("u-tw3",has="Separate Twain",wait=2,settle=1.4,hit=False),DOWN("u-tw-d")])
P["last"]=[{"sea":[LAUNCH("a5")]+loose(touch2()),"seb":[LAUNCH("a5")]+loose(touch3()+touch4()),"mini":loose(clockmid())}]
def exper2(x="",six=0.6):
    g="v2"+x; a=EXP("Human or Machine",g)+IN(g,sum([[RE(g+"-r",label=w,type="switch",nth=k,settle=0.3),T(g+"-p%d"%k,label=w,type="switch",nth=k,settle=0.7,shot=k in (0,9),hit=False)] for k,w in enumerate(["Human","Machine"]*5)],[])+[S(g+"-end",settle=1),T(g+"-reveal",has="Reveal",type="button",wait=2,settle=2.5),LONG(g+"-after",max=9)])
    g="v3"+x; a+=EXP("Grammar Trap",g)+IN(g,[RE(g+"-r",has="Lift the subject",type="button")]+[T(g+"-w%d"%i,has="Lift the subject",type="button",wait=3,settle=1.8,hit=False) for i in range(4)]+[S(g+"-end",settle=1.5),LIST(g+"-l"),UP(g+"-up"),LONG(g+"-after",max=7)])
    g="v4"+x; a+=EXP("Stitched Movie",g)+IN(g,[RE(g+"-r",label="Start the flicker",type="button",settle=1),T(g+"-start",label="Start the flicker",type="button",wait=2,settle=0.4,hit=False),UP(g+"-up")]+[S(g+"-f%d"%i,settle=0.7) for i in range(4)]+[LIST(g+"-l"),T(g+"-blank",has="Remove the blank",type="button",wait=2,settle=0.5)]+[S(g+"-b%d"%i,settle=0.7) for i in range(3)]+[RE(g+"-gr",label="Close the gaps",type="button"),T(g+"-gaps",label="Close the gaps",type="button",wait=2,settle=2,hit=False),S(g+"-gaps2",settle=2),LONG(g+"-after",max=9)])
    return a
P["last"][0]["mini"]+=[LAUNCH("a6")]+loose(exper2("m"))
P["last"].append({"sea":[LAUNCH("a7")]+newmenu(OPENP("10","v-cam",shot=False))+IN("v-cam",side_("Swipe the table sideways",0,"v-tab",70)),"seb":[LAUNCH("a7")]+loose(exper2()),"mini":[LAUNCH("a7")]+pg("3")})
P["last"][1]["sea"]+=big135()+[ROOT,tab("Gallery","g",shot=False),tab("Gallery","g",shot=False),T("sp-sealedpic-xl",has="About Still Point",wait=2,settle=2),DOWN("sp-sealedpic-xl2"),DOWN("sp-sealedpic-xl3"),ROOT]
def fka3():   # the same keys in the system's own Settings first, so that a ring that does not move can be told from a key that does not arrive
    z=lambda n,*c,**q: KEY("h-"+n,*c,**q); a=fka2(); k=next(j for j,q in enumerate(a) if q.get("name")=="fk-front")
    b=a[:k]+[SET(z("sys-%d"%j,TAB,settle=1.2)) for j in range(1,5)]+[SET(z("sys-down",DN,settle=1.2)),SET(z("sys-down2",DN,settle=1.2))]+[a[k]]
    b+=[LAUNCH("h-open",settle=5)]+[z("home-%d"%j,TAB,settle=1.5) for j in range(1,5)]+[z("home-back",225,TAB,settle=1.5),z("home-down",DN,settle=1.5),z("home-right",RT,settle=1.5),z("home-space",SPC,settle=2.5)]
    b+=[ROOT,tab("Latest","h",shot=False)]+[z("lat-%d"%j,TAB,settle=1.5) for j in range(1,5)]+[z("lat-space",SPC,settle=2.5),ROOT]
    b+=[B("Menu","m",shot=False,settle=2)]+[z("menu-%d"%j,TAB,settle=1.5) for j in range(1,6)]+[z("menu-space",SPC,settle=2.5),ROOT]
    return b
P["fka"]=[{"ipad":loose(fka3())}]
_t=pg("3"); _j=next(j for j,q in enumerate(_t) if q.get("name","").startswith("menu-to-")); _t.insert(_j,T("menu-all",id="menu-more",wait=1.5,shot=False,settle=0.8))
P["fka"][0]["mini"]=[LAUNCH("a8")]+_t+loose(newmenu(OPENP("5","w-clip",shot=False))+IN("w-clip",RT_("w-page",has="The whole page at full size",type="link")+[S("w-page2",settle=1),T("w-shut",label="Close",type="button",nth=1,wait=2,settle=1.5)]))
# the last look: the five figures of the attention essay that move sideways, and Human or Machine on iPhone SE. Each thing is reached twice, so that it stands in the middle
def figs(x=""):
    h="Scroll sideways to see"; g="w-att"+x; R=lambda k,n: {"do":"reach","has":h,"nth":k,"name":n,"settle":0.8,"shot":False}
    return newmenu(OPENP("6b",g,shot=False))+IN(g,sum([[R(k,"wr%d"%k),R(k,"wq%d"%k),S("w-att%d-0"%k+x,settle=0.3)]+[{"do":"dragel","has":h,"nth":k,"ox":70,"oy":-70,"dx":-0.55,"name":"w-att%d-%d"%(k,j)+x,"settle":1.2} for j in (1,2,3)] for k in range(5)],[]))
def hom():
    g="w2"; return EXP("Human or Machine",g)+IN(g,sum([[RE(g+"-r",label=w,type="switch",nth=k,settle=0.6),RE(g+"-q",label=w,type="switch",nth=k,settle=0.6),T(g+"-p%d"%k,label=w,type="switch",nth=k,settle=0.7,shot=k in (0,9),hit=False)] for k,w in enumerate(["Human","Machine"]*5)],[])+[S(g+"-end",settle=1),T(g+"-reveal",has="Reveal",type="button",wait=2,settle=2.5),LONG(g+"-after",max=9)])
P["figs"]=[{"sea":[LAUNCH("a9")]+loose(figs()),"seb":[LAUNCH("a9")]+loose(hom()),"mini":[LAUNCH("a9")]+loose(figs("-m"))}]
if __name__=="__main__":
    R=P[sys.argv[1]]; out=sys.argv[2]; os.makedirs(out,exist_ok=True)
    for f in os.listdir(out): os.remove(out+"/"+f)
    for i,d in enumerate(R+([] if "live" in sys.argv else [{"end":[]}]),1): json.dump(d,open(f"{out}/{i}.json","w"),indent=0)
    print([{k:len(v) for k,v in r.items()} for r in R])
