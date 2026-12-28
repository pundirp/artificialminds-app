"""The walk of brief 10. python3 walk10.py PLAN OUTDIR"""
import json,sys,os; sys.path.insert(0,__file__.rpartition('/')[0] or '.')
import walk9; from walk9 import *
P={}
# 1. the eleven steps on four devices, each on a fresh install, by the words of 892a6d76
def cont(phone,x=""):   # the list button: opens and closes Contents
    a=[B("Contents","r3-contents"+x,settle=1.8,wait=3),LIST("r3-contents-l"+x)]
    if phone: a+=[HAS("r3-list-button-under-sheet"+x,label="Contents",type="button"),B("Close","r3-contents-shut"+x,wait=2,settle=1.5)]
    else: a+=[B("Contents","r3-contents-again"+x,settle=1.6,wait=2)]
    return a
def steps10(phone):
    r=st(); g="r3"
    r[3]=NEW("r3")+[ROOT,B("Menu","m",shot=False),SEE("2b"),T("r3-law",id="tile-2b",settle=3,need=True,group=g,hit=True)]+IN(g,[HAS("r3-no-arrow",id="reader-back"),DOWN("r3-down-1"),DOWN("r3-down-2"),HAS("r3-bar-while-down",id="reader-home"),NUDGE("r3-up"),HAS("r3-bar-after-up",id="reader-home")]+cont(phone)+[BACK("r3-edge-swipe"),HAS("r3-gone",id="reader-home")])
    r[3]+=[ROOT,B("Search","s",shot=False,settle=1.5),FIELD,TYPE("octopus","t",shot=False),T("r3-from-search",id="search-row",settle=3.5),HAS("r3-arrow",id="reader-back"),T("r3-arrow-tapped",id="reader-back",wait=2,settle=2),ROOT]
    r[9]=[FRESH]+light2()
    f=(lambda a:a) if phone else loose
    return {k:f(v) for k,v in r.items()}
_A10,_B10=steps10(True),steps10(False)
for n,(U_,ks) in {"phones":(_A10,("pro","se")),"pads":(_B10,("ipad","mini"))}.items():
    P[n]=[{k:sum([U_[i] for i in ids],[]) for k in ks} for ids in ((1,2,3),(4,5,6),(7,8,9),(10,11))]
# 3. the folded appendix, as a reader meets it
ROWS={"2a":["Sources"],"2b":["Key bills and laws","Sources"],"3":["Sources"],"4":["Most-visited tools","Sources","Timeline"],"5":["Small glossary"],"6b":["What we simplified","Glossary","More advanced","Sources"],"8":["Twelve RAG methods","Words to know","Sources"],"9":["The technical names","Sources"],"10":["How the adapters were trained","Where the strips sit","Glossary","Sources"]}
WR=lambda i,k: dict(has=ROWS[i][k],type="button",web=True)
XB=dict(label="Close",type="button",web=True)          # the slim bar's X
BK=dict(has="Back to the essay",type="button",web=True)
SEEK=lambda n,d="down",**k: dict({"do":"until","dir":d,"name":n,"max":14,"from":0.35 if d=="down" else 0.65,"to":0.7 if d=="down" else 0.35,"settle":1},**k)
def tolist(i,n,t=45): return [END(n+"-foot",t,shot=False,settle=1),SEEK(n+"-list",**WR(i,0)),LIST(n+"-list-l")]
def OPENR(i,k,n): return [RE(n+"-reach",**WR(i,k)),T(n+"-opened",wait=2,settle=1.2,hit=False,**WR(i,k))]
def bar_(n,deep=3): return [DOWN(n+"-d%d"%j,shot=j==deep) for j in range(1,deep+1)]+[NUDGE(n+"-bar-back"),LIST(n+"-in-l")]
def shutX(n): return [T(n+"-shut",wait=2,settle=1.4,**XB)]
def part(i,k,n,most=0,deep=3):   # open, a little way down, the bar back, the slim bar's X; then once more, read to its end, and closed by its own row
    a=OPENR(i,k,n)+bar_(n,deep)+shutX(n)
    if most: a+=[T(n+"-again",wait=2,settle=1,shot=False,hit=False,**WR(i,k)),LONG(n+"-read",max=most),RE(n+"-row",wait=2,**WR(i,k)),T(n+"-shut-row",wait=2,settle=1.4,hit=False,**WR(i,k))]
    return a
def essayend(i,n,parts,most=30): return newmenu(OPENP(i,n,shot=False))+IN(n,tolist(i,n)+sum([part(i,k,n+"-%s"%"abcd"[k],most) for k in parts],[]))+[ROOT]
STRIP=lambda n: [Q(ROOT),Q(tab("Home","h",settle=2)),HAS(n+"-strip",id="continue-reading"),S(n+"-home",settle=0.5)]
def slowread(i,n,steps=60): return newmenu(OPENP(i,n))+IN(n,[W(n+"-read",max=steps)])
def quitin(n): return AGAIN(n+"-start")+[LIST(n+"-start-l")]
def turn_(n,x="portrait",y="left"): return [dict(ROT(y,n+"-turned"),settle=2.5),dict(ROT(x,n+"-turned-back"),settle=2.5)]
def ways(pad=False,side=False,x=""):   # Contents, Search, a link in the text
    n="wl"+x; up,sd=("left","portrait") if side else ("portrait","left")
    # a link in the text, and the way back
    a=newmenu(OPENP("10",n,shot=False))+IN(n,[RE(n+"-r",has="Appendix B",type="link",web=True),S(n+"-line",settle=1),T(n+"-tapped",has="Appendix B",type="link",web=True,wait=2,settle=1.6,hit=False),LIST(n+"-l"),DOWN(n+"-down"),NUDGE(n+"-nudge")]+turn_(n,up,sd)+[T(n+"-back",wait=2,settle=1.5,**BK)])
    # the same link, then a quit in the part
    a+=IN(n,[T(n+"-tapped2",has="Appendix B",type="link",web=True,wait=2,settle=1.6,hit=False),DOWN(n+"-down2")])+quitin(n)+STRIP(n)+[T(n+"-strip-open",id="continue-reading",wait=2,settle=3)]
    # Contents
    n="wc"+x; a+=newmenu(OPENP("4",n,shot=False))+IN(n,[DOWN("d%d"%j,shot=False,settle=2) for j in range(5)]+[S(n+"-place",settle=2),NUDGE("nn",shot=False)]+([] if pad else [B("Contents",n+"-contents",wait=2,settle=1.6)])+[T(n+"-to-sources",has="Sources",type="button",wait=2,settle=2.2),LIST(n+"-l")]+([] if pad else [B("Contents",n+"-contents2",wait=2,settle=1.6),B("Close",n+"-cshut",wait=2,shot=False)])+[DOWN(n+"-down"),DOWN(n+"-down2")]+turn_(n,up,sd)+shutX(n))+quitin(n)+STRIP(n)+[T(n+"-strip-open",id="continue-reading",wait=2,settle=3)]
    # Search
    n="ws"+x; a+=[ROOT,tab("Home","h",shot=False),B("Search","s",shot=False,settle=1.6),FIELD,{"do":"clear","n":24,"name":"c","shot":False},TYPE("Moffatt v. Air Canada",n+"-typed",settle=1.8),LIST(n+"-typed-l"),T(n+"-open",id="search-row",wait=3,settle=3.5),LIST(n+"-l"),DOWN(n+"-down"),BACK(n+"-back"),ROOT]
    a+=[B("Search","s",shot=False,settle=1.6),FIELD,{"do":"clear","n":24,"name":"c","shot":False},TYPE("MacBook Pro",n+"m-typed",settle=1.8),T(n+"m-open",id="search-row",wait=3,settle=3.5),NUDGE(n+"m-nudge")]+turn_(n+"m",up,sd)+[ROOT]+STRIP(n)
    # the page's own list of contents, and "Appendix" itself
    n="wt"+x; a+=newmenu(OPENP("4",n,shot=False))+IN(n,[RE(n+"-r",has="Timeline",type="link",web=True),S(n+"-line",settle=1),T(n+"-tapped",has="Timeline",type="link",web=True,wait=2,settle=2,hit=False),T(n+"-back",wait=2,settle=1.5,**BK),T(n+"-appendix",label="Appendix",type="link",web=True,wait=2,settle=2,hit=False)])
    return a+[ROOT]
def finished(i,n,k=0,most=60):   # an essay read slowly to its end and into the list; a part left open; the app quit; Home; the essay again
    a=slowread(i,n,most)+IN(n,[SEEK(n+"-list",**WR(i,0)),WAIT(3)]+OPENR(i,k,n)+[DOWN(n+"-d1"),DOWN(n+"-d2")])+quitin(n)+STRIP(n)
    return a+newmenu(OPENP(i,n+"-2"))+[ROOT]
def sweep(i,n,k,j):   # one part open far down, and the next row tapped: the other closes and the finger's row stays
    return newmenu(OPENP(i,n,shot=False))+IN(n,tolist(i,n)+OPENR(i,k,n)+[RE(n+"-next-r",**WR(i,j)),S(n+"-before",settle=1),T(n+"-next",wait=2,settle=1.4,hit=False,**WR(i,j))])+[ROOT]
AP=[LAUNCH("a-open",settle=4)]
DUOPEN=lambda n: [ROOT]+[dict(q) for q in __import__("layouts").fold(180,n)]
P["apx1"]=[{"pro":AP+slowread("10","rd",70)+IN("rd",[SEEK("rd-list",**WR("10",0)),LIST("rd-l")])+sum([part("10",k,"rd-%s"%"abcd"[k],25) for k in range(4)],[]),
            "mini":loose(AP+ways(pad=True)),"duo":AP+essayend("2b","du",(0,1),30)+essayend("3","du3",(0,),12)}]
P["apx1"]+=[{"pro":ways()+finished("5","fi"),"mini":loose(essayend("8","mt",(0,1,2),22)+essayend("6b","ma",(0,1,2,3),14)),"duo":ways()+sweep("8","sw",0,1)}]
P["apx2"]=[{"pro":AP+essayend("4","li",(0,1,2),25)+essayend("9","fo",(0,1),25)+sweep("8","sw",0,1),"mini":loose([ROT("left","side")]+AP+ways(pad=True,side=True,x="s")+essayend("10","ms",(0,1,2,3),18)),"duo":AP+DUOPEN("opened")+essayend("4","dl",(0,1,2),20)+ways(x="o")},
           {"pro":essayend("2a","fe",(0,),20)+essayend("6b","at",(0,1,2,3),16),"mini":loose(essayend("3","mb",(0,),14)+finished("9","mf",0,60)+[ROT("portrait","up",shot=False)]),"duo":essayend("10","dc",(0,1,2,3),14)}]
# 2. the two faults of WALK-8 by the same steps, and what stands near them
def arrow10(x):   # in the window as it stands: an essay out of Search, its arrow, its name, its panels
    s=lambda n,q="memory": [ROOT,tab("Home","h",shot=False),B("Search","s",shot=False),FIELD,{"do":"clear","n":24,"name":"c","shot":False},TYPE(q,"t",shot=False),T(n,id="search-row",settle=3)]
    a=s("fw-essay"+x)+[HAS("fw-arrow-at"+x,id="reader-back"),HAS("fw-name-at"+x,id="reader-home"),{"do":"frames","name":"fw-frames"+x,"shot":False},T("fw-arrow"+x,id="reader-back",wait=2,settle=2),HAS("fw-still"+x,id="reader-home")]
    a+=s("fw-essay2"+x)+[T("fw-name"+x,id="reader-home",wait=2,settle=2),HAS("fw-still2"+x,id="reader-home")]
    n="fwp"+x
    a+=newmenu(OPENP("4",n,shot=False))+IN(n,[RE(n+"-r",has="Timeline",type="link",web=True),T(n+"-part",has="Timeline",type="link",web=True,wait=2,settle=2,hit=False)]+bar_(n)+[T(n+"-shut",wait=2,settle=1.4,**XB)])+[ROOT]
    return a+[tab("Latest","fw-latest"+x),tab("Gallery","fw-gallery"+x),tab("Home","fw-home"+x)]
def esc10():
    a=[LAUNCH("e-open",settle=4)]; k=lambda n,**q: [KEY(n,ESC,settle=1.8,**q),HAS(n+"-essay",id="reader-home"),HAS(n+"-sheet",label="Close",type="button")]
    def over(i,n,steps): return newmenu(OPENP(i,n,shot=False))+IN(n,[DOWN("d",shot=False),DOWN("d",shot=False),NUDGE("nn",shot=False)]+steps)+[ROOT]
    a+=over("2b","em",[B("Menu","em-menu",wait=2,settle=1.6)]+k("em-1")+k("em-2"))
    a+=over("2b","es",[B("Share","es-share",wait=2,settle=1.6)]+k("es-1")+[B("Menu","m",wait=2,settle=1.6,shot=False),T("es-set",id="menu-settings",settle=1.6)]+k("es-2")+k("es-3"))
    a+=over("2b","eo",[B("Share","sh",wait=2,settle=1.6,shot=False),B("More options","eo-system",settle=3)]+k("eo-1")+k("eo-2"))+[LAUNCH("e-open2",settle=3)]
    a+=over("3","en",[SEEK("en-num","up",has="1",type="link",web=True,shot=False) if False else RE("en-r",label="12",type="link",web=True),T("en-note",label="12",type="link",web=True,wait=2,settle=2,hit=False)]+k("en-1")+k("en-2"))
    a+=over("4","ep",[RE("ep-r",has="Timeline",type="link",web=True),T("ep-part",has="Timeline",type="link",web=True,wait=2,settle=2,hit=False),DOWN("ep-d1"),NUDGE("ep-n"),B("Menu","ep-menu",wait=2,settle=1.6)]+k("ep-1")+k("ep-2")+k("ep-3"))
    a+=EXP("The Mirror Search","ex")+IN("ex",[B("Share","ex-share",wait=2,settle=1.6)]+k("ex-1")+k("ex-2"))+[ROOT]
    a+=[tab("Home","h",shot=False),B("Menu","eh-menu",settle=1.6)]+k("eh-1")+[B("Search","s",settle=1.6,shot=False)]+k("eh-2")+[tab("Gallery","g",shot=False),T("ev",id="gallery-today",wait=3,settle=2.5,shot=False),B("More","mo",settle=1.2,shot=False),B("Share","ev-share",settle=3)]+[KEY("ev-1",ESC,settle=1.8),KEY("ev-2",ESC,settle=1.8),LAUNCH("e-open3",settle=2)]
    return a
P["faults"]=[{k:loose([LAUNCH("fw-open",settle=4)]+BESIDE+[RSZ("fw-small",380,500),ARR("fw-half","Left")]+arrow10("-half")+[RSZ("fw-wide",930,1000)]+arrow10("-wide")+[dict(FULL,name="fw-full")]) for k in ("ipad","mini")},{k:loose(esc10()) for k in ("ipad","mini")}]
# the three newer pages: what changed in each, by a finger, and the first screens
def three(x=""):
    a=EXP("Human or Machine","hm"+x)+IN("hm"+x,[LONG("hm-read"+x,max=9),RE("hm-r"+x,has="Reveal",type="button",web=True),T("hm-reveal"+x,has="Reveal",type="button",web=True,wait=2,settle=2,hit=False),LIST("hm-l"+x),LONG("hm-after"+x,max=6)])
    g="hp"+x; a+=EXP("Human or Machine",g)+IN(g,sum([[RE(g+"-r",label=w,type="switch",nth=k,settle=0.5),RE(g+"-q",label=w,type="switch",nth=k,settle=0.4),T(g+"-p%d"%k,label=w,type="switch",nth=k,settle=0.6,shot=k==9,hit=False)] for k,w in enumerate(["Human","Machine"]*5)],[])+[T(g+"-reveal",has="Reveal",type="button",wait=2,settle=2.5),LONG(g+"-after",max=8)])
    a+=light2(x)[1:]
    g="lk"+x; a+=newmenu(OPENP("4",g))+IN(g,[LONG(g+"-top",max=6),RE(g+"-r",label="Passage A",type="button",web=True),LIST(g+"-l0"),T(g+"-a",label="Passage A",wait=2,settle=1.2,web=True,hit=False),T(g+"-ns",label="Not sure",wait=2,settle=1.5,web=True,hit=False),LIST(g+"-l1"),DOWN(g+"-answer"),T(g+"-b",label="Passage B",wait=2,settle=1.5,web=True,scroll=False,hit=False)])
    return a+[ROOT]
# 6. a larger phone and the Duo: every tab, one essay, one experiment, the viewer, each way round
def look6(x):
    r=lambda n: [dict(ROT("left",n+"-left"+x),settle=2.5),dict(ROT("right",n+"-right"+x),settle=2.5),dict(ROT("portrait",n+"-up"+x),settle=2.5)]
    a=[]
    for t in ("Home","Latest","Gallery","Experiments"): a+=[ROOT,tab(t,"x-"+t.lower()+x,settle=2),DOWN("x-"+t.lower()+"-low"+x)]+r("x-"+t.lower())
    a+=[ROOT,tab("Home","h",shot=False),{"do":"until","id":"band-9","name":"b","max":8,"from":0.7,"to":0.45,"shot":False},T("x-card"+x,id="band-9",wait=2,settle=1.8)]+r("x-card")
    g="xe"+x; a+=newmenu(OPENP("5",g))+IN(g,[DOWN(g+"-d%d"%k,shot=k in(2,5)) for k in range(6)]+r("xe")+[LONG(g+"-read",max=6)]+[B("Contents",g+"-contents",wait=2,settle=1.6)]+r("xe-contents")+[B("Close","c",wait=2,shot=False)])
    g="xx"+x; a+=EXP("Where the Light Begins",g)+IN(g,[{"do":"until","label":"Bee","name":g+"-col","from":0.65,"to":0.45,"max":4},{"do":"dragel","label":"Crow","ox":-71,"oy":18,"dy":0.1,"name":g+"-knob","settle":1.2}]+r("xx"))
    a+=[ROOT,tab("Gallery","g",shot=False),tab("Gallery","g",shot=False),T("x-pic"+x,id="gallery-today",wait=3,settle=2.5,scroll=True),T("x-note"+x,id="viewer-about",wait=2,settle=1.4)]+r("x-note")+[{"do":"drag","x1":0.85,"y1":0.35,"x2":0.15,"y2":0.35,"hold":0,"seconds":0.2,"name":"x-next"+x,"settle":2},B("More","x-more"+x,settle=1.2),T("vc",id="viewer-close",wait=2,shot=False,settle=1.5),ROOT]
    a+=[B("Search","x-search"+x,settle=1.6),FIELD,TYPE("memory","x-typed"+x),ROOT,B("Menu","x-menu"+x,settle=1.6),T("x-set"+x,id="menu-settings",settle=1.6),ROOT,B("Share","x-share"+x,settle=1.6),T("sc",id="share-close",wait=2,shot=False)]
    return a
P["six"]=[{"max":[LAUNCH("x-open",settle=4)]+look6(""),"duo":[LAUNCH("x-open",settle=4)]+look6(""),"se":AP+three()},{"duo":DUOPEN("opened")+look6("-open"),"max":AP+essayend("10","mx",(0,3),14)+three("m"),"se":essayend("8","sl",(0,1),16)+ways()}]
def spot(x=""):   # step 11 to its end: the result under the keyboard, brought into sight and tapped
    n="r11b"+x
    return [LAUNCH(n+"-open",settle=3),ROOT,WAIT(8),{"do":"home","name":n+"-home","settle":2},SB({"do":"drag","x1":0.5,"y1":0.45,"x2":0.5,"y2":0.75,"seconds":0.3,"hold":0,"name":n+"-pulled","settle":2}),SP(TYPE("Aldous Finch",n+"-typed",settle=5)),SP({"do":"drag","x1":0.5,"y1":0.5,"x2":0.5,"y2":0.2,"seconds":0.4,"hold":0.1,"name":n+"-scrolled","settle":1.5}),SP(CELL(n+"-ours","Who Killed Aldous")),{"do":"frames","name":n+"-then","settle":2},S(n+"-later",settle=2)]
P["apx1"][0]["pro"]=spot()+P["apx1"][0]["pro"]
P["apx1"][0]["duo"]=P["apx1"][0]["duo"]+sweep("8","sw",0,1)
def odds():   # what the first runs left: the introduction of Still Point (sealed), a picture found by Search
    return [LAUNCH("od",settle=3),ROOT,tab("Gallery","g",shot=False),T("od-sealedpic-1",has="About Still Point",wait=2,settle=2),DOWN("od-sealedpic-2"),ROOT,tab("Home","h",shot=False),B("Search","s",shot=False,settle=1.6),FIELD,TYPE("Where the Music Sits","od-typed",settle=1.8),T("od-found",id="search-row",wait=3,settle=3),ROOT]
def halfslim():   # the slim bar in half of an iPad's screen, with the app's bar away
    n="hs"; return [LAUNCH("hs-open",settle=4)]+BESIDE+[RSZ("hs-small",380,500),ARR("hs-half","Left")]+newmenu(OPENP("10",n,shot=False))+IN(n,[RE(n+"-r",has="Appendix A",type="link",web=True),T(n+"-part",has="Appendix A",type="link",web=True,wait=2,settle=2,hit=False)]+[DOWN(n+"-d%d"%k) for k in range(1,5)]+[HAS(n+"-x",**XB),HAS(n+"-bar",id="reader-home"),NUDGE(n+"-nudge"),DOWN(n+"-d5"),T(n+"-shut",wait=2,settle=1.4,**XB)])+[ROOT,dict(FULL,name="hs-full")]
P["six"][0]["se"]=P["six"][0]["se"]+odds()
P["apx2"][1]["mini"]=P["apx2"][1]["mini"]+loose(halfslim())
def allcards(st):   # iPads show three cards before Load more
    out=[]
    for x in st:
        if x.get("name")=="menu-to-3": out.append(T("menu-all",id="menu-more",wait=1.5,shot=False,settle=0.8))
        out.append(x)
    return out
for _p in ("apx2",):
    for _r in P[_p]: _r["mini"]=allcards(_r["mini"])
def notes10():   # a source's number: the app's note, and Escape
    a=allcards(newmenu(OPENP("3","en",shot=False)))+IN("en",[RE("en-r",label="12",type="link",web=True),T("en-note",label="12",type="link",web=True,wait=2,settle=2,hit=False),KEY("en-1",ESC,settle=1.8),HAS("en-1-essay",id="reader-home"),KEY("en-2",ESC,settle=1.8),HAS("en-2-essay",id="reader-home")])
    return a+[ROOT]
P["apx2"][1]["mini"]+=loose(notes10())
def where10(i,n):   # where VoiceOver's frames stand after a scroll that has come to rest
    def at(k,secs): return [WAIT(secs),dict(LIST(n+"-l%d"%k),settle=0.1),S(n+"-p%d"%k,settle=0.1)]
    return newmenu(OPENP(i,n,shot=False))+IN(n,[END(n+"-foot",45,shot=False,settle=1),SEEK(n+"-list",**WR(i,0))]+at(0,6)+[NUDGE(n+"-n1",shot=False)]+at(1,1)+at(2,8)+[DOWN(n+"-d1",shot=False)]+at(3,1)+at(4,8)+[NUDGE(n+"-n2",shot=False)]+at(5,8))+[ROOT]
def searchin(q="octopus",has="octopus",n="si"):   # Search into a part of the appendix
    return [ROOT,tab("Home","h",shot=False),B("Search","s",shot=False,settle=1.6),FIELD,TYPE(q,n+"-typed",settle=2.5),LIST(n+"-typed-l"),T(n+"-open",id="search-row",has=has,wait=3,settle=3),LIST(n+"-l"),NUDGE(n+"-n"),DOWN(n+"-d")]+turn_(n)+[T(n+"-shut",wait=2,settle=1.4,**XB),ROOT,tab("Home","h",shot=False),S(n+"-home")]
P["six"][0]["duo"]+=where10("8","wh"); P["six"][0]["max"]+=where10("8","wh")+searchin()
def applink(i,n,quit=False):   # a reader at an early line taps "Appendix" in the page's own list of contents, and goes Home
    a=newmenu(OPENP(i,n,shot=False))+IN(n,[DOWN("d%d"%j,shot=False,settle=2.5) for j in range(6)]+[S(n+"-place",settle=2),NUDGE("nn",shot=False)])+[ROOT,tab("Home","h",shot=False),HAS(n+"-strip0",id="continue-reading"),S(n+"-home0")]
    a+=[T(n+"-go",id="continue-reading",wait=2,settle=3)]+IN(n,[RE(n+"-r",label="Appendix",type="link",web=True),S(n+"-line",settle=1),T(n+"-tapped",label="Appendix",type="link",web=True,wait=2,settle=3,hit=False)])
    if quit: a+=quitin(n)
    a+=[ROOT,tab("Home","h",shot=False),HAS(n+"-strip",id="continue-reading"),S(n+"-home")]+newmenu(OPENP(i,n+"-again"))+[S(n+"-again2",settle=1.5),ROOT]
    return a
P["link"]=[{"pro":AP+searchin()+applink("8","la"),"mini":loose(AP+allcards(applink("4","lb",True))+allcards(applink("6b","lc"))),"se":AP+applink("9","ld",True)}]
def held(i,n,to="Sources",pad=True,turn=1,x=True,home="portrait",other="left",downs=5):   # a reader high in an essay looks at a part by Contents, turns the device, closes it: is the essay's own place kept?
    a=newmenu(OPENP(i,n,shot=False))+IN(n,[DOWN("d%d"%j,shot=False,settle=2.2) for j in range(downs)]+[S(n+"-place",settle=2)]+([] if pad else [B("Contents","c",wait=2,settle=1.6,shot=False)])+[T(n+"-to",has=to,type="button",wait=2,settle=2.2),DOWN(n+"-down",shot=False),DOWN(n+"-down2")])
    for k in range(turn): a+=[dict(ROT(other,n+"-t%d"%k),settle=2.5),dict(ROT(home,n+"-tb%d"%k),settle=2.5)]
    if x: a+=[T(n+"-shut",wait=2,settle=1.6,**XB)]
    return a+STRIP(n)+[T(n+"-again",id="continue-reading",wait=2,settle=3)]
def heldset(pad,home,other): 
    k=dict(pad=pad,home=home,other=other)
    return held("4","h1",**k)+held("10","h2",**k)+held("3","h3",turn=0,**k)+held("5","h4",to="Small glossary",**k)+held("9","h5",turn=0,**k)+held("8","h6",x=False,**k)+held("6b","h7",**k)
SIDE=[ROT("left","side")]+AP
P["place"]=[{"mini":allcards(loose(SIDE+heldset(True,"left","portrait"))),"ipad":allcards(loose(SIDE+heldset(True,"left","portrait"))),"duo":AP+DUOPEN("opened")+heldset(False,"portrait","left")}]
P["place"]+=[dict(P["link"][0],mini=P["link"][0]["mini"]+loose(heldset(True,"portrait","left")[:0]))]
P["last"]=[{"ipad":loose(AP+halfslim()),"mini":loose(AP+halfslim())}]
def frames10(i="8",n="fr"):   # the told place of words and their drawn place, at rest, in the middle and at the end
    at=lambda k: [WAIT(6),dict(LIST(n+"-l%d"%k),settle=0.1),S(n+"-p%d"%k,settle=0.1)]
    return newmenu(OPENP(i,n,shot=False))+IN(n,at(0)+[DOWN("d%d"%j,shot=False) for j in range(6)]+at(1)+[NUDGE("n1",shot=False)]+at(2)+[RE(n+"-r",**WR(i,0))]+at(3)+[NUDGE("n2",shot=False)]+at(4)+[DOWN("d9",shot=False)]+at(5)+[NUDGE("n3",shot=False),NUDGE("n4",shot=False)]+at(6))+[ROOT]
P["last"][0]["max"]=[FRESH]+AP+[dict(x) for x in searchin(n="sj")]+frames10()
def turns10(i,n,start,to=None,back=False,pad=True,name="Sources"):   # the device starts one way, a part is opened by Contents, the device is turned once (or twice), Home
    a=[ROOT,ROT(start,n+"-held")]+newmenu(OPENP(i,n,shot=False))+IN(n,[DOWN("d%d"%j,shot=False,settle=2.4) for j in range(5)]+[S(n+"-place",settle=2)]+([] if pad else [B("Contents","c",wait=2,settle=1.6,shot=False)])+[T(n+"-to",has=name,type="button",wait=2,settle=2.2),DOWN(n+"-down",shot=False),DOWN(n+"-down2",settle=2)])
    if to: a+=[dict(ROT(to,n+"-t1"),settle=3)]
    if back: a+=[dict(ROT(start,n+"-t2"),settle=3)]
    return a+STRIP(n)+[T(n+"-again",id="continue-reading",wait=2,settle=3)]
def turnset(pad):
    U,L="portrait","left"
    return AP+turns10("2b","t1",L,None,pad=pad)+turns10("2b","t2",L,U,pad=pad)+turns10("4","t3",U,L,pad=pad)+turns10("10","t4",U,L,True,pad=pad)+turns10("4","t5",L,U,pad=pad)+turns10("8","t6",L,U,True,pad=pad)
P["turns"]=[{"mini":allcards(loose(turnset(True))),"pro":turnset(False),"se":turnset(False),"duo":AP+DUOPEN("opened")+turnset(False)[1:]}]
def quiz10(x="q"):   # A Likely Story's question, answered to its end
    return newmenu(OPENP("4",x,shot=False))+IN(x,[{"do":"until","label":"Not sure","type":"button","web":True,"name":x+"-seen","from":0.7,"to":0.4,"max":14},T(x+"-a",label="Passage A",type="button",web=True,wait=2,settle=1.2,hit=False),T(x+"-ns",label="Not sure",type="button",web=True,wait=2,settle=1.8,hit=False),LIST(x+"-l"),DOWN(x+"-answer"),DOWN(x+"-answer2")])+[ROOT]
def intopart(q,has,n): return [ROOT,tab("Home","h",shot=False),B("Search","s",shot=False,settle=1.6),FIELD,{"do":"clear","n":30,"name":"c","shot":False},TYPE(q,n+"-typed",settle=2.5),{"do":"until","id":"search-row","has":has,"name":n+"-row","from":0.45,"to":0.25,"max":8},T(n+"-open",id="search-row",has=has,wait=3,settle=3),LIST(n+"-l"),NUDGE(n+"-n"),DOWN(n+"-d")]+turn_(n)+[T(n+"-shut",wait=2,settle=1.4,**XB),ROOT,tab("Home","h",shot=False),S(n+"-home")]
P["srch"]=[{"pro":AP+intopart("octopus","Lobsters","s1")+intopart("Moffatt v. Air Canada","The Civil Resolution Tribunal","s2")+quiz10(),"mini":loose(AP+intopart("octopus","Lobsters","s1")+intopart("Moffatt v. Air Canada","The Civil Resolution Tribunal","s2")+allcards(applink("4","lb")))}]
def slow_(st):
    out=[]
    for x in st:
        out.append(x)
        if x.get("name")=="hs-half": out+=[WAIT(4),tab("Home","h",shot=False,settle=2)]
    return out
P["half"]=[{"ipad":slow_(loose(halfslim())),"mini":slow_(loose(halfslim()))}]
def quiz11(x="q"):
    return newmenu(OPENP("4",x,shot=False))+IN(x,[RE(x+"-r",label="Not sure",type="switch",web=True),T(x+"-a",label="Passage A",type="switch",web=True,wait=2,settle=1.2,hit=False),T(x+"-ns",label="Not sure",type="switch",web=True,wait=2,settle=1.8,hit=False),LIST(x+"-l"),NUDGE(x+"-answer"),DOWN(x+"-answer2")])+[ROOT]
P["final"]=[{"pro":AP+intopart("Lobsters, octopus","Lobsters","s1")+quiz11(),"mini":loose(AP+intopart("Lobsters, octopus","Lobsters","s1"))}]
def deep10(n,pad,how,i="2b",ch="What comes next",turn=0):   # a reader deep in an essay's own text, never in the appendix, turns the device: does Home still offer the essay?
    a=[FRESH]+AP
    if how=="search": a+=[ROOT,tab("Home","h",shot=False),B("Search","s",shot=False,settle=1.6),FIELD,TYPE("Lobsters, octopus",n+"-typed",settle=2.5),T(n+"-open",id="search-row",has="The government commissioned",wait=3,settle=3)]
    else:
        a+=newmenu(OPENP(i,n,shot=False))
        a+=IN(n,([] if pad else [B("Contents","c",wait=2,settle=1.6,shot=False)])+[T(n+"-to",has=ch,type="button",wait=2,settle=2.5)] if how=="contents" else [RE(n+"-r",label=ch,web=True)])
    a+=[NUDGE(n+"-n",shot=False,settle=2),DOWN(n+"-d",settle=3),WAIT(9),NUDGE(n+"-n2",shot=False,settle=2),WAIT(6),S(n+"-place")]
    if turn: a+=[dict(ROT("left",n+"-t1"),settle=4)]
    if turn>1: a+=[dict(ROT("portrait",n+"-t2"),settle=4)]
    return a+STRIP(n)+[ROT("portrait","up"),T(n+"-again",id="continue-reading",wait=2,settle=3)]
def deepset(pad): return deep10("a",pad,"search")+deep10("b",pad,"search",turn=2)+deep10("c",pad,"contents")+deep10("d",pad,"contents",turn=1)+deep10("e",pad,"scroll")+deep10("f",pad,"scroll",turn=1)
def deepset2(pad): return deep10("g",pad,"contents","10","Using LoRA",turn=1)+deep10("h",pad,"contents","10","Using LoRA",turn=2)+deep10("i",pad,"contents","10","Using LoRA")+deep10("j",pad,"contents","5","What else can this trick do?",turn=1)+deep10("k",pad,"contents","2b","The arguments",turn=1)
P["deep"]=[{"pro":deepset(False),"mini":allcards(loose(deepset(True))),"ipad":allcards(loose(deepset(True)))},{"pro":deepset2(False),"mini":allcards(loose(deepset2(True))),"ipad":allcards(loose(deepset2(True)))}]
def glide10(n,rest,how="search",turn=1,back=True):   # deep in the essay's own text, a swipe, a rest of so many seconds, a turn
    a=[FRESH]+AP
    if how=="search": a+=[ROOT,tab("Home","h",shot=False),B("Search","s",shot=False,settle=1.6),FIELD,TYPE("Lobsters, octopus",n+"-typed",settle=2.5),T(n+"-open",id="search-row",has="The government commissioned",wait=3,settle=3)]
    else: a+=newmenu(OPENP("2b",n,shot=False))+IN(n,([] if how=="pad" else [B("Contents","c",wait=2,settle=1.6,shot=False)])+[T(n+"-to",has="What comes next",type="button",wait=2,settle=2.5)])
    a+=[NUDGE(n+"-n",shot=False,settle=2),WAIT(16),DOWN(n+"-d",shot=False,settle=rest)]
    if turn: a+=[dict(ROT("left",n+"-t1"),settle=4)]
    if turn>1: a+=[dict(ROT("portrait",n+"-t2"),settle=4)]
    return a+STRIP(n)+[ROT("portrait","up")]+newmenu(OPENP("2b",n+"-re"))
def glideset(k): return glide10("a",0.1)+glide10("b",0.9)+glide10("c",3)+glide10("d",0.9,k)+glide10("e",0.9,turn=0)
P["glide"]=[{"pro":glideset("phone"),"se":glideset("phone"),"mini":allcards(loose(glideset("pad")))}]
P["row"]=[{"pro":AP+intopart("Lobsters, octopus","recognised","s3")+quitin("s3q")[:0],"mini":loose(AP+intopart("Lobsters, octopus","recognised","s3"))}]
if __name__=="__main__":
    R=P[sys.argv[1]]; out=sys.argv[2]; os.makedirs(out,exist_ok=True)
    for f in os.listdir(out): os.remove(out+"/"+f)
    for i,d in enumerate(R+([] if "live" in sys.argv else [{"end":[]}]),1): json.dump(d,open(f"{out}/{i}.json","w"),indent=0)
    print([{k:len(v) for k,v in r.items()} for r in R])
