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
if __name__=="__main__":
    R=P[sys.argv[1]]; out=sys.argv[2]; os.makedirs(out,exist_ok=True)
    for f in os.listdir(out): os.remove(out+"/"+f)
    for i,d in enumerate(R+[{"end":[]}],1): json.dump(d,open(f"{out}/{i}.json","w"),indent=0,ensure_ascii=False)
    print([{k:len(v) for k,v in r.items()} for r in R])
