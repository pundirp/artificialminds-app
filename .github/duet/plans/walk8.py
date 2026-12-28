"""The walk of brief 8. python3 walk8.py PLAN OUTDIR"""
import json,sys,os; sys.path.insert(0,__file__.rpartition('/')[0] or '.')
import walk7; from walk7 import *; from walk7 import _b,_k
P={}
_rot=ROT
ROT=lambda to,n,**k: dict(_rot(to,n),**k)
LIST=lambda n: {"do":"dump-only","name":n,"dump":True,"all":True,"shot":False,"settle":0.2}   # what is on the screen, without the system's audit, which changes the sheet
AGAIN=lambda n,secs=5: [QUIT("q"),START("start"),WAIT(secs),S(n)]
# Home's place after a scroll, a restart, a card and a tap on the clock
def stays(x=""):
    d=lambda n,**k: dict({"do":"drag","y1":0.75,"y2":0.3,"seconds":0.5,"hold":0.2,"name":n+x,"settle":2},**k)
    a=[SWAP("this",True),LAUNCH("y-top"+x),d("y-s0",shot=False),d("y-s1"),]+AGAIN("y-s1-start"+x)+AGAIN("y-s1-start2"+x)
    a+=[d("y-s2")]+AGAIN("y-s2-start"+x)+[{"do":"fling","times":1,"name":"y-s3"+x,"settle":2.5}]+AGAIN("y-s3-start"+x)
    a+=[CLOCK("y-clock"+x,settle=2.5)]+AGAIN("y-clock-start"+x)
    a+=[{"do":"until","id":"band-6","name":"b","max":8,"from":0.7,"to":0.45,"shot":False},T("y-card"+x,id="band-6",wait=2,settle=2.5)]+AGAIN("y-card-start"+x)
    a+=[dict(ROT("left","y-card-left"+x),settle=2.5),dict(ROT("portrait","y-card-up"+x),settle=2.5)]
    a+=[Q(ROOT),d("y-s4")]+AGAIN("y-s4-start"+x)+OPENP("2b","yl")+[BACK("y-from-article"+x),S("y-from-article-2"+x)]+AGAIN("y-s5-start"+x)
    return a
def side8():   # the opening on an iPad that is held on its side or turned, and Home's place there
    b=[SWAP("this",True),LAUNCH("i-first",settle=2)]
    b+=[ROT("left","o-side")]+cold("side")+cold("side2")+[ROT("right","o-side-r")]+cold("sideright")+cold("sidetap",secs=2.5,mid=[WAIT(0.6),TOUCH(0.6,0.55,"o-side-tapped",settle=0.1)])+[ROT("portrait","o-side-up")]
    b+=cold("turn",secs=4,mid=[WAIT(0.3),dict(ROT("left","o-turn"),settle=0.2,shot=False)])+[ROT("portrait","o-turn-up")]
    b+=cold("turnlate",secs=4,mid=[WAIT(1.3),dict(ROT("left","o-turnlate"),settle=0.2,shot=False)])
    b+=cold("turnback",secs=4,mid=[WAIT(0.8),dict(ROT("portrait","o-turnback"),settle=0.2,shot=False)])
    b+=[ROT("left","o-s2"),Q(ROOT),Q(tab("Home","h")),QUIT("q"),START("slow","SLOWOPENING"),WAIT(1)]+[S("o-sslow-%02d"%i,settle=0.9) for i in range(24)]+[WAIT(3),S("o-sslow-end"),ROT("portrait","o-s2-up")]
    b+=[{"do":"drag","y1":0.75,"y2":0.35,"seconds":0.5,"hold":0.2,"name":"i-home-0","settle":2}]+AGAIN("i-home-start")+[ROT("left","i-home-left"),ROT("portrait","i-home-up")]+AGAIN("i-home-start2")
    return b
SETOPEN=lambda n: [ROOT,B("Menu","m",shot=False),T(n,id="menu-settings",settle=1.8),LIST(n+"-l")]
def set8(x=""):   # Settings on the iPad
    a=[LAUNCH("e-open"+x)]+padset(x,2)+SETOPEN("e-up"+x)+SIDES("e-turn"+x)
    a+=[SLIDE("e-stop%d"%k+x,stop=k) for k in (3,0)]+[T("e-keep-on"+x,id="keep-gallery",settle=0.6),S("e-keep-on-2"+x,settle=2),WAIT(8),S("e-keep-on-3"+x),T("e-keep-off"+x,id="keep-gallery",settle=2)]
    a+=[ROOT,ROT("left","e-left"+x)]+SETOPEN("e-side"+x)+SIDES("e-side-turn"+x)+[ROOT,ROT("portrait","up",shot=False)]
    a+=[ROOT,B("Search","se",settle=1.6,shot=False),FIELD,TYPE("mem","e-typed"+x),ROOT]+SETOPEN("e-after-search"+x)+[ROOT,ROT("left","e-left2"+x)]+SETOPEN("e-after-search-side"+x)+[ROOT,ROT("portrait","up2",shot=False)]
    a+=[ROOT,B("Menu","m",shot=False),{"do":"tap","id":"menu-field","name":"mf","settle":1.2,"shot":False},TYPE("mem","e-mtyped"+x),ROOT]+SETOPEN("e-after-menu"+x)+SIDES("e-after-menu-turn"+x)+[ROOT]
    return a
def setax(x="-ax",ipad=False):
    a=AX5+[LAUNCH("big")]+SETOPEN("g-set"+x)+[W("g-set"+x,max=6),{"do":"until","has":"Send a message","name":"g-foot"+x,"max":4,"from":0.7,"to":0.4},ROT("left","g-left"+x),W("g-left"+x,max=6),ROT("portrait","g-up"+x),ROOT]
    a+=[HOST("textsize","extra-extra-extra-large"),LAUNCH("xxxl")]+SETOPEN("g-set-xxxl")+[W("g-set-xxxl",max=4)]
    if ipad: a+=SIDES("g-xxxl-turn")
    return a+[ROOT]+NORMAL
def open8():   # the phones, and the iPad held upright
    a=[SWAP("this",True),FILM("home-open-first"),START("start-first"),WAIT(6),CUT,S("o-first-end"),ROOT]
    a+=cold("again")+cold("tap",secs=2.5,mid=[WAIT(0.6),TOUCH(0.5,0.55,"o-tapped",settle=0.1)])+[ALL("o-tap-l",shot=False)]+cold("taplate",secs=2.5,mid=[WAIT(1.8),TOUCH(0.5,0.55,"o-tapped2",settle=0.1)])
    a+=[Q(ROOT),Q(tab("Home","h")),FILM("home-open-warm"),AWAY(),RESUME("back",shot=False),WAIT(3),CUT,S("o-warm-end")]
    a+=[QUIT("q"),FILM("home-open-link"),{"do":"openurl","url":"https://artificial-minds.org/did-ai-write-this/a-likely-story.html","name":"o-link","settle":3,"shot":False},CUT,S("o-link-end"),ROOT]
    a+=[HOST("motion","reduced")]+cold("still")+[HOST("motion","full")]+AX5+cold("largest")+NORMAL
    a+=[Q(ROOT),Q(tab("Home","h")),QUIT("q"),START("slow","SLOWOPENING"),WAIT(1)]+[S("o-slow-%02d"%i,settle=0.9) for i in range(24)]+[WAIT(3),S("o-slow-end")]
    return a
P["cures"]=[{"se":place(),"pro":place(),"ipad":loose(side8())},{"se":stays(),"pro":stays(),"ipad":loose(newmenu(set8()))},{"se":open8(),"pro":open8(),"ipad":loose(open8())},{"se":newmenu(setax()),"pro":newmenu(setax()),"ipad":loose(newmenu(setax(ipad=True)))},{"se":viewer(),"pro":viewer(),"ipad":loose(viewer(n=10))}]
# the ending of an essay
REP=dict(has="Replay the three bouncing dots",type="button")
def fin(i,x="",words=None):
    n=NAMES[i]+x; g="f"+n
    find=dict(has=words) if words else REP
    a=OPENP(i,g,shot=False)+IN(g,[END(g+"-foot",45,shot=False,settle=1),dict({"do":"until","dir":"down","name":g+"-seen","max":16,"from":0.35,"to":0.7,"settle":2.5},**find)])
    away=[{"do":"drag","y1":0.25,"y2":0.85,"seconds":0.4,"hold":0.2,"name":g+"-away%d"%k,"settle":1.2,"shot":k==2} for k in (1,2)]
    down=lambda t: [{"do":"drag","y1":0.75,"y2":0.55,"seconds":0.6,"hold":0.25,"name":g+"-%s%d"%(t,k),"settle":2.4,"shot":False} for k in range(1,9)]
    a+=IN(g,[FILM("home-fin-%s-up"%n)]+away+[CUT,FILM("home-fin-%s-play"%n)]+down("down")+[CUT,S(g+"-played")])
    a+=IN(g,[dict({"do":"until","dir":"down","name":g+"-back","max":6,"from":0.4,"to":0.6,"settle":2.5},**find)])
    if words: return a+IN(g,[S(g+"-still",settle=1),dict(LIST(g+"-l"),all=False)])+[ROOT]
    a+=IN(g,[FILM("home-fin-%s-tap"%n),T(g+"-tap",settle=3,shot=False,**REP),T(g+"-tap2",settle=0.4,shot=False,**REP),T(g+"-tap3",settle=3,shot=False,**REP),{"do":"drag","y1":0.6,"y2":0.55,"seconds":0.4,"hold":0.2,"name":g+"-small","settle":2.5,"shot":False},CUT,S(g+"-tapped"),dict(LIST(g+"-l"),all=False),HAS(g+"-in-reader",id="reader-home")])
    return a+[ROOT]
THREE=(("6a","read A Talking Machine"),("2b","just taking shape"),("8","before she sends the reply"))
def fins(x="",turn=False):
    a=[LAUNCH("fin"+x)]+sum([fin(i,x) for i,_ in THREE],[])
    for i,g in (("2a","nofeel"),("7","nocanon")): a+=OPENP(i,g,shot=False)+IN(g,[END(g+"-foot",45),{"do":"exists","name":g+"-button","wait":1,"shot":False,"settle":0,**REP},{"do":"drag","y1":0.35,"y2":0.75,"name":g+"-up","settle":1.5},{"do":"drag","y1":0.35,"y2":0.75,"name":g+"-up2","settle":1.5}])
    if turn: a+=[ROT("left","fside")]+fin("6a","-side")+[ROT("portrait","fup",shot=False)]
    return a
def finstill(x="-still"): return [HOST("motion","reduced"),LAUNCH("fst")]+sum([fin(i,x,w) for i,w in THREE],[])+[HOST("motion","full")]+AX5+[LAUNCH("fbig")]+fin("6a","-ax")+NORMAL
P["ends"]=[{"se":newmenu(fins()),"ipad":loose(newmenu(fins(turn=True)))},{"se":newmenu(finstill()),"ipad":loose(newmenu(finstill()))}]
def clock8(app="this",x=""):   # Home scrolled down, then the system's own way to the top: a tap on the clock
    d=lambda n: {"do":"drag","y1":0.75,"y2":0.3,"seconds":0.5,"hold":0.2,"name":n+x,"settle":2}
    a=[SWAP(app,True),LAUNCH("k-top"+x),d("k-down"),CLOCK("k-clock"+x,settle=3)]+AGAIN("k-clock-start"+x)
    a+=[Q(tab("Home","h")),d("k-down2"),CLOCK("k-clock2"+x,settle=3),ROT("left","k-left"+x,settle=2.5),ROT("portrait","k-up"+x,settle=2.5)]+AGAIN("k-turned-start"+x)
    a+=[Q(tab("Home","h")),d("k-down3"),{"do":"fling","times":3,"dir":"down","name":"k-finger"+x,"settle":2.5}]+AGAIN("k-finger-start"+x)
    return a
P["ends"]+=[{"se":clock8(),"pro":clock8()},{"se":clock8("b50","-50"),"pro":clock8("b50","-50")}]
# review steps 1, 2, 6, 8 and 11
def rev8():
    R=review(); nm=lambda a,n: [x.get("name") for x in a].index(n)
    a=R[0][:nm(R[0],"r2-title")+1]; b=r6(); c=R[2][nm(R[2],"r7-list")+0:] ; i=nm(c,"r8-gallery"); c=c[i-1:nm(c,"away")+1]
    d=[ROOT]+R[3][nm(R[3],"r11-home"):]
    return a,b,c,d
A,BB,C,DD=rev8()
TAPB=[HOST("motion","full")]+cold("tapband",secs=2.5,mid=[WAIT(1.6),TOUCH(0.4,0.79,"o-tapband",settle=0.1)])+[ROOT]
P["review"]=[{k:newmenu(A+BB+(TAPB if k=="pro" else [])) for k in ("se","pro")},{k:newmenu(C) for k in ("se","pro")},{k:newmenu(DD) for k in ("se","pro")}]
SEEN={"do":"until","label":"Eight Hundred Years on One Stone","type":"button","name":"g-seen","max":10,"from":0.6,"to":0.45,"shot":False}
def seview():
    a=viewer(); i=[q.get("name") for q in a].index("v-gallery"); return a[:i+1]+[SEEN]+a[i+1:]
def bigview(n=6): return AX5+[LAUNCH("big"),ROOT,tab("Gallery","g",shot=False,settle=2),SEEN]+_b[2:_k][:2+3*n]+[ROOT]+NORMAL
P["review"].append({"se":seview(),"pro":orphans()+bigview()})
P["review"].append({"se":bigview()})
def fin2(i,x=""):
    n=NAMES[i]+x; g="q"+n; tp=lambda k: T(g+"-"+k,settle=2.6,shot=k=="there",**REP)
    a=OPENP(i,g,shot=False)+IN(g,[tp("there"),{"do":"drag","y1":0.2,"y2":0.92,"seconds":0.5,"hold":0.3,"name":g+"-away","settle":1.2},FILM("home-fin2-%s-play"%n)]+[{"do":"drag","y1":0.75,"y2":0.45,"seconds":0.7,"hold":0.3,"name":g+"-down%d"%k,"settle":3} for k in (1,2,3)]+[CUT])
    a+=[HOST("motion","reduced"),S(g+"-still-live",settle=1),LIST(g+"-still-l"),QUIT("q"),FILM("home-fin2-%s-still"%n),START("start"),WAIT(6),CUT,S(g+"-still-again"),dict(HAS(g+"-button"),**REP),{"do":"drag","y1":0.35,"y2":0.55,"seconds":0.5,"hold":0.3,"name":g+"-still-up","settle":1.5},{"do":"drag","y1":0.55,"y2":0.4,"seconds":0.5,"hold":0.3,"name":g+"-still-down","settle":1.5},HOST("motion","full"),S(g+"-full-live",settle=2.5)]
    return a
P["ends2"]=[{"se":newmenu([SWAP("this",True),LAUNCH("q")]+sum([fin2(i) for i,_ in THREE],[])),"ipad":loose(newmenu([LAUNCH("q")]+sum([fin2(i) for i,_ in THREE],[]))),"pro":clock8()+clock8("b50","-50")},{"se":clock8()+clock8("b50","-50")}]
if __name__=="__main__":
    R=P[sys.argv[1]]; out=sys.argv[2]; os.makedirs(out,exist_ok=True)
    for f in os.listdir(out): os.remove(out+"/"+f)
    for i,d in enumerate(R+[{"end":[]}],1): json.dump(d,open(f"{out}/{i}.json","w"),indent=0)
    print([{k:len(v) for k,v in r.items()} for r in R])
