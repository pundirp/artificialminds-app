"""The walk of brief 11. python3 walk11.py PLAN OUTDIR"""
import json,sys,os; sys.path.insert(0,__file__.rpartition('/')[0] or '.')
import walk10; from walk10 import *
import walk7
from walk8 import REP
from walk7 import cold
P={}
DO=[ROOT]+[dict(q) for q in __import__("layouts").fold(180,"opened")]
# 2.1 the two faults of WALK-9, by the same steps
def duo_(st): return AP+DO+st
P["cure"]=[{"pro":glideset("phone"),"se":glideset("phone"),"mini":allcards(loose(glideset("pad"))),"duo":duo_(glideset("phone"))},
           {"pro":turnset(False),"se":turnset(False),"mini":allcards(loose(turnset(True))),"duo":turnset(False)[1:]},
           {"pro":applink("8","la")+applink("6b","lt",True),"se":applink("9","ld",True)+applink("10","lk"),"mini":allcards(loose(applink("4","lb",True)+applink("6b","lc"))),"duo":applink("8","lu")+applink("2b","lv",True)}]
# the fault in a part, taken apart: the same steps with no turn, with a turn after two seconds, after eight, and two turns
def part_(i,n,rest,turns,pad,name="Sources",start="portrait"):
    U,L="portrait","left"; o=L if start==U else U
    a=[FRESH]+AP+[ROOT,ROT(start,n+"-held",shot=False)]+newmenu(OPENP(i,n,shot=False))+IN(n,[DOWN("d%d"%j,shot=False,settle=2.4) for j in range(6)]+[S(n+"-place",settle=2)]+([] if pad else [B("Contents","c",wait=2,settle=1.6,shot=False)])+[T(n+"-to",has=name,type="button",wait=2,settle=2.2),DOWN(n+"-down",shot=False),DOWN(n+"-down2",settle=rest)])
    for k in range(turns): a+=[dict(ROT((o,start)[k%2],n+"-t%d"%(k+1)),settle=3)]
    return a+STRIP(n)+[ROT(U,"up",shot=False)]+newmenu(OPENP(i,n+"-re"))+[ROOT]
def partset(pad,i="10",j="4"): return part_(i,"p1",2,0,pad)+part_(i,"p2",2,1,pad)+part_(i,"p3",8,1,pad)+part_(j,"p4",2,1,pad)+part_(i,"p5",2,1,pad,start="left")
P["part"]=[{"pro":partset(False),"se":partset(False),"mini":allcards(loose(partset(True))),"duo":duo_(partset(False))}]
P["cure2"]=[{"pro":deepset(False),"se":deepset(False),"mini":allcards(loose(deepset(True))),"duo":duo_(deepset(False))},
            {"pro":heldset(False,"portrait","left"),"se":heldset(False,"portrait","left"),"mini":allcards(loose([ROT("left","side")]+heldset(True,"left","portrait")+[ROT("portrait","up")])),"duo":heldset(False,"portrait","left")}]
# 2.2 a reader who truly reads to the end
SLOWLY=lambda n,k=190: LONG(n+"-read",max=k)
def top_(i,n,pad): return [FRESH]+AP+newmenu(OPENP(i,n,shot=False))+IN(n,[DOWN("d%d"%j,shot=False,settle=4.5) for j in range(5)]+[S(n+"-place",settle=1)])
def last_(i,n): return STRIP(n)+[ROT("portrait","up",shot=False)]+newmenu(OPENP(i,n+"-re"))+[ROOT]
def tw(n,first=2.5): return [dict(ROT("left",n+"-t1"),settle=2.5),dict(ROT("portrait",n+"-t2"),settle=2.5)]
def ends(i,n,pad,how="fast",turn=None,by=None,end="foot",ch=None,link=None):
    a=top_(i,n,pad); s=[]
    CO=[] if pad else [B("Contents","c",wait=2,settle=1.6,shot=False)]
    if by=="contents": s+=CO+[T(n+"-to",has="Sources",type="button",wait=2,settle=2.5),DOWN(n+"-sd"),DOWN(n+"-sd2",settle=2),NUDGE("nn",shot=False)]+CO+[T(n+"-ch",has=ch,type="button",wait=2,settle=2.5),DOWN(n+"-chd",settle=2)]
    if by=="link": s+=[RE(n+"-r",has=link,type="link",web=True),T(n+"-part",has=link,type="link",web=True,wait=2,settle=2.5,hit=False),DOWN(n+"-sd",settle=2),NUDGE("nn",shot=False),T(n+"-back",wait=2,settle=2,**BK)]
    if how=="slow": s+=[SLOWLY(n)]
    elif end=="foot": s+=[END(n+"-end",45,settle=0.1 if turn==0 else 2)]
    if end=="mark": s+=[RE(n+"-m",wait=6,**REP),S(n+"-mark",settle=2.5)]
    if turn is not None: s+=([WAIT(turn)] if turn else [])+tw(n)
    return a+IN(n,s)+last_(i,n)
def endset(pad):
    r1=ends("3","e1",pad,"slow")+ends("9","e2",pad)+ends("10","e3",pad,turn=0)+ends("4","e4",pad,by="contents",ch="Humanizers")
    r2=ends("9","e5",pad,"slow",turn=2)+ends("10","e6",pad,by="link",link="Appendix B",turn=0)+ends("8","e7",pad,end="mark",turn=2)+ends("6b","e8",pad,end="mark",by="contents",ch="Putting it together")
    return r1,r2
P["ends"]=[{k:(allcards(loose(endset(k=="mini")[r])) if k=="mini" else (DO if k=="duo" and r==0 else [])+endset(False)[r]) for k in ("pro","se","mini","duo")} for r in (0,1)]
P["ends"][0]["duo"]=AP+P["ends"][0]["duo"]
# 2.3 the eleven steps
P["steps"]=[{"pro":r["pro"],"ipad":q["ipad"]} for r,q in zip(walk10.P["phones"],walk10.P["pads"])]
P["steps"][3]["pro"]=P["steps"][3]["pro"]+spot()
# 2.4 the opening and the end mark
AT=[1240,1273,1295,1316,1341,1357,1400,1440,1480,1560,1620,1660,1700,1760,1900,2100]
def stills(x=""): return sum([[QUIT("q"),START("st","at:%d"%m),WAIT(3.2),S("oa-%04d"%m+x,settle=0)] for m in AT],[])
def openings(x="",pad=False):
    a=[SWAP("this",True),FILM("home-open-first"+x),START("start-first"),WAIT(6),CUT,S("o-first-end"+x),ROOT]+cold("again"+x)+stills(x)
    a+=cold("turn"+x,secs=4,mid=[WAIT(0.3),dict(ROT("left","o-turn"+x),settle=0.2,shot=False)])+[ROT("portrait","o-turn-up"+x)]+cold("turnlate"+x,secs=4,mid=[WAIT(1.3),dict(ROT("left","o-turnlate"+x),settle=0.2,shot=False)])+[ROT("portrait","o-turnlate-up"+x)]
    a+=[ROT("left","o-side"+x)]+cold("side"+x)+[S("o-side-later"+x)]+([QUIT("q"),START("st","at:1316"),WAIT(3.2),S("oa-side-1316"+x,settle=0)]+[QUIT("q"),START("st","at:1357"),WAIT(3.2),S("oa-side-1357"+x,settle=0)])+[ROT("portrait","o-side-up"+x)]
    for k,d in enumerate((0.9,1.3,1.6,2.0)): a+=[QUIT("q"),FILM("home-open-left%d"%k+x),START("start-l"),WAIT(d),AWAY("aw",1.5),RESUME("o-left%d-back"%k+x,settle=1.5,shot=False),WAIT(1.5),CUT,S("o-left%d"%k+x,settle=0.3)]
    return a
def leave11(): return walk7.leave()[3:]
def marks(i,x=""):   # the end mark: comes into sight, again by a finger, then a turn in the middle, then left in the middle
    n="m"+NAMES[i]+x
    a=OPENP(i,n,shot=False)+IN(n,[END(n+"-foot",45,shot=False,settle=1),dict({"do":"until","dir":"down","name":n+"-seen","max":16,"from":0.35,"to":0.7,"settle":2.5},**REP)])
    tap=lambda k,**q: T(n+"-tap%d"%k,shot=False,**dict(dict(REP,settle=2.6),**q))
    a+=IN(n,[{"do":"drag","y1":0.25,"y2":0.85,"seconds":0.4,"hold":0.2,"name":n+"-away%d"%k,"settle":1.2,"shot":False} for k in (1,2)]+[FILM("home-mark-%s-in"%n)]+[{"do":"drag","y1":0.75,"y2":0.55,"seconds":0.6,"hold":0.25,"name":n+"-dn%d"%k,"settle":2.2,"shot":False} for k in range(1,9)]+[CUT,S(n+"-in"),dict({"do":"until","dir":"down","name":n+"-back","max":6,"from":0.4,"to":0.6,"settle":2.5},**REP),FILM("home-mark-%s-tap"%n),tap(1),tap(2),CUT,S(n+"-tapped")])
    a+=IN(n,[FILM("home-mark-%s-turn"%n),tap(3,settle=0.5),dict(ROT("left",n+"-t"),settle=3,shot=False),CUT,S(n+"-turned"),dict(ROT("portrait",n+"-tb"),settle=3),RE(n+"-r",**REP),FILM("home-mark-%s-left"%n),tap(4,settle=0.9),AWAY("aw",1.5),RESUME(n+"-r",settle=2.5,shot=False),CUT,S(n+"-left")])
    return newmenu(a)+[ROOT]
P["move"]=[{k:(allcards(loose(openings(pad=True))) if k in ("ipad","mini") else openings()) for k in ("se","pro","max","ipad")},
           {k:leave11()+(allcards(loose(marks("8")+marks("10"))) if k in ("ipad","mini") else marks("8")+marks("10")) for k in ("se","pro","max","ipad")}]
P["move2"]=[{"mini":allcards(loose(openings(pad=True))),"duo":openings()},{"mini":leave11()+allcards(loose(marks("8")+marks("3"))),"duo":leave11()+marks("8")+[ROOT]+DO+openings("-o")[1:]+marks("8","-o")}]
# 2.5 the new build over the build of 892a6d76
def before11(x,i,end,pad,k):
    a=[SWAP("old",True),LAUNCH("a-first"+x,settle=4)]+newmenu(READ("4","a-likely"+x,8,3))+[ROOT]+newmenu(READ(i,"a-half"+x,11,3))+[NUDGE("a-half-nudge"+x),ROOT]
    a+=SETT("a-set"+x)+[SLIDE("a-size"+x,stop=k),T("a-keep"+x,id="keep-gallery",settle=1),WAIT(45),VALUE("a-keep-v"+x,"keep-gallery"),S("a-kept"+x),ROOT,tab("Home","a-home"+x,settle=2),HAS("a-strip"+x,id="continue-reading")]
    if end: a+=newmenu(OPENP(i,"a-again"+x))+[S("a-again2"+x,settle=2)]
    return a+[KEPT("before"+x),QUIT()]
def after11(x,i,end):
    a=[SWAP("this"),KEPT("swapped"+x),dict(LAUNCH("b-first"+x,settle=0.2),burst=8,gap=0.35),S("b-first2"+x,settle=2),ROOT,tab("Home","b-home"+x,settle=2),HAS("b-strip"+x,id="continue-reading"),T("b-strip-open"+x,id="continue-reading",wait=2,settle=3),S("b-place"+x,settle=1),ROOT]
    a+=newmenu(OPENP("4","b-likely"+x))+[ROOT]+SETT("b-set"+x)+[VALUE("b-size-v"+x,"size-slider"),VALUE("b-keep-v"+x,"keep-gallery"),S("b-kept"+x),ROOT,KEPT("opened"+x),QUIT(),LAUNCH("c-off"+x,"-uiTestingOffline",settle=3),ROOT,tab("Gallery","c-gal"+x,settle=2)]
    a+=[W("c-gal"+x,max=5),ROOT,tab("Gallery","g",shot=False),tab("Gallery","g",shot=False),T("c-pic"+x,id="gallery-today",wait=3,settle=2.5)]+[{"do":"drag","x1":0.85,"y1":0.4,"x2":0.15,"y2":0.4,"hold":0,"seconds":0.2,"name":"c-next-%d"%j+x,"settle":1.5} for j in range(1,5)]+[ROOT]
    return a+[HAS("c-strip"+x,id="continue-reading"),QUIT(),LAUNCH("d-again"+x,settle=3),ROOT,HAS("d-strip"+x,id="continue-reading"),S("d-home"+x),KEPT("last"+x)]
U4=(("se","10",False,2),("pro","2b",True,3),("mini","9",True,1),("ipad","6b",False,2))
_f=lambda k,s: allcards(loose(s)) if k in ("mini","ipad") else s
P["upd"]=[{k:_f(k,before11("",i,e,k in("mini","ipad"),z)) for k,i,e,z in U4},{k:_f(k,after11("",i,e)) for k,i,e,z in U4}]
P["cure2"].append({"duo":[FRESH]+AP+DO+applink("8","lu",True)+applink("9","lv",True)+applink("6b","lw")})
def _bar(k,st):   # on a phone the bar is away while one reads down, and a tap where Contents was goes to the status bar: a small scroll up first
    out=[]
    for x in st:
        if x.get("do")=="tap" and x.get("label")=="Contents" and k not in("mini","ipad"): out.append(NUDGE("nc",shot=False,settle=1.2))
        out.append(x)
    return out
P["part"].append({"duo":[FRESH]+AP+DO+ends("3","e1",False,"slow"),"mini":allcards(loose(ends("4","e9",True,by="contents",ch="Humanizers",end="mark"))),"pro":ends("4","e9",False,by="contents",ch="Humanizers",end="mark")+ends("4","e4",False,by="contents",ch="Humanizers"),"se":ends("4","e9",False,by="contents",ch="Humanizers",end="mark")+ends("4","e4",False,by="contents",ch="Humanizers")})
for _n,_p in P.items():
    if _n in("part","cure2"): P[_n]=[{k:_bar(k,v) for k,v in r.items()} for r in _p]
# a row in Contents, never the row of the same name in the page (on an iPhone the page stands under Contents and its row was found first)
for _p in P.values():
    for _r in _p:
        for _st in _r.values():
            for _s in _st:
                if _s.get("do")=="tap" and _s.get("type")=="button" and _s.get("has") and str(_s.get("name","")).endswith(("-to","-ch")): _s["idhas"]="contents-"
P["cure2"]=[dict(P["cure2"][1],duo=P["cure2"][2]["duo"])]
if __name__=="__main__":
    R=P[sys.argv[1]]; out=sys.argv[2]; os.makedirs(out,exist_ok=True)
    for f in os.listdir(out): os.remove(out+"/"+f)
    for i,d in enumerate(R+([] if "live" in sys.argv else [{"end":[]}]),1): json.dump(d,open(f"{out}/{i}.json","w"),indent=0)
    print([{k:len(v) for k,v in r.items()} for r in R])
