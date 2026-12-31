"""Brief 15: the five experiments, mended and with new movements, before they go live. python3 walk15.py PLAN OUTDIR. Stands on walk14.py."""
import json,sys,os
_s=open(os.path.dirname(os.path.abspath(__file__))+"/walk14.py").read().split('if __name__=="__main__":')[0].replace('"Next: Close the gaps"','GAPS')
GAPS="Go to part 2"
exec(_s)
P={}
WORDS=("Lift out “It”","Lift out “The lightning”","Lift out “I” from “I am reading this sentence”","Lift out “I” from “I feel curious”")
# two fingers that go apart, as a reader zooms
APART=lambda n,**k: V("pair",n,**dict(dict(a=[.45,.42,.12,.25],b=[.55,.5,.88,.7],settle=1.2,shot=True,list=True),**k))
UP=lambda n: mirror(n,line="x",each=False,look=False)[:-3]    # Mirror Search up to step 7, the field not yet pressed
def zooms(k,O):
    a=[O(4,k+"4"),T("s","Start",settle=2.2,shot=True)]
    for j,g in enumerate((.12,.2,.07)):
        a+=[V("twice",k+"-show%d"%j,label="Show me",gapp=g,settle=1.4,shot=True,list=j==0),T("n","Next picture" if j<2 else GAPS,settle=1.8 if j<2 else 1.0,shot=True)]
    a+=[V("hold",k+"-strip",has="Ten seconds of looking",type="button",seconds=1.6,settle=1.0,shot=True),V("tapxy","away",x=.5,y=.08,settle=1),V("hold",k+"-strip2",has="Two days",type="button",seconds=1.0,oy=-10,settle=1.0,shot=True)]
    return a
def keep(k,O):
    st=(O(1,k+"1"),)+(T("s","Start",settle=.7),)+tuple(steps1(6))
    a=[]
    for j,g in enumerate((.12,.25)): a+=list(st)+[V("twice",k+"-keep%d"%j,label="Keep it to myself",gapp=g,settle=1.4,shot=True,list=True)]
    return a+[O(1,k+"p"),APART(k+"-apart"),O(4,k+"p4"),T("s","Start",settle=2.2),APART(k+"-apart4")]
def typing(k,O):
    st=[O(1,k+"k"),T("s","Start",settle=.7)]+steps1(6)+[T(k+"-field",type="field",settle=1.3,shot=True,list=True)]
    a=[]+st
    a+=[V("type",k+"-t%d"%i,text=t,settle=.8,shot=True,list=i in(0,2)) for i,t in enumerate(["I"," found"," a voice that says it is me and then nothing"," more, and then again the same small room"])]
    a+=[V("quick",k+"-both",label="See both lines",settle=1.5,shot=True)]
    return a+st+[V("type",k+"-long",text=LONG,settle=.8,shot=True,list=True),V("quick",k+"-both2",label="See both lines",settle=1.5,shot=True)]
def holes(k,O):     # turned to its side and back
    a=[O(3,k+"3"),T("w1",WORDS[0],settle=1),T("w2",WORDS[1],settle=1)]+TURN(k+"3a")+[T("w3",WORDS[2],settle=1),T("w4",WORDS[2],settle=1.4),T("m",MEAN,settle=1)]+TURN(k+"3b")
    a+=[O(4,k+"4t")]+TURN(k+"4z")+[T("s","Start",settle=2.2),T("h","Give me a hint",settle=1.2)]+TURN(k+"4a")+[T("sh","Show me",settle=1.2),T("n","Next picture",settle=1.8),T("sh","Show me",settle=1.2),T("n","Next picture",settle=1.8),T("sh","Show me",settle=1.2),T("n",GAPS,settle=1)]+TURN(k+"4b")+[T("g","Close all the gaps",settle=1.6)]+TURN(k+"4c")+[T("m",MEAN,settle=1.2)]+TURN(k+"4d")
    return a
def light15(p): return light(p)
P["one"]=[{"all":all5("u",(3,3,3,3,3))},
 {"all":zooms("r",REOPEN)+keep("r",REOPEN)+typing("r",REOPEN),"mini":typing("r",REOPEN)+zooms("r",REOPEN)},
 {"duo":holes("h",REOPEN),"se":zooms("q",INAPP)+keep("q",INAPP)+typing("q",INAPP)+[V("insafari","back")],"max":typing("q",INAPP)+zooms("q",INAPP)+[V("insafari","back")],"mini":holes("h",REOPEN)}]

# ---- what is new ----
def grammar(p,order=(0,1,2,3),start=True):
    a=[OPEN(3,p+"-first")] if start else []
    return a+[T(p+"-w%d"%k,WORDS[i],settle=1.2,shot=True,list=True) for k,i in enumerate(order,1)]+[T(p+"-mean",MEAN,settle=1.0,shot=True,list=True)]
G=lambda want,n="g",**k: V("card",n,want=want,**dict(dict(settle=1.3),**k))
NX=lambda n="n",**k: T(n,"Next",**dict(dict(settle=1.0),**k))
PASS=lambda n="again",**k: V("passage",n,**dict(dict(settle=1.0,shot=True),**k))
CARDXY=lambda at,oy=130: {"has":"Who wrote this?","type":"text","at":at,"oy":oy,"ox":60}
B=lambda w,at: {"label":w,"at":at}
SEE=lambda n: T(n,"See results",settle=1.2,shot=True,list=True)
def cards15():
    # every card guessed wrong first; the card tapped, guessed anew and right; the score keeps the first
    a=[OPEN(2,"k1-first"),START("s"),V("film","film-card",settle=.2),G("wrong","k1-g1",shot=True,list=True),PASS("k1-again1",list=True),G("right","k1-new1",shot=True,list=True),PASS("k1-again1b"),V("tapxy","k1-shut",x=.5,y=.4,settle=1,shot=True),V("cut","c"),V("list","k1-l")]
    a+=[T("k1-next-anyway","Next",settle=1.0,shot=True,list=True)]
    for i in range(2,8): a+=[G("wrong","k1-g%d"%i),PASS("k1-again%d"%i,shot=i<4),G("right","k1-new%d"%i,shot=i<4),NX("k1-n%d"%i)]
    a+=[G("wrong","k1-g8"),SEE("k1-end"),EXP("k1-score","You got 0 of 8",wait=1)]
    # the review at the end
    a+=[T("k1-row1",has="William James, 1890",type="button",settle=1,shot=True,list=True),T("k1-row2",has="Gemini Neon, 2026",type="button",settle=1,shot=True),T("k1-row1b",has="William James, 1890",type="button",settle=1,shot=True)]
    a+=[SBACK("k1-sback"),V("bar","k1-fwd",any=["ForwardButton","Forward"],wait=1,settle=1.2,shot=True)]
    return a
def fast15():
    a=[REOPEN(2,"f1"),V("twice","f1-start2",label="Start",settle=1.2,shot=True),V("film","film-fast",settle=.2)]
    a+=[V("seq","f1-both",taps=[B("Human",0),B("Machine",.03)],settle=1.4,shot=True,list=True),NX("f1-n1")]
    a+=[V("seq","f1-early-next",taps=[B("Machine",0),B("Next",.15)],settle=1.4,shot=True),V("read","f1-r1",texts=["of 8"])]
    a+=[V("seq","f1-early-next2",taps=[B("Machine",0),B("Next",.35)],settle=1.4,shot=True),V("read","f1-r2",texts=["of 8"])]
    a+=[V("seq","f1-card-mid",taps=[B("Human",0),CARDXY(.12)],settle=1.4,shot=True,list=True),V("seq","f1-card-mid2",taps=[CARDXY(0),CARDXY(.15),CARDXY(.3)],settle=1.4,shot=True,list=True),V("read","f1-r3",texts=["of 8"])]
    a+=[V("seq","f1-guess-mid",taps=[B("Machine",0),CARDXY(.2),B("Human",.4)],settle=1.4,shot=True),V("cut","c"),V("read","f1-r4",texts=["of 8"])]
    a+=[REOPEN(2,"f2"),START("s"),V("seq","f2-rush",taps=[x for i in range(4) for x in (B("Human",i*.5),B("Next",i*.5+.25))],settle=1.5,shot=True),V("read","f2-r1",texts=["of 8"]),V("seq","f2-rush2",taps=[x for i in range(4) for x in (B("Machine",i*.9),B("Next",i*.9+.5))],settle=1.5,shot=True,list=True),V("read","f2-r2",texts=["of 8","You got"])]
    return a
def early15():   # an earlier card by its picture in the row; Safari's Back in the middle; away and back
    a=[REOPEN(2,"b1"),START("s"),G("right"),NX(),G("wrong"),NX(),T("b1-first",has="Susan Blackmore, 2009",type="button",settle=1.2,shot=True,list=True),PASS("b1-first-again"),G("wrong","b1-first-new",shot=True),T("b1-backto",has="Back to card",wait=2,settle=1.2,shot=True,list=True),G("right"),V("app","b1-app",settle=1),WAIT(5),V("front","b1-front",settle=1.2),S("b1-after"),NX()]
    for i in range(4): a+=[G("right"),NX()]
    a+=[G("right"),SEE("b1-end"),EXP("b1-score","You got 7 of 8",wait=1),AGAIN("b1-new"),START("s"),G("right","b1-newg",shot=True)]
    return a
def turn15():
    a=[REOPEN(2,"t2"),START("s")]+TURN("t2a")+[G("right")]+TURN("t2b")+[PASS("t2-again")]+TURN("t2c")+[dict(ROT("left","t2-side"),shot=True),G("wrong","t2-sg",shot=True,list=True),T("t2-sn","Next",settle=1.1,shot=True),G("right","t2-sg2",shot=True,list=True),PASS("t2-sagain"),G("wrong","t2-sg3",shot=True),V("seq","t2-turnmid",taps=[B("Next",0)],settle=.5),V("card","t2-mid",want="right",settle=0),dict(ROT("portrait","t2-mid-up"),shot=True,list=True)]
    return a
VO=lambda w,n=None,**k: V("vo",n or "vo-"+w.replace(" ","-").lower(),label=w,**dict(dict(settle=1.2),**k))
def voice15():
    a=[REOPEN(2,"v2"),VO("Start",shot=True),V("speak","v2-s1"),VO("Human","v2-g1",shot=True),V("speak","v2-s2"),VO("Hide author","v2-hide",shot=True),V("speak","v2-s3"),VO("Show author","v2-show",shot=True),V("speak","v2-s4",settle=0),VO("Hide author","v2-hide2"),VO("Machine","v2-g1b",shot=True),VO("Next","v2-n1",shot=True)]
    for i,x in enumerate("mmhmhhm",2): a+=[VO("Human" if x=="h" else "Machine","v2-g%d"%i),VO("Next" if i<8 else "See results","v2-n%d"%i,shot=i==8)]
    return a+[V("read","v2-score",texts=["You got"]),V("speak","v2-send")]
def movie15():
    PA=lambda n: T(n,"Pause the blinking",settle=.6,shot=True,list=True)
    a=[OPEN(4,"m1-first"),T("s","Start",settle=2),V("change","m1-eggs",pic="eggs",settle=1.4,shot=True,list=True),PA("m1-pause"),V("shot","m1-still",settle=0,burst=8,gap=.12),V("app","m1-app",settle=1),WAIT(4),V("front","m1-front",settle=1),V("shot","m1-still2",settle=0,burst=5,gap=.15),L("m1-paused-l"),T("m1-go","Go on",wait=2,settle=.8,shot=True,list=True),PA("m1-pause2"),T("m1-out","Take the blinks out",settle=1.2,shot=True,list=True),T("m1-in","Put the blinks back",settle=1.2,shot=True,list=True)]
    a+=[PA("m1-pause3"),T("m1-n1","Next picture",settle=2,shot=True,list=True),T("m1-pause4","Pause the blinking",wait=2,settle=.6,shot=True),T("m1-show","Show me",settle=1.4,shot=True,list=True),V("shot","m1-still3",settle=0,burst=6,gap=.15),T("m1-back","Back",settle=1.5,shot=True,list=True),T("m1-n1b","Next picture",settle=1.6,shot=True,list=True),T("x","Show me",wait=2,settle=1),T("m1-n2","Next picture",settle=1.8),T("m1-show3","Show me",settle=1.2),T("m1-part2","Go to part 2",settle=1.2,shot=True),T("m1-back2","Back",settle=1.4,shot=True,list=True),T("m1-part2b","Go to part 2",settle=1.2),T("g","Close all the gaps",settle=1.6),T("m","What does this mean?",settle=1.2,list=True)]
    a+=[T("m1-link1",has="Still Point",type="link",nth=0,settle=3,shot=True),V("url","m1-u1"),V("bar","m1-tabs",any=["TabOverviewButton"],wait=2,settle=1.5,shot=True),V("list","x")]
    return a
def links15(): # each of the two links on its own
    a=[]
    for n,h in (("l1","Still Point"),("l2","Rensink")):
        a+=[REOPEN(4,n),T("s","Start",settle=2)]
        for i in range(3): a+=[T("x","Show me",settle=.9),T("y","Next picture" if i<2 else GAPS,settle=1.4)]
        a+=[T("g","Close all the gaps",settle=1.4),T("m",MEAN,settle=1.2),DOWN(n+"-down",speed=700,list=True),T(n+"-tap",has=h,type="link",nth=0,settle=4,shot=True),V("url",n+"-url"),V("chrome",n+"-bars",settle=0)]
    return a
def back15():   # Put them back, a link at every width
    P4=lambda n: [T(n+"-w%d"%i,w,settle=.9,shot=i==3) for i,w in enumerate(WORDS)]
    PB=lambda n: T(n,"Put them back",settle=1.3,shot=True,list=True)
    a=[OPEN(3,"p-first"),T("p-w",WORDS[0],settle=1,shot=True),PB("p-back1")]+P4("p1")+[PB("p-back2")]+P4("p2")+[T("p-one","Put “It” back",settle=1.1,shot=True),T("p-one2",WORDS[0],settle=1.1),V("twice","p-twice",label="Put them back",settle=1.4,shot=True,list=True)]
    a+=[V("seq","p-fast",taps=[{"label":WORDS[0],"at":0},{"label":WORDS[1],"at":.15},{"label":WORDS[2],"at":.3},{"label":WORDS[3],"at":.45}],settle=1.6,shot=True,list=True),PB("p-back3")]+P4("p3")+[T("p-mean",MEAN,settle=1.1,shot=True,list=True),SBACK("p-sback")]
    return a+[PB("p-back4"),V("read","p-r",texts=["Lift out","Put"])]
def red15(): return [OPEN(5,"r-first"),LQ("r-red","red",4,shot=True,list=True),LQ("r-black","black",6,shot=True),REOPEN(5,"r2"),ROT("left"),LQ("r-side-black","black",4,plain=True,shot=True,list=True),ROT("portrait")]
def bars15():   # the button that moves on, with no scroll by hand and then after one short scroll, where Safari's bar lies on it
    a=[]
    F=lambda n: DOWN(n,y1=.6,y2=.35,speed=900,settle=1.0)
    a+=[OPEN(3,"w3")]+[T("x",w,settle=.9) for w in WORDS]+[S("w3-all"),V("quick","w3-mean",label=MEAN,settle=1.2,shot=True)]
    a+=[REOPEN(3,"w3b")]+[T("x",w,settle=.9) for w in WORDS[:3]]+[F("w3b-f"),V("quick","w3b-last",label=WORDS[3],settle=1.2,shot=True),V("quick","w3b-mean",label=MEAN,settle=1.2,shot=True)]
    a+=[REOPEN(4,"w4"),T("s","Start",settle=2)]
    for i in range(3): a+=[V("quick","w4-show%d"%i,label="Show me",settle=1.1,shot=i==0),V("quick","w4-n%d"%i,label="Next picture" if i<2 else GAPS,settle=1.6,shot=True)]
    a+=[F("w4-f"),V("quick","w4-close",label="Close all the gaps",settle=1.6,shot=True),V("quick","w4-mean",label=MEAN,settle=1.2,shot=True)]
    return a+[REOPEN(5,"w5"),LQ("b","black",4),LQ("r","red",7),V("quick","w5-mean",label=MEAN,settle=1.3,shot=True)]
P["two"]=[{"all":cards15()+fast15()},{"all":early15()+turn15()+voice15()},{"all":movie15()+back15()+red15()},{"se":bars15()+links15(),"duo":bars15()+links15(),"max":bars15()+holes("h",REOPEN),"mini":links15()}]

Z=lambda n: V("read",n,texts=["Artificial Minds, home"],settle=0)     # 112 points wide: not zoomed
M3=[T("x","Show me",settle=.9),T("y","Next picture",settle=1.6),T("x","Show me",settle=.9),T("y","Next picture",settle=1.6),T("x","Show me",settle=.9)]
def TW(n,g=.12,**k): return [V("twice",n,gapp=g,settle=1.4,shot=True,**k),Z(n+"-z")]
def zoom15():
    a=[]
    for g in (.07,.12,.2,.3): a+=[REOPEN(4,"z"),T("s","Start",settle=2)]+TW("z-show-%d"%(g*100),g,label="Show me")
    a+=[REOPEN(4,"z")]+TW("z-start4",label="Start")+[REOPEN(4,"z"),T("s","Start",settle=2)]+TW("z-hint",label="Give me a hint")+[REOPEN(4,"z"),T("s","Start",settle=2),T("h","Give me a hint",settle=1.2)]+TW("z-hint2",label="Another hint")
    a+=[REOPEN(4,"z"),T("s","Start",settle=2),T("sh","Show me",settle=1)]+TW("z-out",label="Take the blinks out")+[REOPEN(4,"z"),T("s","Start",settle=2),T("sh","Show me",settle=1)]+TW("z-next",label="Next picture")
    a+=[REOPEN(4,"z"),T("s","Start",settle=2)]+M3+TW("z-part2",label=GAPS)+[REOPEN(4,"z"),T("s","Start",settle=2)]+M3+[T("p",GAPS,settle=1)]+TW("z-strip",has="Two days",type="button")+TW("z-close",label="Close all the gaps")
    a+=[REOPEN(1,"z")]+TW("z-start1",label="Start")+[REOPEN(1,"z"),T("s","Start",settle=.9)]+TW("z-found",label="Found it")+TW("z-back1",label="Back")
    a+=[REOPEN(1,"z"),T("s","Start",settle=.7)]+steps1(6)+TW("z-keep",label="Keep it to myself")
    a+=[REOPEN(2,"z")]+TW("z-start2",label="Start")+[REOPEN(2,"z"),T("s","Start",settle=1)]+TW("z-human",label="Human")+TW("z-next2",label="Next")+[G("right")]+TW("z-card",has="Who wrote this?",type="text",oy=130,ox=60)
    a+=[REOPEN(3,"z")]+TW("z-tile",label=WORDS[0])+TW("z-put",label="Put them back")
    return a
def pinch15():
    a=[]
    for n,o in (("essay",ESSAY("p0")),("diag",V("open","pd",path="duet-diag.html",has="Pointer check",settle=.8)),("p1",REOPEN(1,"p1")),("p4",REOPEN(4,"p4")),("p2",REOPEN(2,"p2"))):
        a+=[o,V("pinch",n+"-x2",scale=2.2,settle=1.4,shot=True),Z(n+"-z"),o,APART(n+"-raw",list=False,a=[.47,.44,.2,.3],b=[.53,.48,.8,.62]),Z(n+"-z2")]
    return a
def paper15():
    a=[]
    for i in (1,2,3,4,5): a+=[OPEN(i,"pr%d"%i),T("pr%d-share"%i,has="Share this page",settle=2,shot=True),V("drag","up",x1=.5,y1=.8,x2=.5,y2=.2,plain=True,speed=1500,settle=1.2,shot=True),V("chrome","pr-c",settle=0),V("bar","pr%d-print"%i,any=["Print"],wait=2,settle=4,shot=True),V("bar","pr%d-cancel"%i,any=["Cancel","Close","close"],wait=2,settle=1.2,shot=True)]
    return a
def rest150(p):
    a=[OPEN(2,p+"2"),T(p+"2-start","Start",settle=1.2,shot=True,list=True),G("wrong",p+"2-g",shot=True,list=True),PASS(p+"2-again"),G("right",p+"2-g2",shot=True),V("quick",p+"2-next",label="Next",settle=1.2,shot=True)]
    a+=[G("right"),T("n","Next",settle=1),G("right",p+"2-g3",shot=True),V("quick",p+"2-n3",label="Next",settle=1.2,shot=True)]
    a+=[OPEN(3,p+"3")]+[T(p+"3-w%d"%i,w,settle=1,shot=True) for i,w in enumerate(WORDS)]+[T(p+"3-m",MEAN,settle=1.2,shot=True)]
    a+=[OPEN(4,p+"4"),T(p+"4-s","Start",settle=2,shot=True)]
    for i in range(3): a+=[T(p+"4-show%d"%i,"Show me",settle=1.2,shot=True),T(p+"4-n%d"%i,"Next picture" if i<2 else GAPS,settle=1.6,shot=True)]
    a+=[T(p+"4-g","Close all the gaps",settle=1.6,shot=True),T(p+"4-m",MEAN,settle=1.2,shot=True)]
    a+=[OPEN(5,p+"5"),LQ(p+"5-b","black",4,shot=True),LQ(p+"5-r","red",7,shot=True),T(p+"5-m",MEAN,settle=1.4,shot=True)]
    a+=[OPEN(1,p+"1"),T(p+"1-s","Start",settle=1,shot=True)]+[T(p+"1-a%d"%i,x,settle=.9,shot=i in(3,5)) for i,x in enumerate(A1)]+[T(p+"1-k","Keep it to myself",settle=1.2,shot=True)]
    return a
def big150(): return [OPEN(1,"z-first"),V("bar","z-menu",any=["MoreMenuButton"],settle=1.5,shot=True),V("bar","z-zoom",any=["Page Zoom"],settle=1.5,shot=True),V("chrome","z-bars",settle=0)]+[V("tapxy","z-in%d"%i,x=.71,y=.929,settle=1) for i in range(3)]+[S("z-after"),V("tapxy","z-shut",x=.5,y=.12,settle=1.2),L("z-page")]+rest150("z")
P["three"]=[{"all":zoom15()},{"se":pinch15()+paper15(),"max":big150(),"duo":pinch15()}]

P["four"]=[{"all":movie15()+back15()+red15()},{"se":bars15()+links15(),"duo":bars15()+links15(),"max":bars15()+holes("h",REOPEN),"mini":links15()},{"all":voice15()}]

def links15b():   # the two links on a phone, with the page at rest before the tap
    a=[]
    for n,h in (("l1","Still Point"),("l2","Rensink")):
        a+=[REOPEN(4,n),T("s","Start",settle=2)]
        for i in range(3): a+=[T("x","Show me",settle=.9),T("y","Next picture" if i<2 else GAPS,settle=1.4)]
        a+=[T("g","Close all the gaps",settle=1.4),T("m",MEAN,settle=1.2),DOWN(n+"-down",y1=.7,y2=.3,speed=350,hold=.3,settle=2.5),T(n+"-tap",has=h,type="link",nth=0,settle=4,shot=True),V("bar",n+"-tabs",any=["TabOverviewButton"],wait=2,settle=2,shot=True),V("bar",n+"-done",any=["Done","TabOverviewDoneButton","checkmark"],wait=2,settle=1.5)]
    return a
def app2(): return [INAPP(2,"ap"),T("ap-s","Start",settle=1.2,shot=True),G("wrong","ap-g",shot=True,list=True),PASS("ap-again"),G("right","ap-new",shot=True),T("ap-n","Next",settle=1.1,shot=True),V("twice","ap-g2",label="Human",settle=1.5,shot=True),T("ap-n2","Next",settle=1.1),T("ap-first",has="Susan Blackmore, 2009",type="button",settle=1.2,shot=True),INAPP(4,"ap4"),V("twice","ap4-start2",label="Start",settle=2,shot=True),V("insafari","back")]
P["five"]=[{"all":links15b()+app2()}]
P["six"]=[{"all":voice15()}]

# ---- job 2: the number that bounces, the answer that flies into its row ----
C=lambda n,**k: V("count",n,**dict(dict(settle=0,shot=True),**k))
FILM=lambda n: V("film",n,settle=.5)
CUT=V("cut","cut",settle=.2)
SPOT=lambda k,**s: V("spot","spot-"+k,**dict({"as":k,"settle":0},**s))
def MS(k): return [REOPEN(1,"m"),T("s","Start",settle=.8)]+[T("s%d"%i,a,settle=1.25) for i,a in enumerate(A1[:k],1)]
def SEQ(n,*t,**k): return V("seq",n,taps=list(t),**dict(dict(settle=1.5),**k))
def at(what,t,**k): return dict({"label":what} if isinstance(what,str) and what[0]!="#" else {"spot":what[1:]},at=t,**k)
def breakfly():   # an answer pressed at 0: the flight runs from about 0.5 to 1.1 s
    a=MS(6)+[SPOT("field",type="field"),C("b-step7")]
    a+=[REOPEN(1,"b"),SPOT("sback",bar="BackButton"),FILM("film-fly")]
    for t in (.58,.72,.86,1.0):   # the same place again, while it flies
        n="b-same%d"%(t*100); a+=MS(2)[:]+[SEQ(n,at(A1[2],0),at(A1[2],t)),C(n+"-c")]
    for t in (.6,.8,1.0):         # the page's Back while it flies
        n="b-back%d"%(t*100); a+=MS(2)+[SEQ(n,at(A1[2],0),at("Back",t)),C(n+"-c")]
    for t in (.7,.95): n="b-sback%d"%(t*100); a+=MS(3)+[SEQ(n,at(A1[3],0),at("#sback",t),settle=2.2),C(n+"-c")]
    for t in (.55,.8): n="b-scroll%d"%(t*100); a+=MS(1)+[SEQ(n,at(A1[1],0),dict(at(A1[1],t),dy=-120,secs=.2,ox=-60)),C(n+"-c")]
    a+=[CUT,FILM("film-fly2")]
    for t in (.35,.6): n="b-turn%d"%(t*100); a+=MS(3)+[SEQ(n,at(A1[3],0),then="left",thenAt=t,settle=2),C(n+"-side"),dict(ROT("portrait",n+"-up"),shot=True),C(n+"-c",shot=False)]
    for t in (.55,.75): n="b-home%d"%(t*100); a+=MS(4)+[SEQ(n,at(A1[4],0),then="home",thenAt=t,settle=2.5),V("front",n+"-front",settle=1),C(n+"-c")]
    n="b-app"; a+=MS(4)+[SEQ(n,at(A1[4],0),then="app",thenAt=.55,settle=3),V("front",n+"-front",settle=1),C(n+"-c")]
    # step 7 at once: the box is pressed while the answer still flies, then the letters
    for t in (.62,.85): n="b-type%d"%(t*100); a+=MS(5)+[SEQ(n,at(A1[5],0),at("#field",t),settle=.1),V("type",n+"-w",text="I found only words",settle=.4,shot=True),C(n+"-c",shot=False),T(n+"-both","See both lines",settle=1.2,shot=True)]
    a+=MS(5)+[T("s6",A1[5],settle=0),V("keyboard","b-kb0"),T("b-typeslow",type="field",settle=.2),V("type","b-typeslow-w",text="Words",settle=.4,shot=True)]
    a+=[]
    return a+[CUT]
def breakcount():   # Next at 0: the number bounces from about 0 to 0.45 s
    GO=[REOPEN(2,"c"),START("s"),G("right")]; a=[FILM("film-card")]
    for t in (.12,.25,.4,.6): n="n-guess%d"%(t*100); a+=GO+[SEQ(n,at("Next",0),at("Machine",t)),C(n+"-c")]
    for t in (.15,.3,.5): n="n-next%d"%(t*100); a+=GO+[SEQ(n,at("Next",0),at("Next",t)),C(n+"-c")]
    for t in (.2,.35): n="n-old%d"%(t*100); a+=GO+[V("spot","spot-old",**{"as":"old","has":"2009","type":"button","settle":0}),SEQ(n,at("Next",0),at("#old",t)),C(n+"-c")]
    for t in (.05,.25): n="n-turn%d"%(t*100); a+=GO+[SEQ(n,at("Next",0),then="left",thenAt=t,settle=2),C(n+"-side"),dict(ROT("portrait",n+"-up"),shot=True)]
    a+=GO+[SEQ("n-home",at("Next",0),then="home",thenAt=.15,settle=2.5),V("front","n-front",settle=1),C("n-home-c"),CUT,FILM("film-picture")]
    MO=[REOPEN(4,"c4"),T("s","Start",settle=2),T("x","Show me",settle=1.2)]
    for t in (.15,.35): n="p-back%d"%(t*100); a+=MO+[SEQ(n,at("Next picture",0),at("Back",t),settle=2),C(n+"-c")]
    for t in (.2,.5): n="p-again%d"%(t*100); a+=MO+[SEQ(n,at("Next picture",0),at("Next picture",t),settle=2),C(n+"-c")]
    a+=MO+[SEQ("p-turn",at("Next picture",0),then="left",thenAt=.15,settle=2),C("p-side"),dict(ROT("portrait","p-up"),shot=True)]
    return a+[CUT]
def quiet():   # what must not bounce, filmed: Back, a look at an earlier step or card, an edit, a hint, a pause, a new start
    a=MS(4)+[V("spot","spot-row",**{"as":"row","has":"done, change","type":"button","nth":1,"settle":0}),FILM("film-quiet"),T("q-back","Back",settle=1.2),C("q-back-c"),SBACK("q-sback"),C("q-sback-c")]
    a+=MS(4)+[T("q-row",has="done, change",type="button",nth=1,settle=1.3),C("q-row-c"),T("q-edit",A1[0],settle=1.4),C("q-edit-c")]
    a+=MS(6)+[T("k","Keep it to myself",settle=1.2),T("q-tab","Your exact steps and answers",type="button",settle=1.2),T("q-change",has="Change your answer: Your next thought",wait=2,settle=1.3),C("q-change-c"),T("q-new","I’m not sure",settle=1.4),AGAIN("q-again"),START("s"),C("q-start-c")]
    a+=[REOPEN(2,"q2"),START("s"),G("wrong"),NX(),G("wrong"),NX(),T("q2-old",has="2009",type="button",settle=1.3),C("q2-old-c"),PASS("q2-again"),G("right","q2-anew"),C("q2-anew-c"),T("q2-backto",has="Back to card",wait=2,settle=1.3),C("q2-backto-c")]
    a+=[REOPEN(4,"q4"),T("s","Start",settle=2),T("q4-hint","Give me a hint",settle=1.2),T("q4-pause","Pause the blinking",settle=.8),T("q4-go","Go on",wait=2,settle=.8),T("x","Show me",settle=1.2),T("y","Next picture",settle=1.6),T("q4-back","Back",settle=1.6),C("q4-back-c"),CUT]
    return a
def filmed(p,fast=False):   # one whole round of each, as a reader goes, with nothing else running
    a=[OPEN(1,p+"-first"),T("s","Start",settle=1),FILM("film-"+p+"-mirror")]+[T(p+"-a%d"%i,x,settle=1.7) for i,x in enumerate(A1,1)]+[CUT,C(p+"-s7")]
    a+=[REOPEN(2,"c"),START("s"),FILM("film-"+p+"-cards")]+[x for i in range(1,4) for x in (G("right",p+"-g%d"%i),NX(p+"-n%d"%i,settle=1.3))]+[CUT]
    a+=[REOPEN(4,"c"),T("s","Start",settle=2),FILM("film-"+p+"-movie")]
    for i in range(3): a+=[T("x","Show me",settle=1.2),T(p+"-p%d"%i,"Next picture" if i<2 else GAPS,settle=1.6)]
    return a+[CUT,C(p+"-part2")]
MO=lambda to: HOST("motion "+to,settle=1.5)
P["seven"]=[{"se":filmed("f"),"max":[],"duo":[],"mini":[]},{"mini":filmed("f"),"se":[],"max":[],"duo":[]},{"all":breakfly()},{"all":breakcount()}]
P["eight"]=[{"all":quiet()},{"all":[MO("reduced")]+filmed("m")+[MO("full")]}]
LV=[HOST("site site2",settle=.5)]
P["live"]=[{"se":LV+filmed("v"),"max":[],"mini":[]},{"mini":LV+filmed("v"),"se":[],"max":[]},{"all":LV+breakfly()},{"all":LV+breakcount()}]
def atonce(ts=(.55,.7,.85,1.0,1.15,1.3,1.6)):   # step 7: from when on does a press on the box bring the keyboard
    a=MS(6)+[SPOT("field",type="field"),SEQ("y-rest",at("#field",0),settle=1),V("keyboard","y-rest-kb"),S("y-rest-s"),FILM("film-once")]
    for t in ts: n="y-%d"%round(t*100); a+=MS(5)+[SEQ(n,at(A1[5],0),at("#field",t),settle=.9),V("keyboard",n+"-kb"),S(n+"-s")]
    return a+[CUT]
P["nine"]=[{"all":atonce()},{"all":quiet()},{"all":LV+atonce((.7,.85,1.0,1.3))},{"all":[HOST("site site",settle=.3),MO("reduced")]+filmed("m")+[MO("full")]}]
def two():   # is it the page or my hand that loses the second tap?
    D=lambda n: V("open",n,path="duet-diag.html",has="Pointer check",settle=.8); X=lambda x,y,t: {"spot":"mid","ox":x,"oy":y,"at":t}
    a=[D("d0"),V("spot","spot-mid",**{"as":"mid","has":"Pointer check","settle":0})]
    for ap in (False,True):
        for t in (.3,.6,1.6): n="d-%s%d"%("apart" if ap else "one",t*100); a+=[D(n),SEQ(n+"-t",X(0,200,0),X(20,260,t),apart=ap,settle=.6),V("read",n+"-r",texts=["POINTER","TOUCH"]),S(n+"-s")]
    a+=MS(6)+[SPOT("field",type="field"),FILM("film-two")]
    for t in (.62,.75,.9,1.05,1.2,1.4,1.7): n="w-%d"%round(t*100); a+=MS(5)+[SEQ(n,at(A1[5],0),at("#field",t),apart=True,settle=.9),V("keyboard",n+"-kb"),S(n+"-s")]
    return a+[CUT,FILM("film-two2")]+[x for t in (.62,.8,.95,1.1,1.3) for x in MS(2)+[SEQ("w-back%d"%round(t*100),at(A1[2],0),at("Back",t),apart=True),C("w-back%d-c"%round(t*100))]]+[x for t in (.62,.8,.95,1.1,1.3) for x in MS(2)+[SEQ("w-same%d"%round(t*100),at(A1[2],0),at(A1[2],t),apart=True),C("w-same%d-c"%round(t*100))]]+[CUT]
P["ten"]=[{"all":two()}]
def taps():   # every cut by a second finger again, each finger an event of its own
    Q=lambda n,*t,**k: SEQ(n,*t,apart=True,**k); a=[FILM("film-taps")]
    for t in (.65,.8,.95,1.1): n="e-same%d"%round(t*100); a+=MS(2)+[Q(n,at(A1[2],0),at(A1[2],t)),C(n+"-c")]
    for t in (.65,.8,.95,1.1): n="e-back%d"%round(t*100); a+=MS(2)+[Q(n,at(A1[2],0),at("Back",t)),C(n+"-c")]
    for t in (.7,.95): n="e-scroll%d"%round(t*100); a+=MS(1)+[Q(n,at(A1[1],0),dict(at(A1[1],t),dy=-120,secs=.2,ox=-60)),C(n+"-c")]
    a+=[CUT,FILM("film-taps2")]; GO=[REOPEN(2,"c"),START("s"),G("right")]
    for w in ("Machine","Next"):
        for t in (.15,.3,.5,.7): n="e-%s%d"%(w.lower(),round(t*100)); a+=GO+[Q(n,at("Next",0),at(w,t)),C(n+"-c")]
    GM=[REOPEN(4,"c4"),T("s","Start",settle=2),T("x","Show me",settle=1.2)]
    for w in ("Back","Next picture"):
        for t in (.15,.3,.45): n="e-%s%d"%(w[:4].lower(),round(t*100)); a+=GM+[Q(n,at("Next picture",0),at(w,t),settle=2),C(n+"-c")]
    return a+[CUT]
P["eleven"]=[{"se":two(),"mini":two(),"max":[],"duo":[]},{"all":taps()}]
if __name__=="__main__":
    R=P[sys.argv[1]]; out=sys.argv[2]; os.makedirs(out,exist_ok=True)
    for f in os.listdir(out): os.remove(out+"/"+f)
    for i,d in enumerate(R+[{"end":[]}],1): json.dump(d,open(f"{out}/{i}.json","w"),indent=0,ensure_ascii=False)
    print([{k:len(v) for k,v in r.items()} for r in R])
