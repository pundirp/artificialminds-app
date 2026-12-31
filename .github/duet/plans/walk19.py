"""Brief 19: the marker of Still Point and the buttons, live, by finger. python3 walk19.py PLAN OUTDIR. Stands on walk17.py."""
import json,sys,os,re
exec(open(os.path.dirname(os.path.abspath(__file__))+"/walk17.py").read().split("\nif __name__==")[0])
P={}
_G=json.load(open(os.path.dirname(os.path.abspath(__file__))+"/gallery19.json")); IDS=[g[0] for g in _G]; TITLES=[g[1] for g in _G]
KNOW=V("titles","titles",all=TITLES,settle=0)
SP=lambda n,k=50: V("live",n,path="stillpoint/collection.html#"+IDS[k-1],has="Where you are in the collection",settle=1.6)
GR=lambda n,**k: V("grip",n,**dict(dict(settle=0),**k))
def ten(p,big=False):   # ten drags, four of them past an end
    u=70 if not big else 110
    a=[SP(p+"-open"),V("marker",p+"-m",shot=True)]
    a+=[GR(p+"-few-slow",to=57,secs=1.2,hold=.6,mid=True,shot=True),GR(p+"-few-fast",to=44,secs=.1),GR(p+"-whole",to=99,secs=.9),GR(p+"-past-left",past=-60,secs=.5,hold=.4,mid=True,shot=True)]
    a+=[GR(p+"-outer-edge",ox=-20,to=40,secs=.5),GR(p+"-over-picture",to=62,dy=-230,secs=.7,hold=.5,mid=True,shot=True),GR(p+"-beside",ox=34,dx=-u,secs=.5),GR(p+"-edge",ox=16,oy=6,to=80,secs=.4)]
    a+=[GR(p+"-past-right",past=60,secs=.25,shot=True),GR(p+"-past-right-again",ox=6,past=80,secs=.4),GR(p+"-zigzag",dx=-120,via=[[-60,0],[30,-40],[-150,-20]],secs=1.4,shot=True),GR(p+"-press",dx=0,secs=.05)]
    return a
def turned(p): return [SP(p+"-t-open"),GR(p+"-t-left",dx=60,turn="left",settle=.5,shot=True),V("marker",p+"-t-m1"),GR(p+"-t-then",to=30,secs=.5,shot=True),GR(p+"-t-up",dx=60,turn="portrait",settle=.5,shot=True),V("marker",p+"-t-m2"),GR(p+"-t-then2",to=70,secs=.5,shot=True)]
def still(k):
    if k=="mini": return [KNOW]+ten("mu")+[ROT("left")]+ten("ms",True)+[ROT("portrait")]+turned("m")
    if k=="duo": return [KNOW]+ten("dc")+turned("dc")+OPENDUO+ten("do",True)+turned("do")+[V("duo","fold",degrees=0,settle=2)]
    return [KNOW]+ten(k)+turned(k)
P["mark"]=[{k:SKIP+still(k) for k in("se","max","duo","mini")}]

def once(p): return [SP(p+"-t-open"),GR(p+"-t-left",dx=60,turn="left",settle=.5,shot=True),V("marker",p+"-t-m1"),GR(p+"-t-then",to=30,secs=.6,shot=True),ROT("portrait"),V("marker",p+"-t-m2",shot=True)]
P["mark2"]=[{"se":[KNOW]+SKIP+ten("s2")+once("s2")+[ROT("left")]+ten("s3")[:-2],"max":[KNOW]+SKIP+ten("x2")+once("x2")+[ROT("right")]+ten("x3")[:-2],"duo":[KNOW]+SKIP+OPENDUO+ten("do",True)[:-2]+[V("marker","do-m2",shot=True),ROT("left")]+ten("dl",True)[:-2]+[ROT("portrait"),V("duo","fold",degrees=0,settle=2.5)]+ten("d2"),"mini":[KNOW]+SKIP+[ROT("left")]+ten("ms",True)[:-2]+[ROT("portrait")]+once("m2")}]
# ---- job 5: a second tap, a finger that rests ----
LO=lambda i,n="re": V("live",n,path=PAGE[i],has=HEAD[i],settle=1.4)
TWO=lambda n,l,g,**k: SEQ(n,at(l,0),at(l,g),apart=True,**dict(dict(settle=1.6,shot=True),**k))
WHAT=lambda n: C(n+"-c",shot=False)
GAP5=(.3,.36,.42,.5,.55,.6,.66,.72,.8,.9)
def next5():
    a=[]
    for i,g in enumerate(GAP5): a+=[LO(4),T("s","Start",settle=1.9),T("x","Show me",settle=1.3),TWO("n-next%d"%round(g*100),"Next picture",g,shot=i in(0,3,6,9),settle=.35),WHAT("n-next%d"%round(g*100)),V("wait","w",seconds=1.2),V("count","n-next%d-later"%round(g*100),settle=0,shot=i in(0,9))]
    for i,g in enumerate(GAP5): a+=[LO(4),T("s","Start",settle=1.9),TWO("n-show%d"%round(g*100),"Show me",g,shot=i in(0,3,6,9),settle=.35),WHAT("n-show%d"%round(g*100)),V("wait","w",seconds=1.2),V("count","n-show%d-later"%round(g*100),settle=0,shot=i in(0,9))]
    a+=[LO(4),FILM("film-next"),T("s","Start",settle=1.9),T("x","Show me",settle=1.6),T("n","Next picture",settle=2.2),T("x","Show me",settle=1.6),T("n","Next picture",settle=2.2),T("x","Show me",settle=1.6),T("n",GAPS,settle=1.6),CUT]
    return a
def mirror5():   # at an own pace, then fast: is an honest press lost?
    a=[LO(1),FILM("film-mirror"),T("s","Start",settle=1.2)]+[x for i,q in enumerate(A1,1) for x in (T("m-own%d"%i,q,settle=1.6),WHAT("m-own%d"%i))]+[CUT,T("m-f",type="field",settle=1),V("type","m-t",text="I found only words",settle=.4),T("m-both","See both lines",settle=1.3,shot=True)]
    for t in (1.5,1.1,.9,.75):    # each answer a finger of its own, so many seconds after the one before
        n="m-fast%d"%round(t*100); a+=[LO(1),T("s","Start",settle=1.2),SEQ(n,*[at(q,i*t) for i,q in enumerate(A1)],apart=True,settle=1.6,shot=True),WHAT(n)]
    for t in (.3,.45,.6,.7,.8): n="m-same%d"%round(t*100); a+=[LO(1),T("s","Start",settle=1.2),T("x",A1[0],settle=1.4),TWO(n,A1[1],t),WHAT(n)]
    return a
P["tap"]=[{k:SKIP+next5()+mirror5() for k in("se","duo","mini")}]
CARDS={"law":("artificial-minds-and-the-law/artificial-minds-and-the-law.html","Artificial Minds, home"),"story":("did-ai-write-this/a-likely-story.html","Artificial Minds, home"),"talk":("artificial-mind-of-your-own/a-talking-machine-of-your-own.html","Artificial Minds, home"),"finch":("A-Salon-of-Witnesses/who-killed-aldous-finch.html","Artificial Minds, home"),"canon":("AI-future-canon/ai-future-canon.html","Artificial Minds, home")}
AT.update(CARDS)
END=lambda k: V("live","end-"+k,path=AT[k][0]+"#am-next",has=AT[k][1],settle=2)
PG=lambda k,h,n: V("live",n,path=AT[k][0]+"#"+h,has=AT[k][1],settle=2.2)
def more5():
    a=[]; SPM=V("spot","spot-more",**{"as":"more","label":"Load more","type":"button","settle":0})
    for g in (.3,.4,.5,.6,.7,.8,1.0,1.2,1.4): n="l-menu%d"%round(g*100); a+=[GO("law"),MENU(n+"-o",shot=False),dict(SPM,zone="Site"),SEQ(n,at("#more",0),at("#more",g),apart=True,settle=2.4,shot=g in(.3,.7,1.2)),V("url",n+"-u")]
    for g in (.3,.4,.5,.6,.7,.8,1.0,1.2,1.4): n="l-end%d"%round(g*100); a+=[PG("law","cr-h",n+"-p"),dict(SPM,shot=g==.3),SEQ(n,at("#more",0),at("#more",g),apart=True,settle=2.4,shot=g in(.3,.7,1.2)),V("url",n+"-u")]
    return a
HOLD=lambda n,l=None,**k: V("hold",n,**dict(dict(seconds=1.1,settle=.5,shot=True),**(dict(label=l) if l else {}),**k))
def hold5():
    a=[GO("law"),MENU("h-o",shot=False),HOLD("h-menu-exp","Experiments",type="button",zone="Site"),HOLD("h-menu-more","Load more",type="button",zone="Site"),S("h-menu-after",settle=1)]
    a+=[PG("law","cr-h","h-p1"),V("list","h-l1",settle=0),HOLD("h-end-more","Load more",type="button"),HOLD("h-share",has="Share this article",nth=1),HOLD("h-share0",has="Share this article"),S("h-share-after",settle=1)]
    a+=[PG("law","appendix","h-p2"),V("list","h-l2",settle=0),HOLD("h-sources",has="Sources",type="button"),S("h-sources-after",settle=1)]
    a+=[PG("law","fig-map","h-p3"),V("list","h-l3",settle=0,shot=True),HOLD("h-map",has="California",settle=.5),HOLD("h-map2",label="Texas",settle=.5),S("h-map-after",settle=1)]
    a+=[PG("story","humanizers","h-p4"),V("list","h-l4",settle=0,shot=True),HOLD("h-humanize",has="Humanize",type="button"),S("h-humanize-after",settle=1.5)]
    a+=[PG("feel","experiments","h-p5"),DOWN("h-d",y1=.7,y2=.4),V("list","h-l5",settle=0),V("holdwords","h-words",seconds=1.1,settle=.6,shot=True)]
    return a
def fast5():   # the six answers at places kept from a slow round, then one after another with the same time between them
    a=[LO(1),T("s","Start",settle=1.4)]+[x for i,q in enumerate(A1) for x in (V("spot","sp%d"%i,**{"as":"q%d"%i,"label":q,"type":"button","settle":0}),T("x",q,settle=1.7))]
    for t in (1.6,1.3,1.15,1.0,.9,.8): n="f-%d"%round(t*100); a+=[LO(1),T("s","Start",settle=1.5),SEQ(n,*[at("#q%d"%i,i*t) for i in range(6)],apart=True,settle=1.8,shot=True),WHAT(n)]
    for t in (.85,.9,.95,1.0,1.05,1.1): n="f-same%d"%round(t*100); a+=[LO(1),T("s","Start",settle=1.2),T("x",A1[0],settle=1.4),TWO(n,A1[1],t,shot=False),WHAT(n)]
    return a
P["rest"]=[{k:SKIP+fast5()+more5()+hold5() for k in("se","duo","mini")}]

def fast6():
    a=[LO(1),T("s","Start",settle=1.4)]+[x for i,q in enumerate(A1) for x in (V("spot","sp%d"%i,**{"as":"q%d"%i,"label":q,"settle":0}),T("x",q,settle=1.7))]
    for t in (1.6,1.4,1.3,1.2,1.1,1.0,.9,.8): n="f-%d"%round(t*100); a+=[LO(1),T("s","Start",settle=1.5),SEQ(n,*[at("#q%d"%i,i*t) for i in range(6)],apart=True,settle=1.8,shot=t in(1.3,1.0)),WHAT(n)]
    return a
HOME=lambda: V("live","home",path="index.html",has="Artificial Minds, home",settle=.8)
SPOT=lambda l,k,**z: V("spot","spot-"+k,**dict({"as":k,"bring":True,"settle":0},**(dict(label=l) if l else {}),**z))
def more6(k):   # the finger comes down twice on the same place; at the end of an article on a tablet that place lies between two cards, so a little beside it
    a=[]; ox={} if k!="mini" else dict(ox=-60)
    for g in (.3,.4,.5,.6,.7,.8,.9,1.0,1.1,1.2): n="l-menu%d"%round(g*100); a+=[HOME(),GO("law"),MENU(n+"-o",shot=False),SPOT("Load more","more",type="button",zone="Site"),SEQ(n,at("#more",0),at("#more",g),apart=True,settle=2,shot=g in(.3,.7,1.2)),V("url",n+"-u"),WHAT(n)]
    for g in (.3,.4,.5,.6,.7,.8,.9,1.0,1.1,1.2): n="l-end%d"%round(g*100); a+=[HOME(),PG("law","cr-h",n+"-p"),SPOT("Load more","more",type="button"),SEQ(n,at("#more",0,**({} if k!="mini" else dict(ox=-40))),at("#more",g,**ox),apart=True,settle=2,shot=g in(.3,.7,1.2)),V("url",n+"-u"),WHAT(n)]
    return a
def hold6():
    a=[]
    for r in (1,2,3):
        q="h%d-"%r
        a+=[HOME(),GO("law"),HOLD(q+"bar-share",has="Share this article"),HOLD(q+"bar-search",has="Search the site"),HOME(),GO("law"),MENU(q+"o",shot=False),SPOT("Experiments","e",type="button",zone="Site"),HOLD(q+"menu-exp","Experiments",type="button",zone="Site"),SPOT("Load more","m",type="button",zone="Site"),HOLD(q+"menu-more","Load more",type="button",zone="Site")]
        a+=[HOME(),PG("law","cr-h",q+"p1"),SPOT("Load more","m",type="button"),HOLD(q+"end-more","Load more",type="button")]
        a+=[HOME(),PG("law","am-next",q+"p2"),V("list",q+"l",settle=0),SPOT(None,"s",has="Share this article",nth=1),HOLD(q+"end-share",has="Share this article",nth=1)]
        a+=[HOME(),PG("law","appendix",q+"p3"),SPOT(None,"b",has="Sources",type="button"),HOLD(q+"sources",has="Sources",type="button")]
        a+=[HOME(),PG("law","fig-map",q+"p4"),HOLD(q+"map",label=("Texas","Montana","Colorado")[r-1]),S(q+"map-after",settle=.6)]
        a+=[HOME(),PG("story","humanizers",q+"p5"),SPOT(None,"z",has="Humanize Passage A",type="button"),HOLD(q+"humanize",has="Humanize Passage A",type="button")]
        a+=[HOME(),PG("feel","experiments",q+"p6"),DOWN(q+"d",y1=.7,y2=.3),V("wait","w",seconds=.8),V("holdwords",q+"words",seconds=1.1,settle=.6,shot=True)]
    return a
P["rest2"]=[{k:SKIP+fast6()+more6(k)+hold6() for k in("se","duo","mini")}]

def four():   # The Stitched Movie to its last screen, and Back in its second part
    a=[LO(4),T("s","Start",settle=1.9)]
    for i in range(3): a+=[T("4-show%d"%i,"Show me",wait=4,settle=1.4),T("4-n%d"%i,"Next picture" if i<2 else GAPS0,settle=1.8,shot=i==2,list=i==2)]
    a+=[T("4-back","Back",settle=1.5,shot=True),WHAT("4-back"),T("4-show","Show me",wait=4,settle=1.4,shot=True),T("4-again",GAPS0,wait=4,settle=1.8,shot=True),T("4-gaps","Close all the gaps",wait=4,settle=1.6,shot=True,list=True),T("4-m",MEAN,wait=4,settle=1.6,shot=True),SBACK("4-sback"),WHAT("4-sb")]
    return a
def jump():   # two quick taps on a link that jumps down the page, and on Humanize
    a=[]
    for l in ("Fiction","Nonfiction"):
        for g in (.2,.35,.5): n="j-%s%d"%(l[:3].lower(),round(g*100)); a+=[HOME(),GO("canon"),V("spot","spot-l",**{"as":"l","label":l,"type":"link","bring":True,"settle":0}),SEQ(n,at("#l",0),at("#l",g),apart=True,settle=1.6,shot=True),V("url",n+"-u"),WHAT(n)]
    for g in (.2,.35,.5): n="j-hum%d"%round(g*100); a+=[HOME(),PG("story","humanizers",n+"-p"),V("spot","spot-z",**{"as":"z","has":"Humanize Passage A","type":"button","bring":True,"settle":0}),SEQ(n,at("#z",0),at("#z",g),apart=True,settle=1.8,shot=True)]
    return a
GAPS0="Go to part 2"
P["last"]=[{k:SKIP+four()+jump() for k in("se","duo","mini")}]
def hold7(k):   # each from a page of its own that never had its menu open
    a=[]; n=[0]
    def new(key,h,q): return V("live",q+"-p",path=AT[key][0]+"#"+h,has=AT[key][1],settle=2.2)
    for r,oy in enumerate((0,-12,10,0,-12,0),1): q="h7-hum%d"%r; a+=[HOME(),new("story","humanizers",q),V("spot","spot-z",**{"as":"z","has":"Humanize Passage A","type":"button","bring":True,"settle":.6}),S(q+"-before",settle=.6),HOLD(q,has="Humanize Passage A",type="button",oy=oy),]
    for r,key in enumerate(("law","story","canon"),1):
        q="h7-%s"%key
        a+=[HOME(),new(key,"cr-h",q),SPOT("Load more","m",type="button"),HOLD(q+"-more","Load more",type="button")]
        a+=[HOME(),new(key,"am-next",q),SPOT(None,"s",has="Share this article",nth=1),V("list",q+"-l",settle=0),HOLD(q+"-share",has="Share this article",nth=1)]
        a+=[HOME(),new(key,"appendix" if key=="law" else "am-next",q),SPOT(None,"b",has="Sources",type="button"),HOLD(q+"-sources",has="Sources",type="button")]
        a+=[HOME(),new("law","fig-map",q),HOLD(q+"-map",label=("Texas","Montana","Colorado")[r-1]),HOME(),new("law","fig-map",q),HOLD(q+"-tile",has="Idaho",type="button")]
        a+=[HOME(),new("feel","experiments",q),DOWN(q+"-d",y1=.75,y2=.3),DOWN(q+"-d2",y1=.6,y2=.45),V("wait","w",seconds=.8),V("holdwords",q+"-words",seconds=1.1,settle=.6,shot=True)]
    for g in (.3,.4,.5,.6,.7,.9,1.0,1.1): q="l7-menu%d"%round(g*100); a+=[HOME(),GO("law"),MENU(q+"-o",shot=False),SPOT("Load more","more",type="button",zone="Site"),SEQ(q,at("#more",0),at("#more",g,ox=-60 if k!="mini" else 0),apart=True,settle=2,shot=g in(.3,.7,1.1)),V("url",q+"-u"),WHAT(q)]
    return a
P["hold7"]=[{k:SKIP+hold7(k) for k in("se","duo","mini")}]
def hold8(k):
    a=[]; new=lambda key,h,q: V("live",q+"-p",path=AT[key][0]+"#"+h,has=AT[key][1],settle=2.2)
    for r,key in enumerate(("law","story","canon"),1):
        q="h8-"+key
        if k=="se":
            a+=[HOME(),new(key,"am-next",q),DOWN(q+"-d",y1=.75,y2=.1),DOWN(q+"-d2",y1=.75,y2=.1),V("wait","w",seconds=1),V("list",q+"-l",settle=0),S(q+"-share-before",settle=.2),HOLD(q+"-share",has="Share this article",nth=1)]
            a+=[HOME(),new(key,"cr-h",q),SPOT("Load more","m",type="button"),S(q+"-more-before",settle=.3),HOLD(q+"-more","Load more",type="button",oy=-14)]
        else:
            for oy in (-28,-20): a+=[HOME(),new(key,"cr-h",q),SPOT("Load more","m",type="button"),S(q+"-more%d-before"%-oy,settle=.3),HOLD(q+"-more%d"%-oy,"Load more",type="button",oy=oy)]
    a+=[HOME(),new("law","appendix","h8-src"),S("h8-src-before",settle=.3),HOLD("h8-src",has="Sources",type="button")]
    return a
P["hold8"]=[{k:SKIP+hold8(k) for k in("se","duo")}]
# ---- job 3: the five from Start to the end, Back from each screen, no grey button ----
def full(p):
    BK=lambda n: [T(n+"-back","Back",settle=1.4,shot=True),WHAT(n+"-back")]
    a=[dict(LO(1,p+"1"),shot=True,list=True),T("s","Start",settle=1.2,shot=True,list=True)]
    for i,q in enumerate(A1,1):
        a+=[T(p+"1-a%d"%i,q,settle=1.7,shot=True,list=True)]+(BK(p+"1-%d"%i)+[T(p+"1-b%d"%i,q,settle=1.7),WHAT(p+"1-b%d"%i)])
    a+=[T(p+"1-f",type="field",settle=1.2,shot=True),V("type",p+"1-t",text="I found only words",settle=.4),T(p+"1-both","See both lines",settle=1.4,shot=True,list=True),SBACK(p+"1-sback"),WHAT(p+"1-sb")]
    a+=[dict(LO(2,p+"2"),shot=True,list=True),T("s","Start",settle=1.3,shot=True,list=True)]
    for i in range(1,9): a+=[G("right" if i%3 else "wrong",p+"2-g%d"%i,shot=True,list=i in(1,2)),T(p+"2-n%d"%i,"Next" if i<8 else "See results",settle=1.3,shot=True,list=i in(1,8))]+([SBACK(p+"2-back%d"%i),WHAT(p+"2-back%d"%i),T("again","Next",wait=2,settle=1.2,shot=True)] if i in(1,4) else [])
    a+=[SBACK(p+"2-end-back"),WHAT(p+"2-eb")]
    a+=[dict(LO(3,p+"3"),shot=True,list=True)]+[T(p+"3-w%d"%i,w,settle=1.3,shot=True,list=True) for i,w in enumerate(WORDS)]+[T(p+"3-m",MEAN,settle=1.4,shot=True,list=True),SBACK(p+"3-back"),WHAT(p+"3-b")]
    a+=[dict(LO(4,p+"4"),shot=True,list=True),T("s","Start",settle=2,shot=True,list=True),T(p+"4-hint","Give me a hint",settle=0),S(p+"4-hint-at-once",settle=0),V("tap",p+"4-another",label="Another hint",wait=3,settle=1.3,shot=True,list=True)]
    for i in range(3):
        a+=[T(p+"4-show%d"%i,"Show me",settle=1.6,shot=True,list=True),T(p+"4-n%d"%i,"Next picture" if i<2 else GAPS,settle=2.2,shot=True,list=True)]+(BK(p+"4-%d"%i)+[T(p+"4-on%d"%i,"Next picture" if i<2 else GAPS,settle=2.2,shot=True)])
    a+=[T(p+"4-gaps","Close all the gaps",settle=2,shot=True,list=True),T(p+"4-m",MEAN,settle=1.4,shot=True,list=True),SBACK(p+"4-back"),WHAT(p+"4-b")]
    a+=[dict(LO(5,p+"5"),shot=True,list=True),LQ(p+"5-b","black",4,shot=True,list=True),LQ(p+"5-r","red",7,shot=True,list=True),T(p+"5-m",MEAN,settle=1.4,shot=True,list=True),SBACK(p+"5-back"),WHAT(p+"5-bb")]
    return a
def calm3():   # with Reduce Motion: "Show the other version" right after a new picture, and "Another hint" right after the first
    a=[MO("reduced"),LO(4),T("s","Start",settle=1),V("list","q-l0",settle=0),T("q-other","Show the other version",wait=4,settle=0),S("q-other-0",settle=0),S("q-other-1"),T("q-hint","Give me a hint",settle=0),S("q-hint-0",settle=0),T("q-hint2","Another hint",wait=3,settle=.8,shot=True),T("x","Show me",settle=1.2,shot=True),FILM("film-calm")]
    for i in range(2): a+=[SEQ("q-n%d"%i,at("Next picture",0),apart=True,settle=0),S("q-n%d-0"%i,settle=0),T("q-o%d"%i,"Show the other version",wait=4,settle=.2,shot=True),S("q-o%d-1"%i,settle=1),L("q-o%d-2"%i),T("x","Show me",wait=4,settle=1.4,shot=True)]
    return a+[CUT,MO("full")]
P["full"]=[{k:SKIP+full(k[0])+calm3() for k in("se","duo","mini")}]
P["probe"]=[{"all":[KNOW]+SKIP+ten("p")[:6]+turned("p")[:3]+[GO("law"),V("list","p-law",all=True),MENU("p-o"),V("list","p-menu",all=True),GO("story"),V("list","p-story",all=True)]}]
if __name__=="__main__":
    R=P[sys.argv[1]]; out=sys.argv[2]; os.makedirs(out,exist_ok=True)
    for f in os.listdir(out): os.remove(out+"/"+f)
    for i,d in enumerate(R+([] if os.environ.get("NOEND") else [{"end":[]}]),1): json.dump(d,open(f"{out}/{i}.json","w"),indent=0,ensure_ascii=False)
    print([{k:len(v) for k,v in r.items()} for r in R])
