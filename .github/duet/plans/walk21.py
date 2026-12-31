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
    return [go(n+"-open",shot=True)]+[DOWN(n+"-%02d"%i,y1=st[1],y2=st[2],speed=800,hold=.15,settle=1.0,shot=True) for i in range(1,st[0])]
def flicks(k,n,go): return [go(n+"-open")]+[DOWN(n+"-%02d"%i,y1=.8,y2=.25,secs=.1,hold=0,settle=.55,shot=True,plain=False) for i in range(1,18)]
def feet(n,parts=TH,h=H3): return [CO(n+"-o",h)]+[PARK(n+"-c%d"%i,i,parts[i%len(parts)]) for i in range(9)]+[SPY(n)]
AWAY=V("open","away",path="index.html",has="Artificial Minds, home",settle=.6)
def tops(n,parts=TH): return [AWAY,CO(n+"-o",H6)]+[PARK(n+"-c%d"%i,i,parts[i%len(parts)],"top") for i in range(8,-1,-1)]+[SPY(n)]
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
FIRST="The first read told the footman"
TMENU=lambda k,n: V("tapxy",n,settle=1.3,shot=False,**dict(se=dict(x=.908,y=.0635),max=dict(x=.92,y=.0886),duo=dict(x=.745,y=.033),mini=dict(x=.88,y=.07))[k])   # by its place on the glass: the list of things gives the band a wrong place after a scroll
def doors(k,go="open"):   # into chapter four from Search and from Contents; to another page and back
    a=[]
    for r in (1,2):
        q=k+"-s%d"%r; a+=[V(go,q,path="site-map/site-map.html#search",has="Everything on Artificial Minds",settle=2.2,shot=r==1),T(q+"-field",type="field",settle=.8),V("type",q+"-t",text=("footman","second read")[r-1],settle=1.8,shot=True,list=r==1),T(q+"-to",has=FIRST,type="link",settle=1.2,shot=True),S(q+"-in",settle=1.2),SPY(q)]+[DOWN(q+"-d%d"%i,y1=.78,y2=.3,speed=800,hold=.15,settle=1.0,shot=True) for i in range(5)]+[SPY(q+"-on")]
        q=k+"-m%d"%r; a+=[V(go,q,path="site-map/site-map.html",has="Everything on Artificial Minds",settle=2),T(q+"-to",has=FIRST,type="link",settle=1.2,shot=True),S(q+"-in",settle=1.2),SPY(q)]+[DOWN(q+"-u%d"%i,y1=.3,y2=.75,speed=800,hold=.15,settle=1.0,shot=True) for i in range(4)]+[SPY(q+"-up")]
    q=k+"-b"; a+=[(CO if go=="open" else LI)(q+"-o")]+[DOWN(q+"-d%d"%i,y1=.78,y2=.3,speed=800,hold=.15,settle=1.0,shot=False) for i in range(5)]+[PULL(q),S(q+"-before"),dict(TMENU(k,q+"-menu"),shot=True),IN(q+"-to","Can Artificial Minds Feel",type="link",settle=2.4),SBACK(q+"-back",settle=2),SPY(q)]+[DOWN(q+"-e%d"%i,y1=.78,y2=.3,speed=800,hold=.15,settle=1.0,shot=i<2) for i in range(5)]+[SPY(q+"-on")]
    return a
ZP=[LI("z-o"),V("bar","z-menu",any=["MoreMenuButton","PageFormatMenuButton","Page Menu"],settle=1.6,shot=True),V("chrome","z-c1",settle=0),V("bar","z-zoom",any=["Page Zoom","Zoom","Text Size","TextSize"],settle=1.6,shot=True),V("chrome","z-c2",settle=0)]
P["three"]=[{k:ZP+doors(k) for k in("se","max","duo","mini")}]
def ones(k): return [CO(k+"-pace-o"),READ(k+"-pace",pics=True),SPY(k+"-pace"),READ(k+"-again",most=3),SPY(k+"-again")]+feet(k+"-foot")+tops(k+"-top")
P["four"]=[{k:ones(k) for k in("se","max","duo","mini")},{k:ZP+doors(k) for k in("se","max","duo","mini")}]
MID=lambda n,**k: V("middle",n,**dict(dict(settle=0,shot=True),**k))
SWIPE=lambda n: V("edge",n,settle=2.2)
def eight(k,page,has,frac,inline=None):   # the place that was left: five times the arrow, five times the swipe, twice with Safari closed in between
    q=k+"-8"+page; a=[V("live",q+"-o",path=AT[page][0],has=has,settle=2.5),V("goto",q+"-goto",part=frac,settle=1)]
    for i in range(12):
        n=q+"-%02d"%i; a+=[DOWN(n+"-on",y1=.62,y2=.45,speed=700,hold=.15,settle=1,shot=False)] if i and not inline else []
        if inline: a+=[V("spot",n+"-spot",**{"as":"l","bring":True,"settle":.8,"has":inline,"type":"link"}),MID(n+"-before"),SEQ(n+"-tap",at("#l",0),apart=True,settle=2.6)]
        else: a+=[PULL(n),MID(n+"-before"),MENU(n+"-menu",shot=False),IN(n+"-tap","Can Artificial Minds Feel",type="link",settle=2.6,shot=i==0)]
        if i>=10: a+=[V("quit","quit",settle=1.5),V("front","front",settle=3.5),SBACK(n+"-back",settle=5,shot=False)]
        else: a+=[SBACK(n+"-back",settle=2.2,shot=False)] if i%2==0 else [SWIPE(n+"-swipe")]
        a+=[MID(n+"-after")]
    return a
AT.update({"still":("stillpoint/collection.html","")})
P["eight"]=[{k:SKIP+eight(k,"talk","Artificial Minds, home",.84,"Folding a Protein, Folding a Shirt") for k in("se","max")},{k:eight(k,"still","Artificial Minds, home",.66) for k in("se","max")},{k:eight(k,"canon","Artificial Minds, home",.66) for k in("se","max")}]
def duo21():
    a=OPENDUO+feet("do-foot")+tops("do-top")+[CO("do-t-o")]
    for c in range(4): a+=[ACT("do-t-c%d"%c,c,("left","right")[c%2],.1),SPY("do-t-c%d"%c),ROT("portrait","do-t-c%d-up"%c)]
    a+=[ROT("left")]+[CO("do-s-o")]+[PARK("do-s-c%d"%i,i,TH[i%3]) for i in range(5)]+[SPY("do-s"),ROT("portrait"),CO("do-f-o")]
    for c in range(4): a+=[ACT("do-f-c%d"%c,c,"portrait",.3,settle=0,shot=False),V("duo","do-f%d"%c,degrees=0 if c%2==0 else 180,settle=1.6,shot=True),SPY("do-f-c%d"%c)]
    return a+[V("duo","fold",degrees=0,settle=2)]+turned("duo")[:20]
def calm21(k):
    a=[MO("reduced"),CO(k+"-r-o"),READ(k+"-r",step=.6,pause=.7,pics=True),SPY(k+"-r"),MO("full"),SPY(k+"-r-full"),CO(k+"-q-o"),PARK(k+"-q-c0",0,.6)]
    a+=[ACT(k+"-q-c1",1,"portrait",.15,settle=0,shot=False),MO("reduced"),S(k+"-q-c1-cut"),SPY(k+"-q-c1"),PARK(k+"-q-c2",2,.6),PARK(k+"-q-c3",3,1/3),SPY(k+"-q-c3"),MO("full"),S(k+"-q-c3-full"),PARK(k+"-q-c4",4,.6),SPY(k+"-q-c4")]
    return a
P["five"]=[dict({k:(turned(k)[:20] if k!="se" else turned(k)[:40])+away(k)+side(k) for k in("se","max","mini")},duo=duo21()),{k:calm21(k) for k in("se","max","duo","mini")}]
def slow(n,go=LI): return [go(n+"-o",settle=2.5)]+[DOWN(n+"-%d"%i,y1=.78,y2=.42,speed=600,hold=.2,settle=1.8) for i in range(6)]
P["six"]=[dict({k:tops(k+"-top")+(turned(k)[:20] if k!="se" else turned(k)[:40]) for k in("se","max","mini")},duo=tops("duo-top")+duo21()),{k:away(k)+side(k) for k in("se","max","mini")},{k:calm21(k)+doors(k) for k in("se","max","duo","mini")},{k:ZP for k in("se","max","mini")}]
SW=lambda n: V("edge",n,mode="raw",x=1,secs=.3,settle=2.4)
CARDS4=("Artificial Minds and the Law","Can Artificial Minds Feel","A Likely Story")
def nine(k,page,frac,inline=None,go="live"):   # five times the swipe; then through three articles and back again, twice
    q=k+"-9"+page; a=[V(go,q+"-o",path=AT[page][0],has="Artificial Minds, home",settle=2.5),V("goto",q+"-goto",part=frac,settle=1)]
    LEAVE=lambda n: ([T(n+"-tap",has=inline,type="link",settle=2.6)] if inline else [TMENU(k,n+"-menu"),IN(n+"-tap","Can Artificial Minds Feel",type="link",settle=2.6,shot=False)])
    if inline: a+=[V("spot",q+"-spot",**{"as":"l","bring":True,"settle":.8,"has":inline,"type":"link"})]
    else: a+=[PULL(q)]
    if go=="live":
        for i in range(5): n=q+"-s%d"%i; a+=[MID(n+"-before")]+LEAVE(n)+[S(n+"-there",settle=0),SW(n+"-swipe"),MID(n+"-after")]
        for i in range(0 if inline else 5): n=q+"-a%d"%i; a+=[MID(n+"-before")]+LEAVE(n)+[S(n+"-there",settle=0),SBACK(n+"-back",settle=2.2,shot=False),MID(n+"-after")]
    for i in range(2 if go!="live" else 1):
        n=q+"-c%d"%i; a+=[MID(n+"-before")]+LEAVE(n)
        for j,c in enumerate(CARDS4): a+=[DOWN(n+"-r%d"%j,y1=.75,y2=.35,speed=900,settle=1.4,shot=False),PULL(n+"-p%d"%j),TMENU(k,n+"-m%d"%j),IN(n+"-to%d"%j,c,type="link",settle=2.6,shot=False)]
        for j in range(4): a+=[SBACK(n+"-b%d"%j,settle=2.6,shot=False)]
        a+=[MID(n+"-after")]+([SPY(n)] if go!="live" else [])
    return a
P["nine"]=[{k:nine(k,"still",.66)+nine(k,"canon",.66) for k in("se","max")},{k:nine(k,"talk",.87,"Folding a Protein, Folding a Shirt") for k in("se","max")},{k:nine(k,"talk",.66,go="open")+nine(k,"still",.66,go="open")+nine(k,"canon",.66,go="open") for k in("se","max")}]
P["film"]=[{"se":SKIP+[FILM("film-one")]+slow("f1")+slow("f2")+[CUT,CO("f3-o"),FILM("film-two"),PARK("f3-c0",0,.9),PARK("f3-c1",1,.9),PARK("f3-c5",5,.9),CUT,SPY("f3")]}]
def turned2(k,afs=(.24,.45),up=True):   # every card a fresh page's own, turned with its movement under way
    a=[]
    for r,af in enumerate(afs):
        a+=[CO(k+"-v%d-o"%r)]
        for c in range(9): n=k+"-v%d-c%d"%(r,c); a+=[ACT(n,c,("left","right")[(c+r)%2],af,settle=1.4),ROT("portrait",n+"-up")]
        a+=[SPY(k+"-v%d"%r)]
    return a
def duo22():
    a=OPENDUO+feet("do-foot")+tops("do-top")+turned2("do",(.05,))+[CO("do-g-o")]
    for c in range(6): n="do-g-c%d"%c; a+=[ACT(n,c,"portrait",.05,settle=0,shot=False),V("duo",n+"-fold",degrees=0 if c%2==0 else 180,settle=1.6,shot=True)]
    return a+[SPY("do-g"),V("duo","fold",degrees=0,settle=2)]+turned2("duo",(.3,))
P["seven"]=[{"se":turned2("se")+away("se"),"max":turned2("max")+away("max"),"mini":turned2("mini")+away("mini"),"duo":duo22()[:44]},{k:calm21(k)+doors(k) for k in("se","max","duo","mini")},{"se":ZP+side("se"),"max":ZP+side("max"),"mini":ZP+side("mini"),"duo":OPENDUO+[CO("do-g-o")]+duo22()[45:]}]
def ten(k,page,frac):   # point 8 again: the band is brought back before every tap on the Menu
    q=k+"-t"+page; a=[V("live",q+"-o",path=AT[page][0],has="Artificial Minds, home",settle=2.5),V("goto",q+"-goto",part=frac,settle=1)]
    for i in range(10):
        n=q+"-%s%d"%("s" if i<5 else "a",i%5); a+=[PULL(n),MID(n+"-before"),TMENU(k,n+"-menu"),IN(n+"-tap","Can Artificial Minds Feel",type="link",settle=2.6,shot=False),S(n+"-there",settle=0),(SW(n+"-swipe") if i<5 else SBACK(n+"-back",settle=2.2,shot=False)),MID(n+"-after")]
        if i%3==2: a+=[DOWN(n+"-on",y1=.7,y2=.4,speed=700,hold=.15,settle=1,shot=False)]
    for i in range(2):
        n=q+"-c%d"%i; a+=[PULL(n),MID(n+"-before"),TMENU(k,n+"-menu"),IN(n+"-tap","Can Artificial Minds Feel",type="link",settle=2.6,shot=False)]
        for j,c in enumerate(CARDS4[:2]): a+=[DOWN(n+"-r%d"%j,y1=.75,y2=.35,speed=900,settle=1.4,shot=False),PULL(n+"-p%d"%j),TMENU(k,n+"-m%d"%j),IN(n+"-to%d"%j,c,type="link",settle=2.6,shot=True)]
        for j in range(3): a+=[SBACK(n+"-b%d"%j,settle=2.6,shot=False)]
        a+=[MID(n+"-after")]
    return a
def leave2(k):   # Safari put away by the machine, not by the finger, as soon as a card begins; six cards, the last twice at rest
    a=[V("app","warm",settle=1.5),V("front","warm-front",settle=1),CO(k+"-w-o")]
    for c in range(7): n=k+"-w-c%d"%c; a+=[V("host",n+"-arm",ask="away onplay",settle=0),PARK(n,c,.45,shot=False,settle=1.6),V("front",n+"-front",settle=0),S(n+"-back",settle=.3),S(n+"-later",settle=1.2),SPY(n)]
    return a
P["ten"]=[{k:leave2(k)+SKIP+ten(k,"still",.66) for k in("se","max")},{k:ten(k,"canon",.66) for k in("se","max")}]
P["nine"][1]["se"]=P["film"][0]["se"]+P["nine"][1]["se"]   # the film comes first in that round
if __name__=="__main__":
    R=P[sys.argv[1]]; out=sys.argv[2]; os.makedirs(out,exist_ok=True)
    for f in os.listdir(out): os.remove(out+"/"+f)
    for i,d in enumerate(R+([{"end":[]}] if os.environ.get("END") else []),1): json.dump(d,open(f"{out}/{i}.json","w"),indent=0,ensure_ascii=False)
    print([{k:len(v) for k,v in r.items()} for r in R])
