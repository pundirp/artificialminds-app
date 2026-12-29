"""Job 7 of brief 11: the way back, everywhere. python3 walk11f.py PLAN OUTDIR"""
import json,sys,os; sys.path.insert(0,__file__.rpartition('/')[0] or '.')
import walk11e; from walk11e import *
P={}
ARROW=lambda n: T(n,id="reader-back",wait=1.5,settle=2)
SWIPE=lambda n: {"do":"back","name":n,"settle":2}
ESCK=lambda n: KEY(n,ESC,settle=2)
ACT={"arrow":ARROW,"swipe":SWIPE,"escape":ESCK}
WHERE=lambda n: [HAS(n+"=settings",id="size-slider",wait=0.4),HAS(n+"=reader",id="reader-home",wait=0.4),HAS(n+"=arrow",id="reader-back",wait=0.4)]
MENU=lambda n="m",**k: B("Menu",n,shot=False,settle=1.3,wait=2)
def ctx(c,n):   # a place from which the Menu opens
    if c in("home","latest","gallery","experiments"): return [ROOT,tab(c.capitalize(),"t",shot=False,settle=1.2)]
    if c=="essay": return newmenu(OPENP("5",n+"-in",shot=False))+[DOWN("d",shot=False),DOWN("d",shot=False),NUDGE("nn",shot=False)]
    if c=="experiment": return EXP("The Mirror Search",n+"-in",shot=False)
    if c=="search": return [ROOT]+H()+[B("Search","s",shot=False,settle=1.4),FIELD,TYPE("octopus","ty",settle=1.8,shot=False),T(n+"-in",id="search-row",settle=2.5,shot=False)]
    if c=="about": return [ROOT]+H()+[MENU(),T(n+"-in",id="menu-about",wait=2,settle=2.5,shot=False)]
CTX=("home","latest","gallery","experiments","essay","experiment","search","about")
SH={"home":"ho","latest":"la","gallery":"ga","experiments":"ex","essay":"es","experiment":"xp","search":"se","about":"ab"}
def setways(row,cs):
    a=[]
    for c in cs:
        for w in("arrow","swipe","escape"):
            n="b1-%s-%s-%s"%(SH[c],row[:1].lower(),w)
            a+=ctx(c,n)+[MENU(),T("st",id="menu-settings",wait=2,settle=1.6,shot=False),T(n+"-row",has="About Artificial Minds" if row=="About" else "Privacy policy",wait=2,settle=2.4,type="button",shot=w=="arrow")]+WHERE(n+"-0")+[ACT[w](n)]+WHERE(n)
    return a+[ROOT]
def one(n,go,before=True):   # a page opened in one way, and left by the arrow, the swipe and Escape
    a=[]
    for w in("arrow","swipe","escape"): a+=go(n+"-"+w)+[S(n+"-"+w+"-in",settle=0.2),HAS(n+"-"+w+"-0=arrow",id="reader-back",wait=0.4),ACT[w](n+"-"+w)]+WHERE(n+"-"+w)
    return a
def essays():
    low=[DOWN("d",shot=False),DOWN("d",shot=False)]
    SR=lambda q,n,k=2: [ROOT]+H()+[B("Search","s",shot=False,settle=1.4),FIELD,TYPE(q,"ty",settle=1.8,shot=False),DOWN(n+"-from",settle=1.2),T(n+"-go",id="search-row",nth=k,settle=2.6,shot=False)]
    a=one("b2-home",lambda n: [ROOT]+H()+[{"do":"until","id":"band-4","name":"b","max":7,"from":0.7,"to":0.45,"shot":False},T("bb",id="band-4",wait=2,settle=1.6,shot=False),S(n+"-from",settle=0.2),T(n+"-go",id="open-card-read",wait=2,settle=2.6,shot=False)])
    a+=one("b2-latest",lambda n: [ROOT,tab("Latest","t",shot=False),tab("Latest","t",shot=False)]+low+[S(n+"-from",settle=0.5),T(n+"-go",has="A Likely Story",wait=2,settle=2.6,shot=False)])
    a+=one("b2-search",lambda n: SR("memory",n))
    a+=one("b2-chapter",lambda n: ctx("essay",n)+([] )+[S(n+"-from",settle=0.2),B("Contents","c",wait=2,settle=1.4,shot=False),T(n+"-go",idhas="contents-",has="run one yourself",type="button",wait=2,settle=2.4,shot=False),NUDGE("nn",shot=False)])
    a+=one("b2-link",lambda n: newmenu(OPENP("5",n+"-in",shot=False))+[RE("r",has="Who Killed Aldous Finch",type="link",web=True),NUDGE("nn",shot=False),S(n+"-from",settle=0.3),T(n+"-go",has="Who Killed Aldous Finch",type="link",web=True,wait=2,settle=3,hit=False,shot=False)])
    a+=one("b2-map",lambda n: ctx("essay",n)+[S(n+"-from",settle=0.2),MENU(),T("mm",has="Full site map",wait=2,settle=1.5,shot=False),T(n+"-go",has="A Likely Story",type="button",wait=2,settle=2.8,shot=False)])
    a+=one("b2-continue",lambda n: [ROOT]+H()+[S(n+"-from",settle=0.2),T(n+"-go",id="continue-reading",wait=2,settle=2.6,shot=False)])
    return a+[ROOT]
def exps():
    a=one("b3-tab",lambda n: [ROOT,tab("Experiments","t",shot=False),DOWN("d",shot=False),S(n+"-from",settle=0.3),T(n+"-go",has="The Stitched Movie",type="button",wait=2,settle=2.4,shot=False)])
    a+=one("b3-essay",lambda n: newmenu(OPENP("2a",n+"-in",shot=False))+[RE("r",has="The Grammar Trap",type="link",web=True),NUDGE("nn",shot=False),S(n+"-from",settle=0.3),T(n+"-go",has="The Grammar Trap",type="link",web=True,wait=2,settle=3,hit=False,shot=False)])
    a+=one("b3-search",lambda n: [ROOT]+H()+[B("Search","s",shot=False,settle=1.4),FIELD,TYPE("mirror search","ty",settle=1.8,shot=False),S(n+"-from",settle=0.2),T(n+"-go",id="search-row",settle=2.6,shot=False)])
    return a+[ROOT]
def pics():   # a picture is left by its Close, a pull down or Escape
    V={"close":lambda n: T(n,id="viewer-close",wait=1.5,settle=1.8),"pull":lambda n: {"do":"drag","x1":0.5,"y1":0.4,"x2":0.5,"y2":0.85,"seconds":0.25,"hold":0,"name":n,"settle":1.8},"escape":ESCK}
    G={"gallery":lambda n: [ROOT,tab("Gallery","t",shot=False),tab("Gallery","t",shot=False)]+[DOWN("d",shot=False),DOWN("d",shot=False)]+[S(n+"-from",settle=0.8),dict(XY(0.3,0.5,n+"-go"),settle=2.2)],
       "search":lambda n: [ROOT]+H()+[B("Search","s",shot=False,settle=1.4),FIELD,TYPE("lying down","ty",settle=1.8,shot=False),S(n+"-from",settle=0.2),T(n+"-go",id="search-row",settle=2.4)],
       "note":lambda n: ctx("essay",n)+[S(n+"-from",settle=0.2),MENU(),T("mm",id="menu-field",wait=2,settle=1,shot=False),TYPE("lying down\n","ty",settle=2,shot=False),T(n+"-go",id="search-row",settle=2.4)]}
    a=[]
    for g,go in G.items():
        for w,f in V.items(): n="b4-%s-%s"%(g,w); a+=go(n)+[f(n)]+WHERE(n)
    return a+[ROOT]
def out():   # the widget's picture and Spotlight's essay
    a=[LAUNCH("w-a",settle=4)]+addwid("b5")+wid_("b5")
    a+=[ROOT,tab("Latest","t",shot=False),{"do":"home","name":"hh","settle":2,"shot":False},SB(T("b5-widget-go",has="picture",wait=3,settle=4,shot=False)),{"do":"front","name":"fr","settle":1},S("b5-widget-in"),T("b5-widget",id="viewer-close",wait=2,settle=2)]+WHERE("b5-widget")+[ROOT]
    return a+walk11.P["steps"][3]["pro"][-0:0]
FQ="therm"
def fields():   # every field that finds something, with the same five letters
    def look_(n,go,fid): return go+[T("f",id=fid,wait=2,settle=0.8,shot=False),{"do":"clear","n":12,"name":"c","shot":False},TYPE(FQ,n,settle=2),LIST(n+"-l")]
    a=look_("b6-home",[ROOT]+H()+[B("Search","s",shot=False,settle=1.4)],"search-field")
    for t in("Latest","Gallery","Experiments"): a+=look_("b6-"+t.lower(),[ROOT,tab(t,"t",shot=False),B("Search","s",shot=False,settle=1.4,wait=2)],"search-field")
    for c in("home","gallery","essay","experiment","search","about"):
        n="b6-menu-"+c; a+=look_(n,ctx(c,n)+[MENU()],"menu-field")
        a+=[TYPE("\n",n+"-enter",settle=2),LIST(n+"-enter-l")]
    for c in("experiment","search","about"): n="b6-glass-"+c; a+=ctx(c,n)+[B("Search",n+"-open",wait=1.5,settle=1.6),TYPE(FQ,n,settle=2),LIST(n+"-l")]
    a+=[ROOT]+H()+[MENU(),T("b6-map",has="Full site map",wait=2,settle=1.5)]
    return a+[ROOT]
A7=[FRESH,LAUNCH("j7-open",settle=4)]
P["back1"]=[{"pro":A7+setways("About",CTX),"se":A7+setways("Privacy",CTX),"ipad":pad_(A7+setways("About",CTX)),"mini":pad_(A7+setways("Privacy",CTX))}]
P["back2"]=[{"pro":A7+essays(),"se":A7+exps()+pics(),"ipad":pad_(A7+essays()),"mini":pad_(A7+exps()+pics())}]
P["back3"]=[{"pro":A7+fields(),"se":A7+out(),"ipad":pad_(A7+fields()),"mini":pad_(A7+out())}]
CLR={"do":"clear","n":44,"name":"c","shot":False}
def SQ(q,n,**row): return [ROOT]+H()+[B("Search","s",shot=False,settle=1.4),FIELD,CLR,TYPE(q,n+"-from",settle=1.8),T(n+"-go",id="search-row",settle=2.6,shot=False,wait=3,**row)]
def again7():
    a=one("b7-essay",lambda n: SQ("memory",n,nth=1))+one("b7-exp",lambda n: SQ("grammar trap",n,has="The Grammar Trap"))
    for w,f in {"close":lambda n: T(n,id="viewer-close",wait=1.5,settle=1.8),"pull":lambda n: {"do":"drag","x1":0.5,"y1":0.4,"x2":0.5,"y2":0.85,"seconds":0.25,"hold":0,"name":n,"settle":1.8},"escape":ESCK}.items(): n="b7-pic-"+w; a+=SQ("lying down",n)+[S(n+"-in",settle=0.2),f(n)]+WHERE(n)
    for w in("arrow","swipe","escape"): n="b7-set-"+w; a+=SQ("memory",n,nth=1)+[MENU(),T("st",id="menu-settings",wait=2,settle=1.6,shot=False),T(n+"-row",has="Privacy policy",wait=2,settle=2.4,type="button",shot=False)]+WHERE(n+"-0")+[ACT[w](n)]+WHERE(n)
    # Settings, a page and one more: how many steps lead back
    a+=[ROOT]+H()+[MENU(),T("st",id="menu-settings",wait=2,settle=1.6,shot=False),T("b7-two-row",has="Privacy policy",wait=2,settle=2.4,type="button",shot=False),MENU(),T("st2",id="menu-settings",wait=2,settle=1.6),T("b7-two-row2",has="Privacy policy",wait=2,settle=2.4,type="button",shot=False),ARROW("b7-two-1")]+WHERE("b7-two-1")+[ARROW("b7-two-2")]+WHERE("b7-two-2")
    return a+[ROOT]
P["back4"]=[{"pro":A7+again7(),"ipad":pad_(A7+again7())}]
# build 65, when it stands: the two faults of job 7 first, then the eleven steps and Bold Text on an iPhone
CB=("essay","about","home","experiments")
def setsearch(row):   # Settings over a page from Search, with an empty field first
    a=[]
    for w in("arrow","swipe","escape"): n="b1-se-%s-%s"%(row[:1].lower(),w); a+=SQ("memory",n,nth=1)+[MENU(),T("st",id="menu-settings",wait=2,settle=1.6,shot=False),T(n+"-row",has="About Artificial Minds" if row=="About" else "Privacy policy",wait=2,settle=2.4,type="button",shot=w=="arrow")]+WHERE(n+"-0")+[ACT[w](n)]+WHERE(n)
    return a
W1=walk11.P["steps"]
P["b65"]=[{"pro":A7+setways("About",CB)+setsearch("About")+fields(),"se":A7+setways("Privacy",CB)+setsearch("Privacy"),"ipad":pad_(A7+setways("About",CB)+setsearch("About")+fields()),"mini":pad_(A7+setways("Privacy",CB)+setsearch("Privacy"))}]
P["b65b"]=[{"pro":A7+W1[0]["pro"]+W1[1]["pro"],"ipad":pad_(A7)+W1[0]["ipad"]+W1[1]["ipad"],"se":A7+press()+pages("")},{"pro":W1[2]["pro"]+W1[3]["pro"]+walk11c.P["bold"][0]["pro"],"ipad":W1[2]["ipad"]+W1[3]["ipad"]}]
# build 65: the five things that the owner asked for
FILM=lambda n: {"do":"film","name":n,"shot":False,"settle":0.8}
FILMEND=lambda n="fe": dict(CUT)
def five(pad,x=""):
    a=[]
    # an experiment from Search, with the keyboard put away first
    a+=one("b8-exp"+x,lambda n: [ROOT]+H()+[B("Search","s",shot=False,settle=1.4),FIELD,CLR,TYPE("grammar trap\n",n+"-from",settle=1.8),LIST(n+"-l"),T(n+"-go",id="search-row",nth=1,settle=2.6,shot=False,wait=3)])
    # 1 Contents: the page's numbers, and the Law's sections
    for i,n,go in(("2b","c1-law"+x,"What a chatbot may call itself"),("10","c1-lens"+x,"The three dictionaries"),("5","c1-five"+x,"How do you run one yourself"),("4","c1-four"+x,"Who watermarks text today"),("6b","c1-six"+x,"Picking the next word")):
        a+=newmenu(OPENP(i,n+"-in",shot=False))+[DOWN("d",shot=False),DOWN("d",shot=False),NUDGE("nn",shot=False)]+[B("Contents",n,wait=2,settle=1.6),LIST(n+"-l")]
        if go: a+=[RE("rr",idhas="contents-",has=go,type="button"),T(n+"-go",idhas="contents-",has=go,type="button",wait=2,settle=2.4),NUDGE("nn",shot=False)]+([] if pad else [B("Contents",n+"-after",wait=2,settle=1.4)])
    # 2 the icon of Copy link
    a+=newmenu(OPENP("5","c2-in"+x,shot=False))+[DOWN("d",shot=False),NUDGE("nn",shot=False),B("Share","c2-panel"+x,settle=1.6,wait=2)]
    a+=[FILM("home-c2-once"+x),B("Copy link","c2-t1"+x,settle=3.6,shot=False),FILMEND()]
    a+=[FILM("home-c2-twice"+x),B("Copy link","c2-t2"+x,settle=0.7,shot=False),B("Copy link","c2-t3"+x,settle=3.6,shot=False),FILMEND(),S("c2-rest"+x,settle=0.3),T("sc",id="share-close",wait=2,settle=1,shot=False)]
    # 5 About Still Point, in the Menu over the Gallery alone
    a+=[ROOT,tab("Gallery","t",shot=False),tab("Gallery","t",shot=False),MENU(),LIST("c5-menu-l"+x),S("c5-menu"+x,settle=0.2),T("c5-go"+x,id="menu-still-point",wait=2,settle=2.6),MENU(),S("c5-menu2"+x,settle=0.2),B("Close","mc",wait=1.5,settle=1,shot=False)]
    a+=[ROOT]+H()+[MENU(),HAS("c5-home=still"+x,id="menu-still-point",wait=1),S("c5-home"+x,settle=0.2),B("Close","mc",wait=1.5,settle=1,shot=False)]
    # 4 the Menu's field: over a tab the list comes back in Search, over a page the page comes back
    MF=lambda q,n: [MENU(),T("f",id="menu-field",wait=2,settle=0.8,shot=False),CLR,TYPE(q,n,settle=2),LIST(n+"-l")]
    n="c4-home"+x; a+=[ROOT]+H()+MF("therm",n)+[T(n+"-go",id="search-row",wait=2,settle=2.6),ARROW(n+"-back"),LIST(n+"-back-l")]
    n="c4-gal"+x; a+=[ROOT,tab("Gallery","t",shot=False)]+MF("lying down",n)+[T(n+"-go",id="search-row",wait=2,settle=2.4),T(n+"-back",id="viewer-close",wait=2,settle=1.8)]
    n="c4-es"+x; a+=ctx("essay",n)+MF("therm",n)+[T(n+"-go",id="search-row",wait=2,settle=2.6),ARROW(n+"-back")]+WHERE(n+"-back")+[ARROW(n+"-back2")]+WHERE(n+"-back2")
    n="c4-clear"+x; a+=[ROOT]+H()+MF("therm",n)+[CLR,S(n+"-empty",settle=1.2),TYPE("zzqx",n+"-none",settle=1.6),CLR,B("Close",n+"-shut",wait=1.5,settle=1)]
    return a+[ROOT]
P["b65c"]=[{"pro":A7+five(False),"se":A7+five(False),"ipad":pad_(A7+five(True)),"mini":pad_(A7+five(True))}]
def after(x=""):   # what comes after the way back to Settings: nothing may stay behind and come up later
    ST=[MENU(),T("st",id="menu-settings",wait=2,settle=1.6,shot=False)]; ROW=lambda n,w="About Artificial Minds": T(n,has=w,wait=2,settle=2.4,type="button",shot=False)
    SHUT=lambda n: B("Close",n,wait=1.5,settle=1.4)
    n="d1"+x; a=ctx("essay",n)+[S(n+"-place",settle=0.3)]+ST+[ROW(n+"-r"),ARROW(n+"-1")]+WHERE(n+"-1")+[ROW(n+"-r2","Privacy policy"),ARROW(n+"-2")]+WHERE(n+"-2")+[SHUT(n+"-3")]+WHERE(n+"-3")+[ARROW(n+"-4")]+WHERE(n+"-4")
    n="d2"+x; a+=ctx("essay",n)+ST+[ROW(n+"-r"),T(n+"-logo",id="reader-home",wait=2,settle=2)]+WHERE(n+"-logo")+newmenu(OPENP("4",n+"-next",shot=False))+[ARROW(n+"-5")]+WHERE(n+"-5")
    n="d3"+x; a+=[ROOT]+H()+ST+[ROW(n+"-r"),T(n+"-logo",id="reader-home",wait=2,settle=2)]+WHERE(n+"-logo")+newmenu(OPENP("4",n+"-next",shot=False))+[ARROW(n+"-6")]+WHERE(n+"-6")
    n="d4"+x; a+=ctx("essay",n)+ST+[ROT("left",n+"-t1"),ROW(n+"-r"),ARROW(n+"-7"),ROT("portrait",n+"-t2")]+WHERE(n+"-t2")+[SHUT(n+"-8")]+WHERE(n+"-8")
    n="d5"+x; a+=[ROOT,tab("Latest","t",shot=False),MENU(),T("f",id="menu-field",wait=2,settle=0.8,shot=False),CLR,TYPE("therm\n","ty",settle=1.8,shot=False),T(n+"-go",id="search-row",wait=2,settle=2.6,shot=False),ARROW(n+"-9"),SHUT(n+"-10"),tab("Home",n+"-home")]
    n="d6"+x; a+=[ROOT]+H()+[MENU(),T("f",id="menu-field",wait=2,settle=0.8,shot=False),CLR,TYPE("lying down\n","ty",settle=1.8,shot=False),T(n+"-go",id="search-row",wait=2,settle=2.4,shot=False),T(n+"-11",id="viewer-close",wait=2,settle=2),SHUT(n+"-12")]
    return a+[ROOT]
P["b65c"]=[{"pro":A7+five(False)+after(),"se":A7+five(False)+newmenu(OPENP("4","v4",shot=False))+[LONG("v4",max=70),ROOT],"ipad":pad_(A7+five(True)+after()),"mini":pad_(A7+five(True))}]
# on an iPad Contents is a column that stands open: its rows, a section tapped, and the mark right after it
def column():
    a=[]
    for i,n,go in (("2b","c9-law","What a chatbot may call itself"),("4","c9-four","Who watermarks text today")):
        a+=newmenu(OPENP(i,n))+[RE("rr",idhas="contents-",has=go,type="button"),T(n+"-go",idhas="contents-",has=go,type="button",wait=3,settle=2.6)]
    return a+[ROOT]
P["b65b"][0]["ipad"]=pad_(A7+column())+W1[0]["ipad"]+W1[1]["ipad"]
if __name__=="__main__":
    R=P[sys.argv[1]]; o=sys.argv[2]; os.makedirs(o,exist_ok=True)
    for f in os.listdir(o): os.remove(o+"/"+f)
    for i,d in enumerate(R+([] if "live" in sys.argv else [{"end":[]}]),1): json.dump(d,open(f"{o}/{i}.json","w"),indent=0)
    print([{k:len(v) for k,v in r.items()} for r in R])
