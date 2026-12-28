"""The six-layout walk: every essay top to end, every experiment, gallery, Canon and a book, search, Settings, share; then text sizes, dark, offline."""
import json,sys; sys.path.insert(0,__file__.rpartition('/')[0] or '.'); from gen import *
NAMES={"2a":"feel","2b":"law","3":"toddler","4":"likely","5":"talking","6a":"finch","6b":"attention","7":"canon","8":"truck","9":"folding","10":"camera"}
LOWER=[False]
def LOW(i,g): return [{"do":"drag","y1":0.6,"y2":0.35,"name":"menu-lower","shot":False,"settle":0.8}] if LOWER[0] and i in ("6a","6b","7","8","9","10") else []
def essay(i,most=90,suffix=""):
    n=NAMES[i]+suffix
    return [ROOT,B("Menu","menu",shot=False,settle=1.0,group=n,need=True)]+(LOW(i,n) if suffix!="-ax5" else [{"do":"until","id":"tile-"+i,"from":0.62,"to":0.38,"max":16,"name":"menu-lower-ax5"}])+[T(n+"-open",id="tile-"+i,settle=2.5,need=True,group=n,hit=True),dict(W(n,max=most),group=n)]
OPEN=[{"do":"launch","name":"first-open","settle":2.5}]
def tabs(sfx=""): 
    return [ROOT,tab("Home","home"+sfx),tab("Latest","latest"+sfx),W("latest"+sfx,max=6,**{"from":0.66}),tab("Gallery","gallery"+sfx),tab("Experiments","experiments"+sfx),W("experiments"+sfx,max=5,**{"from":0.66})]
def cards(): 
    s=[ROOT,tab("Home","home-cards"),T("home-intro-closed",id="intro-close",wait=1)]
    for t in ["Still Point","Can Artificial Minds Feel","Who Learns Faster","A Likely Story","A Talking Machine","Who Killed Aldous","The AI-Future Canon","Your Order Is","Folding a Protein","Same Camera"]:
        s.append(T("card-"+t.replace(" ","-"),has=t,type="button",wait=2,settle=1.2))
    return s
def exps(sfx="",most=16):
    s=[]
    for n,t in enumerate(["The Mirror Search","Human or Machine","The Grammar Trap","The Stitched Movie","Where the Light Begins"],1):
        g="exp%d%s"%(n,sfx); s+=[ROOT,tab("Experiments","exp-tab",shot=False),T(g+"-open",has=t,type="button",settle=2,need=True,group=g,wait=4),dict(W(g,max=most),group=g)]
    return s
def misc(): 
    return [ROOT,tab("Gallery","gallery-top"),T("viewer",id="gallery-today",settle=2),T("viewer-about",id="viewer-about",wait=1.5),{"do":"drag","x1":0.85,"y1":0.4,"x2":0.15,"y2":0.4,"hold":0,"seconds":0.2,"name":"viewer-next","settle":2},ROOT,tab("Gallery","gallery-back"),
     B("Search","search",settle=1.5),{"do":"type","text":"memory","name":"search-typed","settle":1.5},{"do":"type","text":"\n","name":"search-done","settle":1.5},W("search-list",max=4),T("search-open",id="search-row",settle=3),ROOT,
     B("Menu","menu-open",settle=1.2),W("menu",max=4),B("Full site map","site-map",settle=1.2,wait=3),ROOT,B("Menu","menu-again",shot=False),B("Settings","settings",settle=1.5),W("settings",max=5),ROOT,
     B("Share","share-app",settle=2.5),{"do":"unshare","name":"share-away"}]
def book():
    return [ROOT,B("Menu","menu",shot=False)]+LOW("7","book")+[T("book-canon",id="tile-7",hit=True,settle=2.5,need=True,group="book")]+grp("book",[{"do":"until","has":"Open details for The Lifecycle","name":"book-in-sight"},T("book-open",has="Open details for The Lifecycle",settle=2.5),W("book",max=4),{"do":"shot","name":"book-dump","dump":True},B("Back","book-back",settle=2)])
def ends():
    return [ROOT,B("Menu","menu",shot=False),T("end-open",id="tile-3",hit=True,settle=2.5,need=True,group="fin")]+grp("fin",[{"do":"fling","times":26,"name":"fin","settle":1.5},T("end-readmore",has="Where to read more",wait=3,settle=1.5),W("end-further-reading",max=6),
     {"do":"fling","times":8,"name":"end-again","settle":1.2},T("end-share",has="Share, Share",type="button",wait=2,settle=1.5),{"do":"drag","y1":0.8,"y2":0.4,"name":"end-share-2","dump":True}])
def turned(): 
    return [ROOT,{"do":"rotate","to":"left","name":"turned-tabs","settle":2.5},T("turned-home",label="Home",settle=1.5,wait=3),T("turned-latest",label="Latest",settle=1.5,wait=3),T("turned-gallery",label="Gallery",settle=1.5,wait=3),T("turned-experiments",label="Experiments",settle=1.5,wait=3),B("Menu","menu",shot=False)]+LOW("10","turned")+[T("turned-essay",id="tile-10",hit=True,settle=3),W("turned-essay",max=5),B("Contents","turned-contents",settle=1.5),{"do":"rotate","to":"portrait","name":"turned-back","settle":2.5}]
def sized(to,sfx,most=40):
    return [ROOT,{"do":"host","what":"textsize","to":to,"name":"size"+sfx,"settle":2}]+([tab("Home","home-top"+sfx),W("home-scroll"+sfx,max=6)] if sfx=="-ax5" else [])+tabs(sfx)+[B("Menu","menu"+sfx,settle=1.2),B("Settings","settings"+sfx,settle=1.5,wait=3),W("settings"+sfx,max=8),ROOT,B("Search","search"+sfx,settle=1.5),{"do":"type","text":"memory\n","name":"search-done"+sfx,"settle":1.5}]+essay("8",most,sfx)+essay("7",12,sfx)+exps(sfx,6)
def dark(): return [ROOT,{"do":"host","what":"appearance","to":"dark","name":"dark","settle":2}]+tabs("-dark")+[B("Search","search-dark"),ROOT,B("Menu","menu-dark"),ROOT]+essay("2b",6,"-dark")+[B("Contents","contents-dark"),ROOT,tab("Gallery"),T("viewer-dark",id="gallery-today",settle=2),ROOT,{"do":"host","what":"appearance","to":"light","name":"light","shot":False}]
def offline(): return [{"do":"host","what":"textsize","to":"large","name":"size-normal","shot":False},ROOT,{"do":"launch","args":["-uiTestingOffline"],"name":"offline","settle":2.5}]+[ROOT]+tabs("-offline")+essay("9",8,"-offline")+exps("-offline",2)[:4]+[ROOT,tab("Gallery"),T("viewer-offline",id="gallery-today",settle=2),{"do":"drag","x1":0.85,"y1":0.4,"x2":0.15,"y2":0.4,"hold":0,"seconds":0.2,"name":"viewer-offline-next","settle":2}]
MOVE={"do":"drag","y1":0.72,"y2":0.3,"seconds":0.9,"hold":0,"settle":1.2}
def mv(n,name): return [dict(MOVE,name=f"{name}-{i}",shot=(i==n)) for i in range(1,n+1)]
def openit(i,name,g): return [ROOT,B("Menu","menu",shot=False,settle=1.0)]+LOW(i,g)+[T(name,id="tile-"+i,settle=2.5,need=True,group=g,hit=True)]
def finds():
    s=openit("9","f1-open","f1")+grp("f1",[{"do":"fling","times":1,"name":"f1-bar-down","burst":6,"gap":0.05},{"do":"fling","times":1,"dir":"down","name":"f1-bar-up","burst":6,"gap":0.05},
      B("Contents","f8-contents",settle=1.5),{"do":"drag","y1":0.8,"y2":0.6,"name":"f8-contents-moved"}, {"do":"tap","has":"Folding","type":"button","nth":1,"name":"f8-chapter","burst":8,"gap":0.08,"wait":2}])
    s+=openit("4","f6-first","f6")+grp("f6",mv(5,"f6-first-read"))+[ROOT,tab("Home","f6-home-after-first")]
    s+=openit("9","f6-second","f6b")+grp("f6b",mv(7,"f6-second-read"))+[ROOT,tab("Home","f6-home-after-second")]
    s+=openit("9","f6-again","f6c")+grp("f6c",[{"do":"fling","times":24,"name":"f6-second-finished"}])+[ROOT,tab("Home","f6-home-after-finished")]
    s+=openit("6b","f18-open","f18")+grp("f18",[{"do":"fling","times":26,"name":"f18-end"},{"do":"until","label":"Appendix","dir":"down","name":"f18-appendix","dump":True,"max":12},T("f18-shown",has="A. ",type="button",settle=1.5,wait=3),dict(MOVE,name="f18-shown-2")])
    s+=[ROOT,tab("Gallery","g",shot=False),T("f12-viewer",id="gallery-today",settle=2)]+[{"do":"drag","x1":0.85,"y1":0.4,"x2":0.15,"y2":0.4,"hold":0,"seconds":0.2,"name":"f12-next-%d"%i,"settle":1.5} for i in range(1,6)]
    s+=[ROOT,B("Menu","m",shot=False),B("Settings","f5-settings",wait=3),T("f2-about",has="About Artificial Minds",settle=2.5,shot=False),ROOT,B("Menu","m",shot=False),B("Settings","s",wait=3,shot=False),T("f17-privacy",has="Privacy policy",settle=2.5)]
    s+=[ROOT,tab("Experiments","e",shot=False),T("x5-open",has="Where the Light Begins",type="button",settle=2,need=True,group="x5")]+grp("x5",[{"do":"until","label":"Crow","name":"x5-column"},
      {"do":"dragel","has":"The line where experience","dy":0.12,"name":"x5-line"},{"do":"dragel","has":"Marker for artificial","dy":-0.15,"name":"x5-marker"},dict(MOVE,name="x5-answer",dump=True),dict(MOVE,name="x5-answer-2")])
    s+=[ROOT,tab("Experiments","e",shot=False),T("x1-open",has="The Mirror Search",type="button",settle=2,need=True,group="x1")]+grp("x1",[T("x1-begun",label="Begin",shot=False)]+[B("Continue","x1-c",shot=False,settle=1.2,wait=30) for _ in range(9)]+[T("x1-field",has="One line",type="field",wait=8,settle=1.5),{"do":"type","text":"a small hum behind the words","name":"x1-typed"},T("x1-filed",label="File it",type="button")])
    s+=openit("5","cm-open","cm")+grp("cm",[{"do":"fling","times":7,"name":"cm-moved","settle":0.3},{"do":"wait","seconds":4,"name":"cm-rested","settle":0}]+mv(6,"cm-read")+[{"do":"wait","seconds":4,"name":"cm-read-rested","settle":0}])
    return s
def tails():
    s=[]
    for i,m in (("2b",12),("3",14),("4",60),("5",62)):
        n=NAMES[i]+"-tail"; s+=openit(i,n+"-open",n)+grp(n,[{"do":"fling","times":40,"name":n+"-end"},W(n,max=m,**{"from":0.3,"to":0.72})])
    return s
E1=essay("2a")+essay("2b")+essay("3"); E2=essay("4")+essay("5")+essay("6a"); E3=essay("6b")+essay("7",120)+book(); E4=essay("8")+essay("9")+essay("10")+ends()
S5=exps(); S6=sized("accessibility-extra-extra-extra-large","-ax5",40); S7=sized("extra-small","-xs",30)+dark()+offline()
TABS=OPEN+tabs()+cards()+misc()+turned()
def menus(sfx=""): return [ROOT,B("Menu","menu-open"+sfx,settle=1.2),W("menu"+sfx,max=5),{"do":"drag","y1":0.35,"y2":0.8,"name":"menu-up"+sfx,"shot":False},{"do":"drag","y1":0.35,"y2":0.8,"name":"menu-up2"+sfx,"shot":False},B("Full site map","site-map"+sfx,settle=1.2,wait=3),ROOT,B("Menu","menu-again"+sfx,shot=False),B("Settings","settings"+sfx,settle=1.5),W("settings"+sfx,max=6)]
def fold(d,n): return [ROOT,{"do":"duo","degrees":d,"name":n,"settle":3}]
def short(steps,n):
    return [dict(s,max=min(s["max"],n)) if s.get("do")=="walk" else s for s in steps]
def finch(): return essay("6a")
LOWER[0]=True
OPENED=OPEN+fold(180,"opened")
E2=essay("4")+essay("5")+essay("6a"); E3=essay("6b")+essay("7",120)+book(); E4=essay("8")+essay("9")+essay("10")+ends(); S6=sized("accessibility-extra-extra-extra-large","-ax5",40); S7=sized("extra-small","-xs",30)+dark()+offline()
PLAN8=[{"duo":OPENED+tabs("-open")+menus("-open")+cards()+turned(),"ipad":OPEN+E3},{"duo":E1,"ipad":finch()+E4},{"duo":E2,"ipad":finds()},{"duo":short(E3,45),"ipad":S5+menus()},{"duo":E4+S5,"ipad":S6},{"duo":S6,"ipad":S7}]
PLAN9=[{"duo":OPEN+menus()+turned()+S5+S6,"ipad":OPEN+S6},{"duo":[{"do":"host","what":"textsize","to":"large","name":"size-normal","shot":False}]+fold(180,"opened")+S5+S6,"ipad":S7},{"duo":[{"do":"host","what":"textsize","to":"large","name":"size-normal","shot":False}]+E4},{"duo":S7},{"duo":fold(0,"folded")+S7}]
def tail(i,m):
    n=NAMES[i]+"-tail"; return openit(i,n+"-open",n)+grp(n,[{"do":"fling","times":40,"name":n+"-end"},W(n,max=m,**{"from":0.3,"to":0.72})])
NORM=[{"do":"host","what":"textsize","to":"large","name":"size-normal","shot":False}]
AXPART=[ROOT,{"do":"host","what":"textsize","to":"accessibility-extra-extra-extra-large","name":"size-ax5","settle":2},tab("Home","home-top-ax5"),W("home-scroll-ax5",max=6)]+essay("8",40,"-ax5")+essay("7",12,"-ax5")
PLAN9B=[{"duo":OPEN+menus()+turned()+S5+S6,"ipad":OPEN+AXPART+S7},{"duo":S7},{"duo":NORM+fold(180,"opened")+tail("6b",45)+tail("7",24)+tail("8",75)+tail("9",30)+S6},{"duo":S7}]
def cut(steps,name,n): return [dict(s,max=n) if s.get("name")==name else s for s in steps]
PLAN10=[{"duo":OPEN+turned()+S5+cut(S6,"truck-ax5",4)+NORM},{"duo":S7},{"duo":NORM+fold(180,"opened")+tail("6b",45)+tail("7",24)+tail("8",75)+tail("9",30)+AXPART},{"duo":S7}]
LOWER[0]=False
if __name__=="__main__":
    out,plan=sys.argv[1],sys.argv[2]
    P={"run8":0,"run9":0,"run9b":0,"run10":0,"reading":[TABS,E1,E2,E3,E4,finds()],"sizes":[OPEN+finds(),E4,S5,S6,S7],
       "duoread":[TABS,E1+E2,E3+E4,fold(180,"opened")+TABS[1:]+finds(),E1+E2,E3+E4],"duosize":[OPEN+menus()+turned()+S5+finds(),S6,S7,fold(180,"opened")+menus("-open")+turned()+S5,S6,S7]}
    if plan=="run8": R=PLAN8
    elif plan=="run9": R=PLAN9
    elif plan=="run9b": R=PLAN9B
    elif plan=="run10": R=PLAN10
    elif plan=="mixed":   # iPad beside the Duo
        a,b=P["reading"],P["duoread"]; R=[{"ipad":a[i] if i<len(a) else [], "duo":b[i]} for i in range(6)]
    elif plan=="duoopen": R=[{"duo":x} for x in [OPEN+fold(180,"opened")+tabs("-open")+cards()+E1,E2,E3,E4]]
    elif plan=="mixedsize":
        a,b=P["sizes"],P["duosize"]; a=[OPEN+a[2],a[3],a[4],a[0][1:]]; R=[{"ipad":a[i] if i<len(a) else [], "duo":b[i]} for i in range(6)]
    else: R=[{"all":r} for r in P[plan]]
    if plan=="sizes": R.append({"se":tails()})
    for i,r in enumerate(R,1): json.dump(r,open(f"{out}/{i}.json","w"),indent=0); print(i,{k:len(v) for k,v in r.items()})
