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
if __name__=="__main__": write(P[sys.argv[1]],sys.argv[2])
