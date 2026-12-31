"""Brief 21: the nine cards of Who Killed Aldous Finch? python3 walk21.py PLAN OUTDIR. Stands on walk19.py. "open" is the public copy with spy.js, "live" the live site."""
import json,sys,os
exec(open(os.path.dirname(os.path.abspath(__file__))+"/walk19.py").read().split("\nif __name__==")[0])
P={}
FI="A-Salon-of-Witnesses/who-killed-aldous-finch.html"
H3,H4,H5,H6="veritys-rule-read-the-room-before-you-write-then-say-nothing-more","the-first-read-told-the-footman-what-to-look-for-the-second-read-found-it","the-last-witness-to-sit-down-was-the-only-one-who-had-read-everything","the-story-was-a-transformer-acted-out-in-a-country-house"
CO=lambda n,h=H3,**k: V("open",n,path=FI+("#"+h if h else ""),has="Artificial Minds, home",**dict(dict(settle=2.2),**k))
LI=lambda n,h=H3,**k: V("live",n,path=FI+("#"+h if h else ""),has="Artificial Minds, home",**dict(dict(settle=2.2),**k))
SPY=lambda n: V("spy",n,settle=0)
READ=lambda n,**k: V("readon",n,**dict(dict(settle=.8),**k))
PARK=lambda n,c,p,e="foot",**k: V("park",n,card=c,part=round(p,3),edge=e,**dict(dict(settle=.9,shot=True),**k))
TH=(1/3,1/2,2/3)
def pace(k,n,go):   # by the finger, on the live site: reads on, a picture at each stop
    st=dict(se=(26,.78,.3),max=(24,.76,.28),duo=(26,.76,.3),mini=(22,.78,.3))[k]
    return [go(n+"-open",shot=True)]+[DOWN(n+"-%02d"%i,y1=st[1],y2=st[2],secs=.45,hold=.12,settle=1.1,shot=True,plain=False) for i in range(1,st[0])]
def flicks(k,n,go): return [go(n+"-open")]+[DOWN(n+"-%02d"%i,y1=.8,y2=.25,secs=.1,hold=0,settle=.55,shot=True,plain=False) for i in range(1,18)]
def feet(n,parts=TH,h=H3): return [CO(n+"-o",h)]+[PARK(n+"-c%d"%i,i,parts[i%len(parts)]) for i in range(9)]+[SPY(n)]
def tops(n,parts=TH): return [CO(n+"-o",H6)]+[PARK(n+"-c%d"%i,i,parts[i%len(parts)],"top") for i in range(8,-1,-1)]+[SPY(n)]
def one(k):
    a=[CO(k+"-first"),SPY(k+"-first"),V("where","w")]
    a+=[CO(k+"-pace-o"),FILM("film-pace"),READ(k+"-pace",pics=True),CUT,SPY(k+"-pace"),READ(k+"-again",most=3),SPY(k+"-again")]
    a+=[CO(k+"-fast-o"),READ(k+"-fast",step=.6,secs=.1,hold=0,pause=.35,pics=True),SPY(k+"-fast")]
    return a+feet(k+"-foot")+tops(k+"-top")
def livewalk(k):
    return SKIP+[LI(k+"-l0"),FILM("film-live")]+pace(k,k+"-live",LI)+[CUT]+flicks(k,k+"-quick",LI)
P["one"]=[{k:one(k) for k in("se","max","duo","mini")},{k:livewalk(k) for k in("se","max","duo","mini")}]
def side(k,r="left"): return [ROT(r)]+feet(k+"-sfoot")+tops(k+"-stop")+[ROT("portrait")]
ACT=lambda n,c,act,after,**k: V("park",n,card=c,part=.5,act=act,after=after,**dict(dict(settle=1.8,shot=True),**k))
def turned(k):
    a=[]
    for r,af in enumerate((.18,.3,.45)):
        a+=[CO(k+"-t%d-o"%r)]
        for c in range(9): a+=[ACT(k+"-t%d-c%d"%(r,c),c,("left","right")[(c+r)%2],af),SPY(k+"-t%d-c%d"%(r,c)),ROT("portrait",k+"-t%d-c%d-up"%(r,c))]
    return a
def away(k):
    a=[CO(k+"-a-o")]
    for c,(act,af) in enumerate((("home",.25),("home",.4),("app",.3),("home",.6),("app",.5),("home",.3),("home",.35),("app",.4),("home",.5))): a+=[ACT(k+"-a-c%d"%c,c,act,af,shot=False),V("front","front",settle=0),S(k+"-a-c%d-back"%c,settle=.2),S(k+"-a-c%d-later"%c,settle=1),SPY(k+"-a-c%d"%c)]
    return a
P["two"]=[{k:(turned(k)[:20] if k!="se" else turned(k))+away(k)+side(k) for k in("se","max","mini")}]
if __name__=="__main__":
    R=P[sys.argv[1]]; out=sys.argv[2]; os.makedirs(out,exist_ok=True)
    for f in os.listdir(out): os.remove(out+"/"+f)
    for i,d in enumerate(R+([{"end":[]}] if os.environ.get("END") else []),1): json.dump(d,open(f"{out}/{i}.json","w"),indent=0,ensure_ascii=False)
    print([{k:len(v) for k,v in r.items()} for r in R])
