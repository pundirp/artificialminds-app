"""Home's animations, build 70 beside the website (2 January 2027). python3 walk26.py PLAN OUTDIR."""
import sys,os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from walk23 import w,ROT,READY,GO,HOST,write
P={}
F=lambda v,name,**k: dict({"do":"f-"+v,"name":name},**k)
NEXT={1:2,2:3,3:4,4:5,5:6,6:7,7:8,8:9,9:10,10:11,11:12,12:11}
def cards(pre,ns,web=False,columns=False,secs=62,**k): return [F("card",f"fl-{pre}-{n:02d}",n=n,next=NEXT[n],web=web,columns=columns,secs=secs,**k) for n in ns]
START=[HOST("motion","full"),w.FRESH,w.LAUNCH("open",settle=6,shot=False)]
SH=lambda n: {"do":"shot","name":n,"settle":.3}
P["try"]=[{"pro":START+cards("app",[2],secs=6)+[F("press","fl-press",y=.45)]+[F("probe","probe"),F("browse","b")]+cards("web",[2],web=True,secs=6),
 "ipad":START+cards("app",[2],secs=6)+[F("hover","fl-hov",cards=[1,3,5])]+[F("probe","probe"),F("browse","b")]+cards("web",[2],web=True,secs=6)+[F("hover","fl-webhov",web=True,cards=[1,3,5]),ROT("left"),F("browse","b2")]+cards("webside",[2],web=True,columns=True,secs=6)+[ROT("portrait")]},
 {"end":[]}]
# the two long rounds: all twelve, open for a minute, upright
P["app"]=[{k:START+cards("app",range(1,7),after=5) for k in ("pro","ipad")},{k:cards("app",range(7,13),after=5) for k in ("pro","ipad")},{"end":[]}]
P["web"]=[{k:[HOST("motion","full"),F("browse","b")]+cards("web",range(1,7),web=True,after=5) for k in ("pro","ipad")},{k:cards("web",range(7,13),web=True,after=5) for k in ("pro","ipad")},{"end":[]}]
# the iPad on its side; the first arrival; the finger on an open card; a second and third try of Still Point
ARR=lambda n: F("arrive","fl-webarr"+n,web=True,n=4,secs=4.5)
TAB=lambda l: {"do":"tap","label":l,"type":"button","name":l,"settle":1.5,"shot":False}
LAST=[2,4]
W24=lambda: cards("web",LAST,web=True,after=5)
P["last"]=[{"pro":[HOST("motion","full"),F("browse","b"),F("press","fl-weblogo",web=True,x=.18,y=.095),F("press","fl-webopen",web=True,open=5,x=.4,y=.45),F("browse","b")]+W24()+START+[F("press","fl-applogo",x=.2,y=.099),F("press","fl-appopen",open=5,x=.5,y=.35)],"ipad":[HOST("motion","full"),F("browse","b")]+W24()},{"end":[]}]
P["side"]=[{"ipad":[HOST("motion","full"),ROT("left"),F("browse","b2")]+cards("webside",[1]+list(range(2,13)),web=True,columns=True,secs=7,after=4)+cards("webside2",[1,6],web=True,columns=True,secs=7,after=4)+[ROT("portrait")]},{"end":[]}]
P["more"]=[{"pro":[F("browse","b")]+cards("web",[7,11],web=True,after=5)+START+[F("first","fl-first",n=4),READY(),GO("go",4)]+[ARR("")]+START+[F("press","fl-press",y=.45)]+cards("again",[1,1],secs=22),
 "ipad":[F("browse","b")]+cards("web",[6],web=True,after=5)+START+[F("first","fl-first",n=3),READY(),GO("go",3),ARR("")]+START+[F("hover","fl-hov",cards=[1,2,5,12],x=.457,y=.038)]+cards("again",[1,1],secs=22)+cards("app",[12],after=5)},
 {"ipad":[ROT("left")]+START+cards("appside",range(1,13),secs=7,after=4)+[ROT("portrait")],"pro":cards("again2",[1,7,2],secs=12)},
 {"ipad":[ROT("left"),F("browse","b2"),ARR("side")]+[F("browse","b2")]+cards("webside",range(1,13),web=True,columns=True,secs=7,after=4)+[ROT("portrait")],"pro":[F("browse","b")]+cards("webagain",[1,7,2],web=True,secs=12)},
 {"end":[]}]
if __name__=="__main__": write(P[sys.argv[1]],sys.argv[2])
