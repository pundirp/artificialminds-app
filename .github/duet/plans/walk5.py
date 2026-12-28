"""The walk of brief 4. python3 walk5.py PLAN OUTDIR"""
import json,sys,os; sys.path.insert(0,__file__.rpartition('/')[0] or '.')
import walk4; from walk4 import *
RESULT=lambda q,n: [ROOT,B("Search","s",settle=1.4,shot=False),{"do":"tap","id":"search-field","name":"f","settle":1.0,"shot":False},{"do":"clear","n":24,"name":"c","shot":False},TYPE(q,n+"-typed"),T(n+"-result",id="search-row",settle=2.2)]
def g10(x=""):
    a=[LAUNCH("open"+x)]
    # G1: the fault as found: a result looked at for two seconds, a swipe back, the same article from the Menu
    a+=RESULT("octopus","g1"+x)+[BACK("g1-back"+x),ROOT]+OPENP("2b","g1-menu"+x)+IN("g1-menu"+x,[S("g1-later"+x,settle=1.2)])
    a+=RESULT("shirt","g2"+x)+[ROOT]+OPENP("6b","g2-menu"+x)+IN("g2-menu"+x,[S("g2-later"+x,settle=1.2)])
    # G3: an article read for half a minute, then glanced at through a search: its own place must stay
    a+=OPENP("4","g3-read"+x)+IN("g3-read"+x,[DOWN("d%d"%i,shot=False,settle=2.2) for i in range(9)]+[S("g3-left"+x,settle=1),BACK("b",shot=False)])
    a+=RESULT("watermark","g3"+x)+[BACK("g3-back"+x),ROOT]+OPENP("4","g3-menu"+x)+IN("g3-menu"+x,[S("g3-later"+x,settle=1.2)])
    # G4: a glance, the app quit, the app opened again, the article from the Menu and from Continue reading on Home
    a+=RESULT("thermostat","g4"+x)+[{"do":"terminate","name":"q","shot":False},LAUNCH("g4-again"+x,settle=3),S("g4-front"+x)]+HOME("g4-home"+x)
    a+=RESULT("knight","g5"+x)+[ROOT]+HOME("g5-home"+x)+[{"do":"until","id":"continue-reading","name":"g5-strip"+x,"max":3},T("g5-strip-open"+x,id="continue-reading",wait=2,settle=3)]
    return a
def rows(x=""):   # N4: a finger scrolls over an article's own list of contents, and over an experiment's
    def three(p,has): return [{"do":"until","has":has,"name":p+"-list"+x,"max":14},{"do":"dragel","has":has,"dy":-0.15,"name":p+"-dragged"+x,"settle":1.5},{"do":"dragel","has":has,"dy":0.1,"name":p+"-dragged-2"+x,"settle":1.5}]
    return OPENP("3","n4"+x)+IN("n4"+x,three("n4","45 million words against"))+EXP("Stitched Movie","n4x"+x)+IN("n4x"+x,three("n4x","A change in plain sight"))
def glances(x=""):   # each: a result looked at for two seconds, back, the same article from the Menu
    a=[LAUNCH("open"+x)]
    for q,i,g in (("shirt","6b","h1"),("Moffatt","2b","h2"),("babbling","3","h3")):
        a+=RESULT(q,g+x)+[BACK(g+"-back"+x),ROOT]+OPENP(i,g+"-menu"+x)+IN(g+"-menu"+x,[S(g+"-later"+x,settle=1.2)])
    # an article read for half a minute, then glanced at: its own place stays
    a+=OPENP("4","h4-read"+x)+IN("h4-read"+x,[DOWN("d%d"%i,shot=False,settle=2.2) for i in range(9)]+[S("h4-left"+x,settle=1),BACK("b",shot=False)])
    a+=RESULT("watermark","h4"+x)+[BACK("h4-back"+x),ROOT]+OPENP("4","h4-menu"+x)+IN("h4-menu"+x,[S("h4-later"+x,settle=1.2)])
    # a glance, the app quit and opened again: what comes up, and what the strip on Home opens
    a+=RESULT("Finch","h5"+x)+[{"do":"terminate","name":"q","shot":False},LAUNCH("h5-again"+x,settle=3),S("h5-front"+x)]+HOME("h5-home"+x)+[{"do":"until","id":"continue-reading","name":"h5-strip"+x,"max":3},T("h5-strip-open"+x,id="continue-reading",wait=2,settle=3)]
    return a
def gal(x=""): return [ROOT,tab("Gallery","gal"+x,settle=2),W("gal"+x,max=5)]
P["cure1b"]=[{"pro":glances()+gal(),"ipad":glances()+gal(),"duo":gal("-fold")+[ROOT]+fold(180,"opened")+gal("-open")}]
P["cure1"]=[{"all":g10()+rows()}]
ELEVEN=["2a","2b","3","4","5","6a","6b","7","8","9","10"]
def topend(i,x=""):   # one refreshed article: its top, Continue reading, Load more, the share row
    n=NAMES[i]+"-n"+x
    return OPENP(i,n)+IN(n,[S(n+"-top",settle=1),END(n+"-foot",45),{"do":"until","label":"Continue reading","dir":"down","name":n+"-continue","max":10,"from":0.35,"to":0.7},{"do":"until","label":"Load more","name":n+"-load","max":6,"from":0.6,"to":0.42,"shot":False},T(n+"-loaded",label="Load more",type="button",wait=2,settle=1.5),END("f",8,shot=False),S(n+"-end",settle=1)])
def sharerow(i,x=""):
    n=NAMES[i]+"-s"+x
    return OPENP(i,n)+IN(n,[END("f",45,shot=False),{"do":"until","has":"Share this article","dir":"down","name":n+"-row","max":6,"from":0.4,"to":0.6},T(n+"-panel",has="Share this article",wait=2,settle=1.5),T("c",id="share-close",wait=2,shot=False)])
def policy(x=""): return [ROOT,B("Menu","m",shot=False),T("st",id="menu-settings",settle=1.5,shot=False),{"do":"until","has":"Privacy policy","name":"set"+x,"max":4,"from":0.7,"to":0.4,"shot":False},T("privacy-top"+x,has="Privacy policy",settle=3),W("privacy"+x,max=6),ROOT]
def five(x="",m=7): return sum([EXP(h,k+x)+IN(k+x,[W(k+x,max=m)]) for h,k in (("Human or Machine","x2"),("Grammar Trap","x3"),("Stitched Movie","x4"),("Where the Light Begins","x5"))],[])
P["new12"]=[{"all":[LAUNCH("open")]+sum([topend(i) for i in ELEVEN[:6]],[])},{"all":sum([topend(i) for i in ELEVEN[6:]],[])+sharerow("2b")},{"all":MIRROR()+policy()+five()}]
def full(ids,x="-f"): return sum([OPENP(i,NAMES[i]+x)+IN(NAMES[i]+x,[W(NAMES[i]+x,max=75)]) for i in ids],[])
P["full1"]=[{"all":[LAUNCH("open")]+full(ELEVEN[:4])},{"all":full(ELEVEN[4:6])}]
P["full2"]=[{"all":[LAUNCH("open")]+full(ELEVEN[6:9])},{"all":full(ELEVEN[9:])}]
def grey(x=""):   # the lower part of a sheet after a turn, both directions, each from a fresh start; and typed in the Menu's field
    a=[]
    for to in ("left","right"):
        look=lambda n: [ROOT,B("Menu",n+"-menu",settle=1.8),B("Close","s",wait=2,shot=False),ROOT,B("Search",n+"-search",settle=1.8),ROOT]
        a+=[ROT("portrait","up"),LAUNCH("g-"+to+x),ROOT,B("Search","s0",settle=1.6,shot=False),{"do":"tap","id":"search-field","name":"f","settle":1.0,"shot":False},TYPE("mem","g-"+to+x+"-typed"),ROOT,ROT(to,"g-"+to+x+"-turned")]+look("g-"+to+x)
        a+=OPENP("6b","g-"+to+x+"-read")+[S("g-"+to+x+"-article",settle=1),ROOT,ROT("portrait","g-"+to+x+"-back")]+look("g-"+to+x+"-back")
        a+=[LAUNCH("gm-"+to+x),ROOT,B("Menu","m0",settle=1.6,shot=False),{"do":"tap","type":"field","name":"gm-field","settle":1.0,"shot":False},TYPE("mem","gm-"+to+x+"-typed"),ROOT,ROT(to,"gm-"+to+x+"-turned")]+look("gm-"+to+x)+[ROT("portrait","up2",shot=False)] if False else []
    return a
P["duo"]=[{"duo":[LAUNCH("open")]+gal("-fold")+[ROOT]+fold(180,"opened")+gal("-open")}]
P["grey"]=[{"all":loose(grey())}]
def SAY(q,has,n,**k): return RESULT(q,n)[:-1]+[{"do":"wait","seconds":1.5,"name":"w","shot":False},{"do":"until","has":has,"name":n+"-row","max":5,"shot":False},T(n+"-result",id="search-row",has=has,settle=2.2,**k)]
def glances2(x="-c"):   # each: one result, picked by its words, looked at for two seconds; back; the same article from the Menu
    a=[LAUNCH("open"+x)]
    for q,has,i,g in (("shirt","one transformer predicts how a protein","6b","h1"),("Moffatt","Moffatt took the airline","2b","h2"),("Harry Potter","Four Harry Potter","3","h3")):
        a+=SAY(q,has,g+x)+[BACK(g+"-back"+x),ROOT]+OPENP(i,g+"-menu"+x)+IN(g+"-menu"+x,[S(g+"-later"+x,settle=1.2)])
    return a
P["cure2"]=[{"pro":glances2(),"mini":glances2()+loose(grey()),"ipad":loose(grey())}]
FIELD={"do":"tap","id":"search-field","name":"f","settle":1.0,"shot":False}
def withfield(a):   # the field is tapped before anything is typed in Search
    out=[]
    for s in a:
        if s["do"]=="type" and s.get("in") is None: out+=[FIELD,{"do":"clear","n":24,"name":"c","shot":False}]
        out.append(s)
    return out
def rev5():
    R=[r["all"] for r in walk4.review()]; ix=lambda a,n: [k for k,s in enumerate(a) if s["name"]==n][0]
    r7=R[2][:ix(R[2],"r8-gallery")]; about=R[2][ix(R[2],"r8-gallery"):ix(R[2],"r8-found")]
    A=walk4.again(False); r9=[s for s in A if "r9b" in s["name"] or s.get("group","").startswith("r9b")]
    i=ix(A,"r9b-open") if any(s["name"]=="r9b-open" for s in A) else None
    r9=walk4.EXP("Where the Light Begins","r9b")+[s for s in A if s.get("group")=="r9b" and s["name"]!="r9b-open"]
    pic=lambda t,n: [{"do":"until","label":t,"type":"button","name":n+"-found","max":8,"from":0.7,"to":0.4,"shot":False},T(n+"-picture",label=t,type="button",settle=3)]
    r8=about+pic("Eight Hundred Years on One Stone","r8")+[D(S("r8-labels",settle=0.2)),T("r8-note",id="viewer-about",wait=2,settle=1.5),T("r8-note-shut",id="viewer-about",wait=2,settle=1),B("More","r8-more",settle=1.2),B("Copy link","r8-copied",settle=0.8),B("More","r8-more-2",settle=1.2,shot=False),B("Save to Photos","r8-save",settle=2.5),SB(T("r8-allowed",id="kTCCServicePhotosAdd-allow-button",type="button",wait=3,settle=0.8)),S("r8-saved",settle=0.1),S("r8-saved-later",settle=2),B("More","r8-more-3",settle=1.2,shot=False),B("Share","r8-share",settle=3),{"do":"unshare","name":"away"},ROOT]
    r11=[s for s in R[3][ix(R[3],"r11-home"):] if s["name"]!="r11-open"]
    r10=R[3][:ix(R[3],"r11-home")]
    return [{"all":withfield(R[0])},{"all":R[1]},{"all":withfield(r7)+r8+r9},{"all":r10+r11}]
P["rev5"]=rev5()
_r=[r["all"] for r in rev5()]
P["rest1"]=[{"se":_r[0],"pro":_r[0],"mini":glances2()},{"se":_r[1],"pro":_r[1],"mini":loose(grey())},{"se":_r[2],"pro":_r[2],"ipad":loose(grey())},{"se":_r[3],"pro":glances2()+[ROOT]+_r[3]}]
def more(i):   # Load more on a page at rest, on the small phone, where the first try tapped while the page still moved
    n=NAMES[i]+"-m"
    return OPENP(i,n)+IN(n,[END("f",45,shot=False),{"do":"until","label":"Load more","name":n+"-load","dir":"down","max":6,"from":0.45,"to":0.6,"settle":3},{"do":"wait","seconds":2,"name":"w","shot":False},T(n+"-loaded",label="Load more",type="button",wait=2,settle=2),END("f",8,shot=False),S(n+"-end",settle=1.5)])
P["rest1"][3]["se"]=[LAUNCH("open-m")]+sum([more(i) for i in ("4","7","9","10")],[])+[ROOT]+P["rest1"][3]["se"]
P["rest1"][2]["ipad"]=[LAUNCH("open-p"),ROOT,B("Menu","m",shot=False),T("st",id="menu-settings",settle=1.8),T("privacy-top",has="Privacy policy",hit=True,settle=3),W("privacy",max=4),ROOT]+P["rest1"][2]["ipad"]
_pol=[ROOT,B("Menu","m",shot=False),T("st",id="menu-settings",settle=1.8),T("privacy-top",has="Privacy policy",hit=True,settle=3),W("privacy",max=4),ROOT]
P["fulls"]=[{"se":[LAUNCH("open")]+full(["4","7","3","6a"]),"ipad":[LAUNCH("open")]+_pol+full(["2a","2b","3","4"])},{"se":full(["2b","8","5","2a"]),"ipad":full(["5","6a","6b","7"])},{"se":full(["9","10","6b"]),"ipad":full(["8","9","10"])}]
_t=walk4.third(); _r9=[x for x in _t if x["name"].startswith("r9c") and x["name"]!="r9c-open"]
def step2(): return [LAUNCH("r2-open"),ROOT,tab("Home","r2-home",settle=1.5),T("r2-band",id="band-4",wait=3,settle=1.8),XY(0.5,0.45,"r2-card-tapped",settle=2.5),HAS("r2-in-reader",id="reader-home"),T("r2-logo",id="reader-home",wait=3,settle=1.8),HAS("r2-card-shut",id="open-card-line")]
_q=rev5(); _a=_q[0]["all"]; _x=[k for k,s in enumerate(_a) if s["name"]=="r2-open"][0]; _y=[k for k,s in enumerate(_a) if s["name"]=="r2-card-shut"][0]
_a=_a[:_x]+step2()+_a[_y+1:]
_c=[s for s in _q[2]["all"] if s.get("group")!="r9b" and s["name"]!="r9b-open"]+EXP("Where the Light Begins","r9c")+[s for s in _r9]
P["last"]=[{"se":_a,"pro":_a,"mini":loose(grey())},{"se":_q[1]["all"],"pro":_q[1]["all"],"ipad":loose(grey())},{"se":_c,"pro":_c},{"se":_q[3]["all"],"pro":_q[3]["all"]}]
P["last"][2]["ipad"]=[LAUNCH("open")]+full(["9","10"]); P["last"][3]["ipad"]=[LAUNCH("open")]+full(["8"])
P["rest3"]=[{"se":[LAUNCH("open")]+full(["9","10","6b"]),"ipad":[LAUNCH("open")]+full(["8","9","10"])},{"se":full(["5","2a"])}]
def keysup(to):   # the keyboard stays up while the iPad turns: Search, then the Menu; and the end of each list over the keyboard
    n="k-"+to
    low=lambda m: [{"do":"drag","y1":0.42,"y2":0.12,"seconds":0.4,"hold":0,"name":"d%d"%j,"settle":0.5,"shot":False} for j in range(10)]+[S(m,settle=1.2)]
    a=[ROT("portrait","up"),LAUNCH(n),ROOT,B("Search","s0",settle=1.6,shot=False),FIELD,{"do":"clear","n":24,"name":"c","shot":False},TYPE("mem",n+"-search"),ROT(to,n+"-search-turned")]+low(n+"-search-end")+[ROT("portrait",n+"-search-up")]
    a+=[LAUNCH(n+"-2"),ROOT,B("Menu","m0",settle=1.6,shot=False),{"do":"tap","type":"field","name":n+"-field","settle":1.2},TYPE("mem",n+"-menu"),ROT(to,n+"-menu-turned")]+low(n+"-menu-end")+[ROT("portrait",n+"-menu-up")]
    return a
P["rest3"][0]["mini"]=loose(keysup("left"))+loose(keysup("right")); P["rest3"][1]["ipad"]=loose(keysup("left"))+loose(keysup("right"))
if __name__=="__main__":
    R=P[sys.argv[1]]; out=sys.argv[2]; os.makedirs(out,exist_ok=True)
    for f in os.listdir(out): os.remove(out+"/"+f)
    for i,d in enumerate(R+[{"end":[]}],1): json.dump(d,open(f"{out}/{i}.json","w"),indent=0)
    print([{k:len(v) for k,v in r.items()} for r in R])
