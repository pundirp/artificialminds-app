"""Brief 14: the five new experiments in the simulator's Safari. python3 walk14.py PLAN OUTDIR"""
import json,sys,os
D="can-artificial-minds-feel/"
PAGE={1:D+"c01-mirror-search.html",2:D+"c03-two-reports.html",3:D+"c05-grammar-trap.html",4:D+"c09-stitched-movie.html",5:D+"c08-where-light-begins.html",0:D+"can-artificial-minds-feel.html"}
HEAD={1:"The Mirror Search",2:"Human or Machine?",3:"The Grammar Trap",4:"The Stitched Movie",5:"Where the Light Begins",0:"Can Artificial Minds Feel"}
def V(do,n=None,**k): return dict({"do":do,"name":n or do},**k)
def OPEN(i,n,**k): return V("open",n,path=PAGE[i],has=HEAD[i],settle=1.5,shot=True,list=True,**k)
def REOPEN(i,n="re"): return V("open",n,path=PAGE[i],has=HEAD[i],settle=1.2)
S=lambda n,**k: V("shot",n,**dict(dict(settle=0.3,shot=True),**k))
L=lambda n,**k: V("shot",n,**dict(dict(settle=0.3,shot=True,list=True),**k))
T=lambda n,label=None,**k: V("tap",n,**(dict(dict(label=label) if label else {},**k)))
WAIT=lambda t: V("wait","w",seconds=t,settle=0)
ROT=lambda to,n=None: V("rotate",n or "turn-"+to,to=to,settle=1.8)
HOST=lambda ask,**k: V("host",ask.replace(" ","-"),ask=ask,**k)
EXP=lambda n,*t,**k: V("expect",n,texts=list(t),settle=0,**k)
DOWN=lambda n,**k: V("drag",n,**dict(dict(x1=.5,y1=.75,x2=.5,y2=.25,plain=True,speed=1200,shot=True,settle=.9),**k))
def downs(n,k,**o): return [DOWN(n+"-d%d"%j,**o) for j in range(1,k+1)]
Q=lambda n,k: [V("quit",settle=1)] 
MEAN="What does this mean?"
# 1. The Mirror Search. The answers of steps 1 to 6; the line of step 7 (None: Keep it to myself)
A1=["Found it","Can’t find it","I’m not sure","Behind my eyes","Can’t find it","A thought"]
def mirror(p,ans=A1,line="I found only words",each=True,look=True,start=True):
    a=[OPEN(1,p+"-first")] if start else []
    a+=[T(p+"-start","Start",settle=.7,shot=look,list=look)]
    for i,x in enumerate(ans,1): a+=[T(p+"-s%d"%i,x,settle=1.0,shot=each,list=each)]
    if line is None: return a+[T(p+"-keep","Keep it to myself",settle=1.2,shot=True,list=True)]
    return a+[T(p+"-field",type="field",settle=1.3,shot=True,list=True),V("keyboard",p+"-kb"),V("type",p+"-type",text=line,settle=.6,shot=True,list=True),T(p+"-both","See both lines",settle=1.3,shot=True,list=True)]
# 2. Human or Machine? The guesses as h and m
def cards(p,g="hmmhmhhm",each=True,start=True):
    a=[OPEN(2,p+"-first")] if start else []
    a+=[T(p+"-start","Start",settle=1.0,shot=True,list=True)]
    for i,x in enumerate(g,1): a+=[T(p+"-g%d"%i,"Human" if x=="h" else "Machine",settle=1.25,shot=each,list=i<3 and each),T(p+"-n%d"%i,"Next" if i<8 else "See results",settle=.95,shot=each and i<8)]
    return a+[L(p+"-end",settle=.5)]
# 3. The Grammar Trap
WORDS=("Lift out “It”","Lift out “The lightning”","Lift out “I”","Lift out “I”")
def grammar(p,order=(0,1,2,3),start=True):
    a=[OPEN(3,p+"-first")] if start else []
    done=set()
    for k,i in enumerate(order,1):
        nth=1 if i==3 and 2 not in done else 0
        a+=[T(p+"-w%d"%k,WORDS[i],nth=nth,settle=1.3,shot=True,list=True)]; done.add(i)
    return a+[T(p+"-mean",MEAN,settle=1.0,shot=True,list=True)]
# 4. The Stitched Movie
def movie(p,start=True):
    a=[OPEN(4,p+"-first")] if start else []
    a+=[T(p+"-start","Start",settle=2.2,shot=True,list=True)]
    for i,k in enumerate(("eggs","word","door")):
        a+=[V("change",p+"-"+k,pic=k,settle=1.4,shot=True,list=True),T(p+"-n%d"%(i+1),"Next: Close the gaps" if i==2 else "Next picture",settle=2.0 if i<2 else 1.0,shot=True,list=True)]
    return a+[T(p+"-strip1",has="Ten seconds of looking",type="button",settle=.9,shot=True),T(p+"-all","Close all the gaps",settle=2.2,shot=True,list=True),T(p+"-mean",MEAN,settle=1.0,shot=True,list=True)]
# 5. Where the Light Begins
LINE=lambda n,which,to,**k: V("line",n,which=which,to=to,**dict(dict(shot=True,settle=.3),**k))
def light(p,b=5,r=3,start=True):
    a=[OPEN(5,p+"-first")] if start else []
    return a+[LINE(p+"-black","black",b),LINE(p+"-red","red",r,list=True),T(p+"-mean",MEAN,settle=1.2,shot=True,list=True)]
P={}

# ---- job 2 ----
AGAIN=lambda n: T(n,"Take the experiment again",settle=1.2,shot=True)
SBACK=lambda n,**k: V("bar",n,any=["BackButton"],**dict(dict(settle=1.2,shot=True),**k))
LQ=lambda n,w,to,**k: V("line",n,which=w,to=to,**dict(dict(settle=0,after=.45),**k))   # no picture
LS=V("lines","lines",settle=0)
def lines(duo=False):
    a=[OPEN(5,"l-first")]
    a+=[LQ("l-b%d"%i,"black",i,shot=i in(0,1,10)) for i in range(0,11)]+[LQ("l-r%d"%i,"red",i,shot=i in(9,5,0)) for i in range(9,-1,-1)]
    a+=[LQ("l-same","black",0,shot=True),LQ("l-b4","black",4),LQ("l-r4","red",4,shot=True,list=True),LQ("l-r6","red",6),LQ("l-r4b","red",4,shot=True)]     # both at one place, the red one from above and from below
    a+=[LQ("l-cross","red",9),LQ("l-cross2","black",10),LQ("l-cross3","black",1,shot=True),V("both","l-both",black=8,red=2,settle=.3,shot=True),V("both","l-both2",black=2,red=8,settle=.3,shot=True)]
    a+=[LQ("l-name-b","black",6,byname=True,shot=True),LQ("l-name-r","red",3,byname=True,shot=True)]
    a+=[LQ("l-edge%d"%i,"black",to,ox=-13,dx=dx,secs=sec) for i,(to,dx,sec) in enumerate([(3,230,.3),(7,260,.15),(4,200,.6),(8,280,.2)])]+[S("l-edge")]
    a+=[LQ("l-out1","red",2,dx=-300,secs=.5),LQ("l-out2","red",9,out=400,secs=.25),LQ("l-out3","black",0,out=-500,secs=.25,shot=True),LQ("l-out4","black",10,out=500,secs=.12,shot=True)]
    return a
def throws():   # fast throws while the machine is busy, filmed
    a=[REOPEN(5,"th"),V("film","film-throws",settle=.4),HOST("load on",settle=.1)]
    for i,(w,to) in enumerate([("black",9),("red",1),("black",1),("red",8),("black",7),("red",0),("black",0),("red",10),("black",5),("red",5),("black",10),("red",2)]): a+=[V("line","t%d"%i,which=w,to=to,secs=[.05,.09,.16][i%3],hold=0,rest=.01,out=[0,250,-250][i%3],after=.25,settle=0)]
    return a+[V("cut","cut"),S("th-end"),LS]
def ends(pairs):  # the last screen for some places of the two lines, and back with Safari's own button
    a=[REOPEN(5,"en")]
    for b,r in pairs: a+=[LQ("en-b%d"%b,"black",b),LQ("en-r%d"%r,"red",r),T("en-%d-%d"%(b,r),MEAN,settle=1.6,shot=True,list=True),SBACK("en-back-%d-%d"%(b,r),shot=False),LS]
    return a
LONG="When I look for the one who is looking I only ever find another look, and then a small warm feeling somewhere behind my eyes that says hello."
def mirror2(line,p,each=False): return mirror(p,line=line,each=False,look=False)+[DOWN(p+"-end",speed=700)]
def keyb():
    a=mirror("k1",line="ok",each=False,look=False)[:-2]   # up to the keyboard
    a+=[V("type","k1-long",text=LONG,settle=.7,shot=True,list=True),V("keyboard","k1-kb"),V("type","k1-more",text=" and more than the box takes",settle=.5,shot=True),T("k1-both","See both lines",settle=1.4,shot=True,list=True),DOWN("k1-end",speed=600)]
    a+=mirror("k2",line="I found 🙂 and 👩‍👩‍👧, twice 🙂🙂",each=False,look=False)+[DOWN("k2-end",speed=600)]
    a+=mirror("k3",line=None,each=False,look=False)
    a+=mirror("k4",line="x",each=False,look=False)[:-3]+[V("type","k4-return",text="Return works\n",settle=1.4,shot=True)]      # the blue key of the keyboard
    a+=mirror("k5",line="x",each=False,look=False)[:-4]+[T("k5-empty","See both lines",settle=1.0,shot=True,list=True),V("bar","k5-done",any=["Done","done","checkmark"],settle=1.2,shot=True)]
    return a
def score():
    a=[]
    for n,g in (("allh","hhhhhhhh"),("allm","mmmmmmmm"),("mix","hhmmhmmh")): a+=cards(n,g,each=False)+[EXP(n+"-score","You got")]
    # three rounds more on the same page, each with its cards in a new order; the walker reads each card and knows who wrote it
    for n,w in (("r1",["right","right","wrong","right","wrong","right","right","right"]),("r2",["wrong"]*8),("r3",["h","m","h","m","m","m","h","h"])):
        a+=[AGAIN(n+"-again"),T(n+"-start","Start",settle=1.0)]
        for i,x in enumerate(w,1): a+=[V("card",n+"-c%d"%i,want=x,settle=1.3,shot=n=="r1" and i==1),T(n+"-n%d"%i,"Next" if i<8 else "See results",settle=1.0)]
        a+=[L(n+"-end",settle=.5)]
    # read it again, then on; a changed mind; an earlier card
    a+=[REOPEN(2,"ra"),T("ra-start","Start",settle=1.0),T("ra-g1","Machine",settle=1.3),T("ra-reread","Read it again",settle=1.0,shot=True,list=True),T("ra-next","Next",settle=1.2,shot=True),T("ra-g2","Machine",settle=1.3),T("ra-reread2","Read it again",settle=1.0),T("ra-change","Human",settle=1.4,shot=True),T("ra-first",has="Susan Blackmore, 2009",type="button",settle=1.2,shot=True),T("ra-backto",has="Back to card",settle=1.2,shot=True,list=True)]
    return a
def orders():
    a=grammar("o1",(3,1,0,2))+[SBACK("o1-back",list=True),T("o1-put","Put them back",settle=1.6,shot=True,list=True)]
    a+=[T("o2-w1","Lift out “The lightning”",settle=1.0),T("o2-w2","Lift out “I”",nth=1,settle=1.0),T("o2-back1","Put “The lightning” back",settle=1.0,shot=True),T("o2-w3","Lift out “It”",settle=1.0),T("o2-w4","Lift out “I”",settle=1.0),T("o2-w5","Lift out “The lightning”",settle=1.2,shot=True,list=True),T("o2-back2","Put “It” back",settle=1.2,shot=True),T("o2-early",MEAN,settle=.3,shot=True),T("o2-w6","Lift out “It”",settle=1.3),T("o2-mean",MEAN,settle=1.0,shot=True),AGAIN("o2-again")]
    a+=[V("seq","o3-fast",taps=[{"label":w,"nth":n,"at":t} for w,n,t in (("Lift out “It”",0,0),("Lift out “The lightning”",0,.18))],settle=1.2,shot=True),V("twice","o3-twice",label="Lift out “I”",settle=1.2,shot=True),L("o3-end")]
    return a
CLOCK=lambda n: V("read",n,texts=["0:0","0:1","0:2"],settle=0)
def blinks():
    a=[OPEN(4,"b-first"),T("b-start","Start",settle=.1),V("film","film-blink",settle=9),V("cut","c"),CLOCK("b-clock1")]
    a+=[V("hold","b-hold",type="other",has="58 eggs in rows",seconds=2.5,settle=.4,shot=True),CLOCK("b-clock2"),T("b-pause","Pause the blinking",settle=.4,shot=True),CLOCK("b-clock3"),WAIT(3),CLOCK("b-clock4"),T("b-go","Go on",settle=.5),T("b-hint","Give me a hint",settle=1.6,shot=True),T("b-hint2","Another hint",settle=1.6,shot=True,list=True),V("change","b-eggs",pic="eggs",settle=2.4,shot=True,list=True)]
    a+=[V("film","film-flip",settle=.2),T("b-out","Take the blinks out",settle=3,shot=True),T("b-in","Put the blinks back",settle=3),V("cut","c"),V("hold","b-hold2",has="58 eggs in rows",seconds=1.8,settle=.5,shot=True)]
    a+=[T("b-n1","Next picture",settle=2.0),T("b-early","Next picture",settle=.5,shot=True),V("tapxy","b-miss",x=.3,y=.52,settle=.3,shot=True),T("b-w-hint","Give me a hint",settle=1.4,shot=True),V("change","b-word",pic="word",settle=1.4,shot=True),T("b-n2","Next picture",settle=2.0),T("b-show","Show me",settle=1.6,shot=True,list=True),T("b-n3","Next: Close the gaps",settle=1.0),V("hold","b-strip-hold",has="Ten seconds of looking",type="button",seconds=1.6,settle=.8,shot=True)]
    a+=[T("b-s2",has="Two days",type="button",settle=.8),T("b-s3",has="Ten minutes of chat",type="button",settle=.8,shot=True),T("b-s1",has="Ten seconds of looking",type="button",settle=.8,shot=True,list=True),T("b-open","Open all the gaps",settle=1.0,shot=True),T("b-mean",MEAN,settle=1.0,shot=True,list=True),V("hold","b-res-hold",has="The egg",seconds=1.5,oy=-60,settle=.6,shot=True)]
    return a
P["places"]=[{"all":lines()+throws()+ends([(0,0),(10,10),(1,4),(5,9),(2,2)])},{"all":keyb()},{"all":score()},{"all":orders()+blinks()}]
def all5(p,k=(5,4,4,5,5)): return mirror(p+"1")+downs(p+"1e",k[0])+cards(p+"2")+downs(p+"2e",k[1])+grammar(p+"3")+downs(p+"3e",k[2])+movie(p+"4")+downs(p+"4e",k[3])+light(p+"5")+downs(p+"5e",k[4])
P["first"]=[{"all":[V("open","a-open",path=PAGE[1],has=HEAD[1],settle=3,shot=True,list=True),V("chrome","a-bars"),V("words","a-words")]+all5("u")}]

# ---- turning, going back, going away, clumsy fingers ----
START=lambda n: T(n,"Start",settle=1.0)
TURN=lambda n,back=True: [V("mark","m",**{"as":n}),dict(ROT("left",n+"-side"),shot=True,list=True)]+([dict(ROT("portrait",n+"-up"),shot=True),V("moved",n+"-moved",**{"as":n})] if back else [])
def steps1(k): return [T("s%d"%i,a,settle=.9) for i,a in enumerate(A1[:k],1)]
def turns():
    a=[OPEN(1,"t1-first")]+TURN("t1a")+[START("s")]+steps1(3)+TURN("t1b")+[T("s4",A1[3],settle=.9),T("s5",A1[4],settle=.9),T("s6",A1[5],settle=1),T("t1-field",type="field",settle=1.2),V("type","t1-type",text="Half a line",settle=.5)]+TURN("t1c")+[V("type","t1-type2",text=" and the rest",settle=.4),T("t1-both","See both lines",settle=1.2,shot=True)]+TURN("t1d")
    a+=[REOPEN(2,"t2"),START("s"),V("card","g1",want="right",settle=1.4)]+TURN("t2a")+[T("n1","Next",settle=1.2)]+TURN("t2b")
    a+=[REOPEN(3,"t3"),T("w1",WORDS[0],settle=1),T("w2",WORDS[1],settle=1)]+TURN("t3a",False)+[T("w3",WORDS[2],settle=1.2,shot=True),dict(ROT("portrait","t3-up"),shot=True),T("w4",WORDS[2],settle=1.4),T("t3-mean",MEAN,settle=1),DOWN("t3-low")]+TURN("t3b")
    a+=[OPEN(4,"t4-first")]+TURN("t4z")+[T("s","Start",settle=2.2),T("h","Give me a hint",settle=1.4)]+TURN("t4a",False)+[V("change","t4-found",pic="eggs",settle=1.6,shot=True,list=True),dict(ROT("portrait","t4-up"),shot=True),T("n1","Next picture",settle=1.6),T("s2","Show me",settle=1.2),T("n2","Next picture",settle=1.6),T("s3","Show me",settle=1.2),T("n3","Next: Close the gaps",settle=1),T("t4-one",has="Two days",type="button",settle=.8)]+TURN("t4b")+[T("t4-all","Close all the gaps",settle=1.5),T("t4-mean",MEAN,settle=1,shot=True)]+TURN("t4c")
    a+=[REOPEN(5,"t5"),LQ("b","black",4),LQ("r","red",7),LS]+TURN("t5a",False)+[LS,LQ("b2","black",6,shot=True),LQ("r2","red",2,shot=True),dict(ROT("portrait","t5-up"),shot=True),LS,V("turnheld","t5-held",settle=1,shot=True),LS,dict(ROT("portrait","t5-up2"),shot=True),T("t5-mean",MEAN,settle=1.4),DOWN("t5-low")]+TURN("t5b")
    return a
ESSAY=lambda n: V("open",n,path=PAGE[0]+"#experiments",has="Try to find the one doing",settle=1.5,shot=True)
CARD={1:"Try to find the one doing",2:"Guess who wrote each one",3:"Take the word I out",4:"Check whether experience really",5:"Draw the line where feeling ends"}
def INTO(i,n): return T(n,has=CARD[i],type="link",wait=8,settle=2.2,shot=True)
EDGE=lambda n,y=.5,**k: V("edge",n,y=y,**dict(dict(settle=1.6,shot=True,list=True),**k))
FWD=lambda n: V("edge",n,right=True,y=.5,settle=1.6,shot=True)
WH=lambda n: V("url",n,settle=0)
def backs():
    a=[ESSAY("e0"),INTO(1,"e1"),START("s")]+steps1(2)+[T("e1-back","Back",settle=1,shot=True),T("e1-back2","Back",settle=1),T("e1-back3","Back",settle=1,shot=True),START("s"),T("e1-again1","Found it",settle=1,shot=True),T("x","Found it",settle=1),SBACK("e1-sback"),EDGE("e1-edge",.5),T("y",A1[0],settle=1)]
    a+=[T("y%d"%i,x,settle=1) for i,x in enumerate(A1[1:],2)]+[T("e1-keep","Keep it to myself",settle=1.2,shot=True),EDGE("e1-end-edge"),V("bar","e1-fwd",any=["ForwardButton","Forward"],wait=1,settle=1.5,shot=True),FWD("e1-fwd2"),WH("w1"),T("e1-leave0","Take the experiment again",settle=1.2,shot=True),START("s"),T("q",A1[0],settle=.9),T("e1-leave","Leave the experiment",settle=2.5,shot=True),WH("w1b"),SBACK("e1-return"),L("e1-return-l")]
    a+=[ESSAY("e2-0"),INTO(2,"e2"),START("s"),V("card","c",want="right",settle=1.4),T("n","Next",settle=1.2),V("card","c",want="wrong",settle=1.4),EDGE("e2-edge"),WH("w2"),FWD("e2-fwd"),L("e2-fwd-l"),START("s"),V("card","c",want="right",settle=1.4),T("e2-leave","Leave the experiment",settle=2.5,shot=True)]
    a+=[ESSAY("e3-0"),INTO(3,"e3"),T("w1",WORDS[0],settle=1),T("w2",WORDS[1],settle=1),T("w3",WORDS[2],settle=1),T("w4",WORDS[2],settle=1.4),T("m",MEAN,settle=1),EDGE("e3-edge"),V("bar","e3-fwd",any=["ForwardButton","Forward"],wait=1,settle=1.2),FWD("e3-fwd2"),EDGE("e3-edge2"),EDGE("e3-edge3"),WH("w3"),FWD("e3-fwd3"),L("e3-l"),T("e3-leave","Leave the experiment",settle=2.5,shot=True)]
    a+=[ESSAY("e4-0"),INTO(4,"e4"),T("s","Start",settle=2),T("sh","Show me",settle=1.2),T("n1","Next picture",settle=1.8),T("e4-back","Back",settle=1.8,shot=True,list=True),T("sh","Show me",settle=1.2),T("n1","Next picture",settle=1.8),EDGE("e4-edge"),WH("w4"),FWD("e4-fwd"),L("e4-l"),T("s","Start",settle=2),T("e4-back0","Back",settle=1.2,shot=True),T("s","Start",settle=2),T("e4-leave","Leave the experiment",settle=2.5,shot=True)]
    a+=[V("open","e5-0",path=PAGE[0]+"#s4-5",has="Draw the line where",settle=1.5,shot=True),INTO(5,"e5"),WH("w5")]
    a+=[LQ("e5-d%d"%i,"black",to,ox=ox,dx=dx,secs=sec,shot=i in(0,5)) for i,(to,ox,dx,sec) in enumerate([(3,-14,250,.25),(8,-15,300,.12),(2,-14,280,.5),(9,-12,200,.08),(5,-15,320,.9),(1,-15,300,.2)])]+[WH("w5b"),L("e5-still"),EDGE("e5-edge",.62),WH("w5c"),FWD("e5-fwd"),LQ("b","black",5),LQ("r","red",8),T("m",MEAN,settle=1.5),EDGE("e5-end-edge"),T("e5-leave","Leave the experiment",settle=2.5,shot=True)]
    return a
MID={1:[START("s")]+steps1(3),2:[START("s"),V("card","c",want="right",settle=1.4),T("n","Next",settle=1.2),V("card","c",want="right",settle=1.4)],3:[T("w1",WORDS[0],settle=1),T("w2",WORDS[1],settle=1.2)],4:[T("s","Start",settle=2),T("h","Give me a hint",settle=1.2)],5:[LQ("b","black",4),LQ("r","red",7)]}
def away():
    a=[]
    for i in (1,2,3,4,5):
        n="a%d"%i; t=60 if i==4 else 8
        a+=[REOPEN(i,n)]+MID[i]+[S(n+"-before"),V("mark","m",**{"as":n}),V("app",n+"-app",settle=1),WAIT(t),V("front",n+"-front",settle=1.2),S(n+"-after"),V("moved",n+"-app-moved",**{"as":n})]+([LS] if i==5 else [])
        a+=[V("lock",n+"-lock",settle=5),V("lock",n+"-wake",settle=1),V("unlock",n+"-unlock",settle=1),V("front",n+"-front2",settle=1.2),S(n+"-after-lock"),V("moved",n+"-lock-moved",**{"as":n})]
        a+=[V("bar",n+"-tabs",any=["TabOverviewButton"],settle=1.5,shot=i==1),V("bar",n+"-new",any=["NewTabButton","New Tab","Add"],wait=2,settle=1.5,shot=i==1),V("bar",n+"-tabs2",any=["TabOverviewButton"],settle=1.5),S(n+"-tabview"),V("tapxy",n+"-tabback",x=.27,y=.3,settle=1.5),S(n+"-after-tab"),L(n+"-after-tab-l")] if i in(1,4) else []
        a+=[V("bar",n+"-reload",any=["ReloadButton"],settle=2.5,shot=True)]
    return a
def clumsy():
    a=[REOPEN(1,"c1"),V("twice","c1-start2",label="Start",settle=1.2,shot=True),V("twice","c1-found2",label="Found it",settle=1.4,shot=True),V("twice","c1-slow2",label="Can’t find it",gapp=.35,settle=1.4,shot=True),V("seq","c1-two",taps=[{"label":"Found it","at":0},{"label":"I’m not sure","at":0.0}],settle=1.4,shot=True),V("dragfrom","c1-scroll",label="Behind my eyes",dy=-160,settle=.8,shot=True),V("dragfrom","c1-off",label="Behind my eyes",dx=0,dy=90,secs=.6,hold=.3,settle=1,shot=True),V("pinch","c1-pinch",settle=1,shot=True),V("pinch","c1-pinch2",scale=.5,settle=1,shot=True)]
    a+=[REOPEN(2,"c2"),V("twice","c2-start2",label="Start",settle=1.4,shot=True),V("seq","c2-both",taps=[{"label":"Human","at":0},{"label":"Machine","at":0}],settle=1.5,shot=True),V("twice","c2-next2",label="Next",settle=1.5,shot=True),V("seq","c2-quick",taps=[{"label":"Machine","at":0},{"label":"Next","at":.3},{"label":"Next","at":.6},{"label":"Next","at":.9}],settle=1.6,shot=True),V("twice","c2-guess2",label="Human",settle=1.6,shot=True),V("tap","c2-gap",label="Human",ox=80,settle=1.4,shot=True),V("dragfrom","c2-scroll",label="Machine",dy=-140,settle=1,shot=True)]
    a+=[REOPEN(3,"c3"),V("twice","c3-tile2",label=WORDS[0],settle=1.4,shot=True),V("seq","c3-two",taps=[{"label":WORDS[1],"at":0},{"label":WORDS[2],"at":0}],settle=1.4,shot=True),V("dragfrom","c3-scroll",has="Lift out",type="button",dy=-150,settle=1,shot=True),V("dragfrom","c3-dragtile",has="Lift out",type="button",dx=200,secs=.5,settle=1.2,shot=True)]
    a+=[REOPEN(4,"c4"),V("twice","c4-start2",label="Start",settle=2.2,shot=True),V("twice","c4-hint2",label="Give me a hint",settle=1.6,shot=True),V("seq","c4-two",taps=[{"has":"58 eggs in rows","at":0,"ox":-60},{"has":"58 eggs in rows","at":0,"ox":40}],settle=.4,shot=True),V("dragfrom","c4-scroll",has="58 eggs in rows",dy=-150,settle=1,shot=True),V("twice","c4-show2",label="Show me",settle=1.6,shot=True),V("twice","c4-next2",label="Next picture",settle=2,shot=True),T("x","Show me",settle=1.2),T("x","Next picture",settle=1.8),T("x","Show me",settle=1.2),V("twice","c4-gaps2",label="Next: Close the gaps",settle=1.4,shot=True),V("twice","c4-strip2",has="Two days",type="button",settle=1.2,shot=True),V("twice","c4-all2",label="Close all the gaps",settle=1.6,shot=True),V("dragfrom","c4-strip-scroll",has="Ten seconds",type="button",dy=-140,settle=1,shot=True),V("twice","c4-mean2",label=MEAN,settle=1.6,shot=True)]
    a+=[REOPEN(5,"c5"),V("drag","c5-scroll-list",x1=.5,y1=.55,x2=.5,y2=.35,secs=.3,settle=1,shot=True),LS,V("drag","c5-scroll-up",x1=.5,y1=.4,x2=.5,y2=.6,secs=.3,settle=1),LQ("b","black",5),LQ("r","red",5,shot=True),V("twice","c5-mean2",label=MEAN,settle=1.6,shot=True),DOWN("c5-low"),V("twice","c5-again2",label="Take the experiment again",settle=1.6,shot=True),LS]
    return a
P["moves"]=[{"all":turns()},{"all":backs()},{"all":clumsy()},{"all":away()}]

# ---- again, with care: what looked wrong in the first runs ----
def fingers2():   # is it the page or the simulator that changes two fingers for each other?
    F=lambda n,a,b: V("pair",n,a=a,b=b,settle=.5,shot=True)
    a=[]
    for i,(u,v) in enumerate([([.1,.45,.1,.6],[.9,.45,.9,.3]),([.1,.45,.1,.3],[.9,.45,.9,.6]),([.1,.45,.1,.45],[.9,.45,.9,.6])]): a+=[V("open","f%d-page"%i,path="duet-diag.html",has="Pointer check",settle=.8),F("f%d"%i,u,v),V("read","f%d-r"%i,texts=["POINTER","TOUCH"])]
    return a
def keyb2():
    a=[]
    up=lambda n: mirror(n,line="x",each=False,look=False)[:-2]
    a+=[V("film","film-keys")]+up("m1")+[S("m1-up")]+[V("type","m1-t%d"%i,text=t,settle=.8,shot=True,list=i==0) for i,t in enumerate(["I"," found"," a voice that says it is me and then nothing"," more"])]+[V("quick","m1-both",label="See both lines",settle=1.5,shot=True),EXP("m1-there","What you found",wait=1),V("quick","m1-both2",label="See both lines",wait=1,settle=1.5,shot=True),EXP("m1-there2","What you found",wait=1),V("cut","c")]
    a+=up("m2")+[V("type","m2-t",text="Short",settle=.8,shot=True),V("bar","m2-done",any=["Done"],settle=1.2,shot=True),V("quick","m2-both",label="See both lines",settle=1.5,shot=True),EXP("m2-there","What you found",wait=1)]
    a+=up("m3")+[V("type","m3-t",text=LONG,settle=.8,shot=True),V("bar","m3-done",any=["Done"],settle=1.2,shot=True),V("quick","m3-both",label="See both lines",settle=1.5,shot=True),EXP("m3-there","What you found",wait=1),DOWN("m3-low",speed=600)]
    a+=up("m4")+[V("type","m4-t",text="Short",settle=.8),DOWN("m4-scroll",y1=.35,y2=.15,speed=500),V("quick","m4-both",label="See both lines",settle=1.5,shot=True),EXP("m4-there","What you found",wait=1),V("quick","m4-keep",label="Keep it to myself",wait=1,settle=1.5,shot=True)]
    return a
def dead():   # the first tap after a scroll that makes Safari's bar small
    a=[]
    for k,t in enumerate((.1,1.5)):
        a+=cards("d%d"%k,"hhhhhhhh",each=False)+[DOWN("d%d-down1"%k,speed=700,settle=t),DOWN("d%d-down2"%k,speed=700,settle=t),V("quick","d%d-tap"%k,label="Take the experiment again",settle=1.2,shot=True),V("read","d%d-r"%k,texts=["You got","Start"])]
    return a
P["again"]=[{"all":fingers2()+keyb2()},{"all":dead()}]
P["moves1"]=[P["again"][0],{"all":turns()},{"all":clumsy()}]
P["moves2"]=[{"all":backs()},{"all":away()},P["again"][1]]

# ---- how it looks and what is said ----
def short5(p,vo=False,each=False):   # every experiment once, with a look at each kind of screen
    v=(lambda n:[V("speak",n,settle=0)]) if vo else (lambda n:[])
    a=[OPEN(1,p+"1-first")]+v(p+"1-vo0")+[T("s","Start",settle=1,shot=True)]+v(p+"1-vo1")+steps1(3)+[S(p+"1-s4")]+[T("s%d"%i,x,settle=.9) for i,x in enumerate(A1[3:],4)]+[S(p+"1-s7")]+v(p+"1-vo7")+[T("k","Keep it to myself",settle=1.2,shot=True)]+v(p+"1-voend")+downs(p+"1e",3)
    a+=[OPEN(2,p+"2-first"),T("s","Start",settle=1.2,shot=True)]+v(p+"2-vo1")+[V("card","g",want="wrong",settle=1.4,shot=True)]+v(p+"2-vo2")
    for i in range(7): a+=[T("n","Next",settle=1.1),V("card","g",want="right",settle=1.35)]
    a+=[T(p+"2-end","See results",settle=1.2,shot=True)]+v(p+"2-voend")+[T(p+"2-row",has="Hume, 1739",type="button",settle=1,shot=True)]+downs(p+"2e",3)
    a+=[OPEN(3,p+"3-first")]+v(p+"3-vo0")+[T(p+"3-w1",WORDS[0],settle=1.1,shot=True)]+v(p+"3-vo1")+[T("w2",WORDS[1],settle=1.1),T("w3",WORDS[2],settle=1.1),T(p+"3-w4",WORDS[2],settle=1.5,shot=True)]+v(p+"3-vo4")+[T(p+"3-mean",MEAN,settle=1.2,shot=True)]+downs(p+"3e",3)
    a+=[OPEN(4,p+"4-first")]+v(p+"4-vo0")+[T(p+"4-start","Start",settle=2.2,shot=True)]+v(p+"4-vo1")+[T(p+"4-hint","Give me a hint",settle=1.4,shot=True),T(p+"4-show","Show me",settle=2,shot=True)]+v(p+"4-vo2")+[T("n","Next picture",settle=1.8),T("sh","Show me",settle=1.2,shot=True),T("n","Next picture",settle=1.8),T("sh","Show me",settle=1.2),T(p+"4-strips","Next: Close the gaps",settle=1.2,shot=True)]+v(p+"4-vo3")+[T(p+"4-shut","Close all the gaps",settle=2.2,shot=True),T(p+"4-mean",MEAN,settle=1.2,shot=True)]+v(p+"4-voend")+downs(p+"4e",3)
    a+=[OPEN(5,p+"5-first")]+v(p+"5-vo0")+[LQ(p+"5-b","black",4,shot=True),LQ(p+"5-r","red",7,shot=True)]+v(p+"5-vo1")+[T(p+"5-mean",MEAN,settle=1.4,shot=True)]+v(p+"5-voend")+downs(p+"5e",4)
    return a
def zoomed():   # Safari's own text size at 150 percent, by the buttons of its page menu
    a=[OPEN(1,"z-first"),V("bar","z-menu",any=["MoreMenuButton"],settle=1.5,shot=True),V("chrome","z-bars",settle=0)]
    a+=[V("bar","z-more",any=["Show More","More","ellipsis","PageMenuMoreButton"],wait=1,settle=1.2,shot=True),V("chrome","z-bars2",settle=0)]
    for i in range(4): a+=[V("bar","z-in%d"%i,any=["Zoom In","Increase Text Size","ZoomInButton","textformat.size.larger","Larger Text","plus.magnifyingglass"],wait=1.5,settle=1)]
    return a+[S("z-after"),V("chrome","z-bars3",settle=0),V("tapxy","z-close",x=.5,y=.25,settle=1.2),L("z-page")]
P["views1"]=[{"se":[HOST("textsize accessibility-extra-extra-extra-large",settle=2)]+short5("x")+[HOST("textsize large")],
 "max":zoomed()+short5("z"),
 "duo":[V("duo","unfold",degrees=180,settle=3)]+short5("o")+[V("duo","fold",degrees=0,settle=2)],
 "mini":short5("v",vo=True)}]
P["views2"]=[{"se":[HOST("appearance dark",settle=2)]+short5("k")+[HOST("appearance light")],
 "max":[HOST("contrast enabled",settle=2)]+short5("h",vo=True)+[HOST("contrast disabled")],
 "duo":[HOST("motion reduced",settle=2)]+short5("m")+[HOST("motion full")],
 "mini":[HOST("motion reduced",settle=2),dict(ROT("left"))]+short5("n")+[HOST("motion full"),ROT("portrait")]}]
# ---- the way in and out ----
APX=lambda n,w: [T(n,w,type="button",settle=1.3,shot=True),DOWN(n+"-d",speed=700),V("read",n+"-r",texts=["Close",w]),T(n+"-shut",w,type="button",settle=1.2,shot=True)]
def inout():
    a=[]
    for i in (1,2,3,4,5):
        n="i%d"%i
        a+=[V("open",n+"-essay",path=PAGE[0]+("#s4-5" if i==5 else "#experiments"),has=CARD[i],settle=1.5,shot=True),DOWN(n+"-nudge",y1=.6,y2=.52,speed=300),V("mark","m",**{"as":n}),INTO(i,n+"-in"),SBACK(n+"-out",settle=2),V("moved",n+"-moved",**{"as":n}),INTO(i,n+"-in2"),T(n+"-wayback",has="Back to the essay, Can",type="link",settle=2.2,shot=True) if i in(1,2,4) else T(n+"-leave","Leave the experiment",settle=2.2,shot=True),WH(n+"-w")]
        if i==5: a+=[INTO(5,n+"-in3"),T("x","Search the site",type="link",settle=2.2,shot=True),SBACK("b",settle=1.5)]
    a+=mirror("ia",line=None,each=False,look=False)+APX("ia-table","Your exact steps and answers")+[T("ia-open2","Your exact steps and answers",type="button",settle=1.2),T("ia-change","Change your answer: Your next thought",wait=2,settle=1.3,shot=True),T("ia-new","I’m not sure",settle=1.4,shot=True)]+APX("ia-src","Sources")+[T("ia-next",has="Next experiment",type="link",settle=2.2,shot=True)]
    a+=[REOPEN(5,"ib"),LQ("b","black",4),LQ("r","red",7),T("m",MEAN,settle=1.4)]+APX("ib-src","Sources")+[T("ib-essay",label="Back to the essay",type="link",settle=2.2,shot=True)]
    a+=[REOPEN(1,"ic"),T("ic-share",has="Share this page",settle=2,shot=True,list=True),V("chrome","ic-sheet",settle=0),V("bar","ic-close",any=["Close","header.closeButton","Cancel"],wait=2,settle=1.2,shot=True),T("ic-menu","Menu",type="button",settle=1.5,shot=True)]
    return a
LIVE=lambda i,n: V("live",n,path=PAGE[i],has=HEAD[i],settle=3,shot=True)
def live():   # the live site itself, once
    a=[]
    for i,f in ((1,lambda:[START("s")]+steps1(6)+[T("k","Keep it to myself",settle=1.2,shot=True)]),(2,lambda:[START("s"),V("card","g",want="right",settle=1.4,shot=True)]),(3,lambda:[T("w%d"%j,WORDS[j if j<3 else 2],settle=1.2) for j in range(4)]+[T("m",MEAN,settle=1.2,shot=True)]),(4,lambda:[T("s","Start",settle=2.2),V("change","e",pic="eggs",settle=1.4,shot=True)]),(5,lambda:[LQ("b","black",4),LQ("r","red",7,shot=True),T("m",MEAN,settle=1.4,shot=True)])):
        a+=[LIVE(i,"live%d"%i)]+f()
    return a
P["inout"]=[{"all":inout()},{"max":live(),"mini":live()}]
def INAPP(i,n): return V("inapp",n,path=PAGE[i],has=HEAD[i],settle=1.5,shot=True,list=True)
def inapp():   # the pages in a web view set as the app sets its own: the keyboard, and where the button that moves on stands
    a=[V("film","film-app"),INAPP(1,"p1-first")]+mirror("p1",line="x",each=False,look=False,start=False)[:-2]+[S("p1-up")]
    a+=[V("type","p1-t%d"%i,text=t,settle=.8,shot=True) for i,t in enumerate(["I"," found"," a voice that says it is me and then nothing"," more"])]+[V("quick","p1-both",label="See both lines",settle=1.5,shot=True),EXP("p1-there","Written by you",wait=1),V("cut","c")]
    a+=[INAPP(1,"p2-first")]+mirror("p2",line="x",each=False,look=False,start=False)[:-2]+[V("type","p2-long",text=LONG,settle=.8,shot=True),V("quick","p2-both",label="See both lines",settle=1.5,shot=True),EXP("p2-there","Written by you",wait=1)]
    a+=[INAPP(2,"p3-first"),T("s","Start",settle=1.2,shot=True),V("card","p3-c",want="right",settle=1.4,shot=True)]
    a+=[INAPP(3,"p4-first")]+[T("p4-w%d"%j,WORDS[j if j<3 else 2],settle=1.2,shot=True) for j in range(4)]+[T("p4-mean",MEAN,settle=1.2,shot=True)]
    a+=[INAPP(4,"p5-first"),T("p5-s","Start",settle=2.2,shot=True),T("p5-show","Show me",settle=1.4,shot=True),T("n","Next picture",settle=1.8),T("sh","Show me",settle=1.2),T("n","Next picture",settle=1.8),T("sh","Show me",settle=1.2),T("p5-strips","Next: Close the gaps",settle=1.2,shot=True),V("hold","p5-hold",has="Two days",type="button",secs=1.4,settle=1.2,shot=True),V("tapxy","p5-away",x=.5,y=.12,settle=1)]
    a+=[INAPP(5,"p6-first"),LQ("b","black",4,shot=True),LQ("r","red",7,shot=True),T("p6-mean",MEAN,settle=1.4,shot=True),V("insafari","back")]
    return a
P["inapp"]=[{"all":inapp()}]
P["moves2"]=[{"all":inapp()}]+P["moves2"]
def recheck():   # the faults once more, in Safari and in a web view like the app's; and quick double presses on what moves on
    a=[]
    for k,O in (("r",REOPEN),("q",INAPP)):
        a+=[O(4,k+"4"),T("s","Start",settle=2.2),V("twice",k+"-show2",label="Show me",settle=1.6,shot=True),V("twice",k+"-next2",label="Next picture",settle=1.8,shot=True),T("x","Show me",settle=1.2),T("x","Next picture",settle=1.8),T(k+"-show1","Show me",settle=1.2,shot=True),T("x","Next: Close the gaps",settle=1.2),V("hold",k+"-strip",has="Ten seconds of looking",type="button",seconds=1.6,settle=1.2,shot=True),V("tapxy",k+"-away",x=.5,y=.1,settle=1.2,shot=True)]
        a+=[O(2,k+"2"),V("twice",k+"-start2",label="Start",settle=1.4),V("card","g",want="right",settle=1.4),V("twice",k+"-n2",label="Next",settle=1.6,shot=True),V("card","g",want="right",settle=1.4),V("twice",k+"-read2",label="Read it again",settle=1.6,shot=True),V("read",k+"-r",texts=["Card","Right"])]
        a+=[O(3,k+"3"),T("w1",WORDS[0],settle=1),T("w2",WORDS[1],settle=1),S(k+"3-before")]+TURN(k+"3t",False)+[dict(ROT("portrait",k+"3-up"),shot=True)]
        a+=[O(1,k+"1")]+mirror(k+"1",line="x",each=False,look=False,start=False)[:-2]+[V("type",k+"1-type",text="Nobody home",settle=.8,shot=True),V("twice",k+"1-ret2",label="Keep it to myself",settle=1.6,shot=True)]
    return a+[V("insafari","back")]
P["recheck"]=[{"all":recheck()}]
P["inout"]=[{"all":inout()},{"all":recheck()},{"max":live(),"mini":live()}]
def edges():   # which finger does Safari take for a swipe from the edge? first on Human or Machine?, then on the lines
    a=[]; W=[dict(mode="raw",x=1),dict(mode="raw",x=4,secs=.5),dict(mode="raw",x=0,secs=.2,rest=.1),dict(mode="slow",x=0),dict(mode="slow",x=2,speed=1200,rest=0),dict(mode="raw",x=60)]
    for i,w in enumerate(W): a+=[ESSAY("e%d-0"%i),INTO(2,"e%d-in"%i),START("s"),V("edge","e%d-swipe"%i,y=.5,settle=1.8,shot=True,**w),V("expect","e%d-left"%i,has="Four experiments",wait=1,settle=0)]
    a+=[V("open","l-0",path=PAGE[0]+"#s4-5",has="Draw the line where",settle=1.5),DOWN("nudge",y1=.6,y2=.45,speed=300),INTO(5,"l-in")]
    for i,(x,sec) in enumerate(((-14,.3),(-15,.5),(-14,.2),(-15,.3))): a+=[LQ("l-d%d"%i,"black",3+i,ox=x,dx=250,secs=sec,shot=True)]
    return a+[V("expect","l-still",has="Drag the two lines",wait=1,settle=0)]
P["edges"]=[{"all":edges()}]
P["views1"]=P["edges"]+P["views1"]
P["views2"]=P["views2"]
P["rest"]=P["inout"]+P["views2"]
SW=lambda n,**k: V("edge",n,mode="raw",x=1,secs=.3,settle=1.8,shot=True,**k)
def edges2():   # the swipe that Safari takes, in the middle of each experiment and at its end; then the black line from as near the edge as its ring reaches
    a=[ESSAY("g1-0"),INTO(1,"g1-in"),START("s")]+steps1(3)+[SW("g1-swipe"),SW("g1-swipe2")]
    a+=[ESSAY("g3-0"),INTO(3,"g3-in"),T("w1",WORDS[0],settle=1),T("w2",WORDS[1],settle=1),SW("g3-swipe")]
    a+=[ESSAY("g4-0"),INTO(4,"g4-in"),T("s","Start",settle=2),T("sh","Show me",settle=1.2),T("n1","Next picture",settle=1.8),SW("g4-swipe"),V("edge","g4-fwd",mode="raw",x=1,secs=.3,settle=1.8,shot=True)]
    a+=[V("open","g5-0",path=PAGE[0]+"#s4-5",has="Draw the line where",settle=1.5),DOWN("n1",y1=.6,y2=.25,speed=500,settle=1.5),INTO(5,"g5-in")]
    for i,(x,sec) in enumerate(((-14,.3),(-18,.3),(-22,.3),(-14,.15))): a+=[LQ("g5-d%d"%i,"black",3+i,ox=x,dx=250,secs=sec,shot=True)]
    a+=[LQ("g5-red","red",7),SW("g5-swipe",y=.35)]
    return a
P["last"]=[{"all":edges2()}]
def big():   # largest system text on the small phone: can the foot of a page that is hardly taller than the window be reached?
    F=lambda n: DOWN(n,y1=.7,y2=.1,speed=2500,settle=1.2)
    a=[HOST("textsize accessibility-extra-extra-extra-large",settle=2),OPEN(3,"b3"),T("w1",WORDS[0],settle=1),F("b3-flick"),F("b3-flick2"),V("chrome","b3-bars",settle=0),V("quick","b3-w3",label=WORDS[2],nth=0,settle=1.2,shot=True)]
    a+=[OPEN(5,"b5"),LQ("b","black",4),F("b5-flick"),F("b5-flick2"),LQ("b5-red","red",7,shot=True),V("quick","b5-mean",label=MEAN,settle=1.4,shot=True)]
    return a+[OPEN(4,"b4"),T("s","Start",settle=2.2),F("b4-flick"),F("b4-flick2"),V("quick","b4-show",label="Show me",settle=1.4,shot=True),V("quick","b4-next",label="Next picture",settle=1.8,shot=True),HOST("textsize large")]
def zoom150():
    ANY=["Zoom In","plus","Increase","Zoom in","plus.magnifyingglass","IncreaseZoom","ZoomIn","textformat.size.larger","Larger"]
    a=[OPEN(1,"z-first"),V("bar","z-menu",any=["MoreMenuButton"],settle=1.5),V("bar","z-zoom",any=["Page Zoom"],settle=1.5,shot=True),V("chrome","z-bars",settle=0)]
    a+=[V("bar","z-in%d"%i,any=ANY,wait=1.5,settle=1) for i in range(3)]+[S("z-after"),V("chrome","z-bars2",settle=0),V("tapxy","z-close",x=.5,y=.2,settle=1.2),L("z-page")]
    return a+short5("z")
P["last"]=[{"se":big()+edges2(),"max":zoom150()+edges2(),"duo":edges2()}]
def aside():   # on its side: does a line move? with the raw finger and with XCTest's own; and where does each finger land (pointer check)
    a=[]
    for to in ("left","right"):
        k="a"+to[0]
        a+=[ROT(to),V("open",k+"-diag",path="duet-diag.html",has="Pointer check",settle=1)]
        a+=[V("drag",k+"-raw",x1=.3,y1=.4,x2=.6,y2=.6,secs=.4,settle=1,shot=True),V("read",k+"-raw-r",texts=["POINTER","TOUCH"]),V("open",k+"-diag2",path="duet-diag.html",has="Pointer check",settle=1),V("drag",k+"-own",x1=.3,y1=.4,x2=.6,y2=.6,plain=True,settle=1,shot=True),V("read",k+"-own-r",texts=["POINTER","TOUCH"])]
        a+=[OPEN(5,k+"5")]
        for i,(w,t) in enumerate((("black",4),("red",7),("black",2),("red",5))): a+=[LQ(k+"5-own%d"%i,w,t,plain=True,shot=True)]
        a+=[LQ(k+"5-raw","black",6,shot=True),T(k+"5-mean",MEAN,settle=1.4,shot=True)]
    return a+[ROT("portrait")]
def darkmovie(): return [HOST("appearance dark",settle=2),REOPEN(4,"dm"),WAIT(4),T("dm-start","Start",settle=2.4,shot=True),T("dm-hint","Give me a hint",settle=1.4,shot=True),T("dm-show","Show me",settle=1.4,shot=True),T("n","Next picture",settle=1.8),T("sh","Show me",settle=1.2),T("n","Next picture",settle=1.8),T("sh","Show me",settle=1.2),T("dm-strips","Next: Close the gaps",settle=1.2,shot=True),T("dm-shut","Close all the gaps",settle=2,shot=True),T("dm-mean",MEAN,settle=1.4,shot=True),HOST("appearance light")]
P["side"]=[{"se":aside()+darkmovie(),"max":aside(),"duo":aside(),"mini":aside()}]
def swipedrag():   # the lines from as near the edge as the ring reaches, with a page behind it that a swipe would open
    a=[OPEN(5,"h5"),LQ("b","black",4),LQ("r","red",7),T("m",MEAN,settle=1.4),DOWN("h5-f1",speed=1500),DOWN("h5-f2",speed=1500),DOWN("h5-f3",speed=1500),V("quick","h5-again",label="Take the experiment again",settle=1.6,shot=True)]
    for i,(x,sec) in enumerate(((-14,.3),(-15,.15),(-12,.3),(-14,.5),(-15,.3),(-10,.2))): a+=[LQ("h5-d%d"%i,"black",3+i,ox=x,dx=240,secs=sec),V("expect","h5-still%d"%i,has="Drag the two lines",wait=1)]
    return a+[S("h5-after"),SW("h5-swipe",y=.35)]
def unzoom():   # can a reader get back from the zoom?
    a=[REOPEN(4,"zz"),T("s","Start",settle=2.2),V("twice","zz-zoomed",label="Show me",settle=1.6,shot=True)]
    return a+[V("pinch","zz-pinch",scale=.4,settle=1.4,shot=True),REOPEN(4,"zy"),T("s","Start",settle=2.2),V("twice","zy-zoomed",label="Show me",settle=1.6,shot=True),V("twice","zy-back",has="Part 1 of 2",settle=1.6,shot=True)]
def zoom150b():
    a=[OPEN(1,"z-first"),V("bar","z-menu",any=["MoreMenuButton"],settle=1.5),V("bar","z-zoom",any=["Page Zoom"],settle=1.5)]
    a+=[V("tapxy","z-in%d"%i,x=.71,y=.929,settle=1) for i in range(3)]+[S("z-after"),V("chrome","z-bars2",settle=0),V("tapxy","z-close",x=.5,y=.12,settle=1.2),L("z-page")]
    return a+short5("z")
P["end"]=[{"se":swipedrag()+unzoom(),"max":zoom150b()+unzoom(),"duo":swipedrag()+unzoom()}]
def sidese():   # the small phone on its side: a scroll by hand, then the black line
    a=[]
    for to in ("left","right"):
        k="s"+to[0]; a+=[ROT(to),OPEN(5,k+"5"),DOWN(k+"-scroll",y1=.8,y2=.42,speed=300,settle=1.2)]
        a+=[LQ(k+"-black","black",4,plain=True,shot=True),LQ(k+"-red","red",7,plain=True,shot=True),LQ(k+"-black2","black",8,plain=True,shot=True),T(k+"-mean",MEAN,settle=1.4,shot=True)]
    return a+[ROT("portrait")]
P["sidese"]=[{"se":sidese()}]
def gently():
    a=[REOPEN(4,"gz"),T("s","Start",settle=2.2),V("twice","gz-zoomed",label="Show me",settle=1.6,shot=True)]
    return a+[V("pinch","gz-p1",scale=.85,settle=1.4,shot=True),V("pinch","gz-p2",scale=.85,settle=1.4,shot=True)]
P["fin"]=[{"se":swipedrag()+gently()+sidese(),"duo":swipedrag()+gently()}]
if __name__=="__main__":
    R=P[sys.argv[1]]; out=sys.argv[2]; os.makedirs(out,exist_ok=True)
    for f in os.listdir(out): os.remove(out+"/"+f)
    for i,d in enumerate(R+[{"end":[]}],1): json.dump(d,open(f"{out}/{i}.json","w"),indent=0,ensure_ascii=False)
    print([{k:len(v) for k,v in r.items()} for r in R])
