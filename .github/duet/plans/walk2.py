"""The second walk (DUET-BRIEF-2.md). python3 walk2.py PLAN OUTDIR"""
import json,sys; sys.path.insert(0,__file__.rpartition('/')[0] or '.')
from layouts import *
import layouts; layouts.LOWER[0]=True
S=lambda name,**k: dict({"do":"shot","name":name},**k)
WAIT=lambda s,name="w": {"do":"wait","seconds":s,"name":name,"shot":False,"settle":0}
REST=lambda name,**k: dict({"do":"drag","rest":0.45,"y1":0.7,"y2":0.35,"name":name,"settle":1.6},**k)
HOME=lambda n: [ROOT,tab("Home",n)]
ROT=lambda to,n: {"do":"rotate","to":to,"name":n,"settle":2.5}
def size(pc): return [ROOT,B("Menu","m",shot=False),B("Settings","s",shot=False,wait=3),T("size-%d"%pc,id="size-%d"%pc,wait=4),ROOT]
def first(ipad):
    s=[{"do":"launch","name":"first-open","settle":2.0},S("first-open-later",settle=0),W("home",max=5)]
    if ipad: s+=[T("band-5",id="band-5",wait=2),S("band-5-later"),T("band-12",id="band-12",wait=2),T("band-read",id="open-card-read",wait=2,settle=3)]+HOME("home-again")+[ROT("left","home-left"),T("band-3-left",id="band-3",wait=2),ROT("portrait","home-back")]
    else: s+=HOME("home-top")+[T("card-tap",has="A Likely Story",type="button",wait=2),S("card-tap-later"),ROT("left","home-left"),ROT("portrait","home-back")]
    s+=[ROOT,tab("Latest"),W("latest",max=4),tab("Gallery"),W("gallery",max=3),tab("Experiments"),W("experiments",max=3)]
    s+=[B("Menu","menu-open",settle=1.2),W("menu",max=4),B("Full site map","site-map",settle=1.2,wait=3),W("site-map",max=3),ROOT,B("Menu","menu-again",shot=False),B("Settings","settings",settle=1.5),W("settings",max=4)]
    s+=[{"do":"drag","y1":0.35,"y2":0.8,"name":"up","shot":False},{"do":"drag","y1":0.35,"y2":0.8,"name":"settings-top"}]+[T("size-%d"%p,id="size-%d"%p,wait=2) for p in (110,120,135,100)]
    s+=[REST("settings-rested",y1=0.75,y2=0.4),REST("settings-rested-2",y1=0.6,y2=0.3),ROOT]
    return s
READ=lambda n,name: mv(n,name)
def strip():
    s=HOME("strip-start")+openit("4","glance-open","gl")+[WAIT(4)]+HOME("strip-after-glance")
    s+=openit("4","read-open","rd")+grp("rd",READ(8,"read"))+[WAIT(14)]+HOME("strip-after-reading")
    s+=[B("Search","search",settle=1.5),{"do":"type","text":"octopus","name":"octopus-typed","settle":2},{"do":"type","text":"\n","name":"octopus-return","settle":2},REST("octopus-rested",y1=0.6,y2=0.4),REST("octopus-rested-2",y1=0.5,y2=0.3),T("octopus-open",id="search-row",settle=3),WAIT(3),B("Back","octopus-back",settle=1.5),ROOT]+HOME("strip-after-search")
    s+=[B("Search","search-2",settle=1.5),{"do":"type","text":"zzqx\n","name":"nothing","settle":2},ROOT]
    s+=openit("10","fin-open","fn")+grp("fn",READ(4,"fin-read")+[WAIT(16),{"do":"fling","times":26,"name":"fin-end","settle":2},WAIT(4)])+HOME("strip-after-finish")
    s+=[T("strip-tap",id="continue-reading",wait=3,settle=3)]+HOME("strip-end")
    return s
def swipe5():
    g="x5"; e=[ROOT,tab("Experiments","e",shot=False),T("x5-open",has="Where the Light Begins",type="button",settle=2,need=True,group=g)]
    return e+grp(g,[{"do":"until","label":"Crow","name":"x5-column"},{"do":"drag","y1":0.7,"y2":0.45,"x1":0.5,"x2":0.5,"seconds":0.5,"hold":0,"name":"x5-swipe-middle"},{"do":"drag","y1":0.45,"y2":0.7,"x1":0.8,"x2":0.8,"seconds":0.5,"hold":0,"name":"x5-swipe-right"},
      {"do":"drag","y1":0.7,"y2":0.4,"x1":0.75,"x2":0.75,"seconds":0.15,"hold":0,"name":"x5-swipe-fast"},{"do":"until","label":"Crow","dir":"down","name":"x5-column-2"},{"do":"dragel","has":"The line where experience","dy":0.12,"name":"x5-line"},{"do":"dragel","has":"Marker for artificial","dy":-0.15,"name":"x5-marker"},W("x5-rest",max=8)])
def mirror():
    g="x1"; return [ROOT,tab("Experiments","e",shot=False),T("x1-open",has="The Mirror Search",type="button",settle=2,need=True,group=g)]+grp(g,[T("x1-begun",label="Begin")]+[B("Continue","x1-c%d"%i,shot=(i in(1,8)),settle=1.2,wait=30) for i in range(9)]+[T("x1-field",has="One line",type="field",wait=8,settle=1.5),{"do":"type","text":"a small hum behind the words","name":"x1-typed"},T("x1-filed",label="File it",type="button",settle=2),W("x1-after",max=7)])
def quiz():
    g="x2"; h="x3"; k="x4"
    return [ROOT,tab("Experiments","e",shot=False),T("x2-open",has="Human or Machine",type="button",settle=2,need=True,group=g)]+grp(g,[T("x2-choice",label="Human",type="button"),T("x2-reveal",has="Reveal",type="button",settle=2),W("x2-after",max=9)])+\
     [ROOT,tab("Experiments","e",shot=False),T("x3-open",has="The Grammar Trap",type="button",settle=2,need=True,group=h)]+grp(h,[T("x3-word",label="It",wait=3),W("x3",max=14)])+\
     [ROOT,tab("Experiments","e",shot=False),T("x4-open",has="The Stitched Movie",type="button",settle=2,need=True,group=k)]+grp(k,[{"do":"until","label":"Start the flicker","name":"x4-button"},T("x4-start",label="Start the flicker",wait=2,burst=6,gap=0.4),W("x4",max=14)])
def gallery():
    s=[ROOT,tab("Gallery","g-top"),T("g-line",has="About Still Point",wait=2,settle=2),T("g-line-shut",has="About Still Point",wait=2,settle=2)]+[dict(MOVE,name="g-down-%d"%i,shot=i==6) for i in range(1,7)]
    s+=[ROT("left","g-left"),ROT("portrait","g-portrait"),{"do":"terminate","name":"quit","shot":False},{"do":"launch","name":"g-relaunch","settle":2.5},S("g-relaunch-later")]
    s+=[{"do":"tapxy","x":0.3,"y":0.45,"name":"g-picture","settle":2},{"do":"drag","x1":0.85,"y1":0.4,"x2":0.15,"y2":0.4,"hold":0,"seconds":0.2,"name":"g-next","settle":2},{"do":"pinch","scale":2.5,"name":"g-pinched","settle":1.5},{"do":"pinch","scale":0.3,"name":"g-pinched-back","settle":1.5},T("g-about",id="viewer-about",wait=1.5),T("g-about-off",id="viewer-about",wait=1.5),ROT("left","g-viewer-left"),ROT("portrait","g-viewer-back"),ROOT,S("g-closed"),{"do":"launch","args":["-uiTestingOffline"],"name":"off","settle":2.5}]+HOME("off-home")+[tab("Latest","off-latest"),tab("Gallery","off-gallery"),tab("Experiments","off-exp"),W("off-exp",max=3)]+openit("8","off-essay","of")+[{"do":"launch","name":"online","settle":2}]
    return s
def endof(i,up=3):
    n=NAMES[i]+"-end"; return openit(i,n+"-open",n)+grp(n,[{"do":"fling","times":42,"name":n},W(n+"-up",max=up,**{"from":0.3,"to":0.72})])
ALL=["2a","2b","3","4","5","6a","6b","7","8","9","10"]
def ends2(): return sum([endof(i) for i in ALL],[])
def big(ids,most=130): return size(135)+sum([essay(i,most,"-135") for i in ids],[])
def finish():   # a slow read to the end of a short essay's own text, then Home
    g="slow"; return openit("10","slow-open",g)+grp(g,[B("Contents","slow-contents",settle=1.5),T("slow-conclusion",label="Conclusion",type="button",wait=3,settle=2),WAIT(6)]+sum([[dict(MOVE,name="slow-%d"%i,settle=2.5),S("slow-%d-rested"%i,settle=2)] for i in range(1,7)],[])+[WAIT(6)])+HOME("slow-strip")
def mark():     # what Contents marks while you swipe, and two seconds later
    g="mark"; return openit("4","mark-open",g)+grp(g,sum([[dict(MOVE,name="mark-%d"%i,settle=0.1,seconds=0.4),S("mark-%d-rested"%i,settle=2.5)] for i in range(1,9)],[]))
def longsearch(): return [ROOT,B("Search","ls",settle=1.5,shot=False),{"do":"type","text":"memory","name":"ls-typed","settle":2},{"do":"type","text":"\n","name":"ls-return","settle":2},REST("ls-rested",y1=0.65,y2=0.35),REST("ls-rested-2",y1=0.6,y2=0.3),REST("ls-rested-3",y1=0.5,y2=0.25),dict(MOVE,name="ls-lower"),dict(MOVE,name="ls-lower-2"),ROOT]
def ax5(exp=True):
    x="-ax5"
    return [ROOT,{"do":"host","what":"textsize","to":"accessibility-extra-extra-extra-large","name":"size-ax5","settle":2.5}]+HOME("home"+x)+[W("home-scroll"+x,max=3),tab("Latest","latest"+x),tab("Gallery","gallery"+x),tab("Experiments","experiments"+x),B("Menu","menu"+x,settle=1.2),B("Settings","settings"+x,settle=1.5,wait=3),W("settings"+x,max=8),ROOT,B("Search","search"+x,settle=1.5),{"do":"type","text":"memory\n","name":"search-done"+x,"settle":1.5},{"do":"drag","y1":0.6,"y2":0.3,"name":"search-scrolled"+x},ROOT]+(exps(x,3)[-4:]+exps(x,3)[:4] if exp else [])
def keep(): return [ROOT,B("Menu","m",shot=False),B("Settings","keep-settings",wait=3),{"do":"drag","y1":0.7,"y2":0.5,"name":"keep-lower"},B("Keep","keep-tapped",wait=3,settle=2),WAIT(45),S("keep-later"),WAIT(45),S("keep-later-2"),ROOT]+HOME("keep-home")+[tab("Latest","keep-latest"),tab("Gallery","keep-gallery"),tab("Experiments","keep-experiments"),{"do":"launch","args":["-uiTestingOffline"],"name":"keep-off","settle":2.5}]+HOME("keep-off-home")+[tab("Gallery","keep-off-gallery"),{"do":"launch","name":"keep-online","settle":2}]
def closed():
    g="col"; return openit("9","col-open",g)+grp(g,[B("Close","col-closed",wait=3,settle=2),dict(MOVE,name="col-read"),ROT("left","col-left"),ROT("portrait","col-back"),{"do":"fling","times":42,"name":"col-end","settle":2},ROT("left","col-end-left"),ROT("portrait","col-end-back"),B("Contents","col-again",wait=3)])
def extras():
    return essay("3",26)+size(135)+[B("Menu","m",shot=False),B("Settings","xl-settings",wait=3),{"do":"drag","y1":0.75,"y2":0.6,"name":"xl-settings-lower"},ROOT,tab("Experiments","e",shot=False),T("xl-exp1",has="The Mirror Search",type="button",settle=2),B("Share","exp-share",settle=3),{"do":"unshare","name":"share-away"}]+size(100)+endof("7",0)+openit("7","canon-return","cr")+[dict(MOVE,name="canon-return-up",y1=0.3,y2=0.7,group="cr")]+[ROOT]
def timeline(n="tl"):
    g=n; return openit("4",n+"-open",g)+grp(g,[B("Contents",n+"-contents",settle=1.5,wait=3,shot=False),T(n+"-jump",has="Timeline",type="button",wait=3,settle=2),WAIT(8),S(n+"-rested"),dict(MOVE,name=n+"-1"),WAIT(6),S(n+"-1-rested"),dict(MOVE,name=n+"-2"),WAIT(6),S(n+"-2-rested")])
def handle(ox=-71,oy=18):
    g="h5"; e=[ROOT,tab("Experiments","e",shot=False),T("h5-open",has="Where the Light Begins",type="button",settle=2,need=True,group=g)]
    return e+grp(g,[{"do":"until","label":"Crow","name":"h5-column"},{"do":"dragel","label":"Crow","ox":ox,"oy":oy,"dy":0.12,"name":"h5-line","settle":1.5},{"do":"dragel","has":"minds go?","dy":-0.2,"name":"h5-marker","settle":1.5},S("h5-after")])
P={
 "duo":[{"duo":OPEN+tabs()+menus()+longsearch()+swipe5(),"ipad":OPEN+tabs()+closed()+longsearch(),"pro":OPEN+finds()},
        {"duo":essay("4",60),"ipad":ax5(),"pro":keep()+misc()},
        {"duo":essay("6b",55),"ipad":AXPART[4:],"pro":book()+ax5()+NORM},
        {"duo":ax5()+NORM+fold(180,"opened")+tabs("-open")+swipe5(),"ipad":NORM+turned()+exps("",4),"pro":extras()},
        {"duo":essay("4",45,"-open")+ax5(False)}],
 "small":[{"se":OPEN+tabs()+menus()+swipe5()+essay("4",60),"max":OPEN+finds(),"mini":OPEN+tabs()+menus()+essay("4",45)+mark()},
          {"se":essay("6b",85)+longsearch(),"max":essay("4",50)+essay("6b",45),"mini":essay("6b",40)+longsearch()+closed()},
          {"se":essay("7",130),"max":misc()+longsearch()+book(),"mini":essay("6a",30)+swipe5()+mirror()},
          {"se":essay("6a",60)+ax5(),"max":ax5()+NORM,"mini":ax5()+NORM},
          {"se":NORM+big(["8"],120)}],
 "big":[{"pro":OPEN+big(["8"],150),"max":OPEN+big(["2b"],45)+big(["10"])[4:],"ipad":OPEN+big(["8"],110)},{"pro":big(["4"])[4:],"max":big(["2a","7"],80)[4:],"ipad":big(["4","6b"])[4:]},{"pro":big(["6b","6a"])[4:],"max":big(["5"])[4:],"ipad":big(["9"],110)[4:]},{"pro":big(["9"],110)[4:],"max":big(["3"])[4:],"ipad":big(["2a","10"])[4:]},{"pro":size(100)+handle()+timeline()+finish()+mark(),"ipad":size(100)+handle(-79,31)+timeline()+finish()+mark(),"max":size(100)+essay("4",52)}],
 "blind":[{"pro":first(False),"ipad":first(True)},{"all":strip()},{"all":swipe5()+mirror()},{"all":gallery()},{"all":quiz()},{"all":ends2()}],
}
if __name__=="__main__":
    R=P[sys.argv[1]]; out=sys.argv[2]
    import os
    for i in range(1,11):
        d=R[i-1] if i<=len(R) else {"end":[]}
        if i<=len(R)+1: json.dump(d,open(f"{out}/{i}.json","w"),indent=0)
    print([{k:len(v) for k,v in r.items()} for r in R])
