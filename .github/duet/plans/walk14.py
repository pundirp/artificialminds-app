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
def all5(p,k=(5,4,4,5,5)): return mirror(p+"1")+downs(p+"1e",k[0])+cards(p+"2")+downs(p+"2e",k[1])+grammar(p+"3")+downs(p+"3e",k[2])+movie(p+"4")+downs(p+"4e",k[3])+light(p+"5")+downs(p+"5e",k[4])
P["first"]=[{"all":[V("open","a-open",path=PAGE[1],has=HEAD[1],settle=3,shot=True,list=True),V("chrome","a-bars"),V("words","a-words")]+all5("u")}]
if __name__=="__main__":
    R=P[sys.argv[1]]; out=sys.argv[2]; os.makedirs(out,exist_ok=True)
    for f in os.listdir(out): os.remove(out+"/"+f)
    for i,d in enumerate(R+[{"end":[]}],1): json.dump(d,open(f"{out}/{i}.json","w"),indent=0,ensure_ascii=False)
    print([{k:len(v) for k,v in r.items()} for r in R])
