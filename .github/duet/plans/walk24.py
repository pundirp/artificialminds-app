"""Brief 24: the opening of build 70, a short look. python3 walk24.py PLAN OUTDIR. Stands on walk23."""
import sys,os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import walk23 as b
from walk23 import w,O,HM,GO,DUO,HOST,READY,write
P={}
WHITE=[3.2,3.35,3.5,3.6,3.7,3.85,4.0,4.1,4.25,4.4]
T=lambda nm,y=.5,**k: O("touch",nm,**dict(dict(y=y,times=WHITE),**k))
TRACE=O("switches","trace",to="-uiTesting -uiTestingForce OPENING"); PLAIN=O("switches","plain")
ONE=lambda x="": [T("mid"+x),T("low"+x,.75)]
TWO=lambda x="",t=(3.2,3.35,3.5,3.65,3.8): [TRACE,T("twomid"+x,how="two",times=list(t)*2),T("twolow"+x,.75,how="two",times=list(t)*2),PLAIN]
LIFT=lambda x="",aims=("Latest","band-2"),n=6: [TRACE]+[T("lift%s%d"%(x,i),aim=a,lift=2280,n=n,times=[4.7]) for i,a in enumerate(aims)]+[PLAIN]
KEYS=lambda: [TRACE,T("keyshort",how="keys",times=[3.3,3.7,4.1],gap=.05),T("keylong",how="keys",times=[3.3,3.7,4.1],gap=.25),T("keyred",how="keys",times=[1.5,2.0],gap=.15),T("keylift",how="keys",lift=2280,n=4,times=[4.6],gap=.1),PLAIN]
D1=HOST("display","1"); D3=HOST("display","3"); DA=HOST("display","any")
P["one"]=[{"max":HM()+ONE(),"se":HM()+ONE(),"duo":HM()+[D1]+ONE(),"mini":HM()+ONE()},
 {"max":[READY(),GO("go",20)],"se":[READY()]+LIFT("",("continue-reading",)),"duo":[DUO(180),D3,READY()]+ONE("w")+[DUO(0),DA],"mini":[READY(),GO("go",10)]+KEYS()}]
AIM=lambda x,a: T("aim"+x,aim=a)   # ten times on a thing that can be pressed, where the middle of the screen has none
P["two"]=[{"max":HM()+LIFT(),"se":HM()+[AIM("read","continue-reading")]+TWO(),"duo":HM()+[D1]+LIFT(),"mini":HM()+[AIM("read","continue-reading")]+LIFT()},
 {"max":[READY()]+TWO(),"se":[READY()]+LIFT("",("continue-reading",)),"duo":[D1,READY()]+TWO()+[DA],"mini":[READY()]+TWO()+[AIM("band","band-8"),TRACE,T("command",how="keys",codes=[227],times=[3.3,3.7,4.1]),T("f",how="keys",codes=[9],times=[3.5,3.9]),T("keywhite",how="keys",times=[3.2,3.4,3.6,3.8],gap=.15),PLAIN]}]
P["three"]=[{"max":HM()+[GO("go",20)],"mini":HM()+[GO("go",10)],"se":[]},{"max":[],"mini":[TRACE,T("twoaim",how="two",aim="continue-reading",times=[3.2,3.35,3.5,3.65,3.8]*2),PLAIN],"se":HM()+[TRACE,T("twoaim",how="two",aim="continue-reading",times=[3.2,3.35,3.5,3.65,3.8]*2),PLAIN]}]
CR=dict(how="two",aim="continue-reading")
PROOF=lambda: [TRACE,T("rest",first=[.3,.2],n=4,**dict(CR,times=[8],secs=10.5))]+[T("gap%d"%(g*100),n=5,**dict(CR,times=[3.3,3.5,3.7],gap=g)) for g in (.33,.5,.8,1.2)]+[T("apart",n=6,apart=True,**dict(CR,times=[3.3,3.5,3.7])),T("restapart",first=[.3,.2],n=3,apart=True,**dict(CR,times=[8],secs=10.5)),PLAIN]
P["four"]=[{"max":HM()+PROOF(),"se":HM()+PROOF()}]
AP=lambda nm,**k: T(nm,how="two",apart=True,times=[3.3,3.5,3.7,3.9],**k)
P["five"]=[{"max":HM()+[TRACE,AP("midcont",n=8),AP("lowcard",y=.75,n=8),PLAIN],"duo":HM()+[D1,TRACE,AP("read",aim="continue-reading",n=8),AP("tab",aim="Latest",n=4),PLAIN,DA],"mini":HM()+[TRACE,AP("read",aim="continue-reading",n=8),AP("card",aim="band-8",n=4),PLAIN]}]
TH=lambda nm,a,how="thing",**k: T(nm,how=how,aim=a,**k)
P["six"]=[{"duo":HM()+[D1,GO("warm",2),w.LAUNCH("again",settle=3),DUO(180),D3,READY(),TH("atrest","continue-reading",times=[8],n=1,secs=10.5),TH("read","continue-reading"),TH("card","band-3",times=[3.2,3.5,3.8,4.1],n=5),TRACE,TH("lift","Latest",lift=2280,n=7,times=[4.6]),TH("tworead","continue-reading","thingtwo",times=[3.3,3.6,3.9],n=6),PLAIN,DUO(0),DA]}]
if __name__=="__main__": write(P[sys.argv[1]],sys.argv[2])
