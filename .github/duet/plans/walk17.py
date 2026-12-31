"""Brief 17: the site's new menu, live. Brief 16: the five experiments, live. python3 walk17.py PLAN OUTDIR. Stands on walk15.py."""
import json,sys,os
exec(open(os.path.dirname(os.path.abspath(__file__))+"/walk15.py").read().split("\nif __name__==")[0])
P={}
AT={"home":("index.html","Artificial Minds, home"),"feel":(PAGE[0],"Can artificial minds feel"),"law":("artificial-minds-and-the-law/artificial-minds-and-the-law.html","Artificial Minds, home"),
 "truck":("feeding-an-ai-agent-the-facts/your-order-is-on-the-truck.html","Artificial Minds, home"),"c1":(PAGE[1],"Artificial Minds, home"),"c5":(PAGE[5],"Artificial Minds, home"),"about":("about/about.html","Artificial Minds, home")}
def GO(k,n=None,**k2): return V("live",n or "go-"+k,path=AT[k][0],has=AT[k][1],settle=1.6,**k2)
SKIP=[V("live","first",path="index.html",has="Artificial Minds, home",settle=2)]     # the visit counter counts a device once a page and day; its switch in the page is a dialog that holds the walker
MENU=lambda n,**k: V("burger",n,**dict(dict(settle=.9,shot=True),**k))
M=lambda n,**k: V("menu",n,**dict(dict(settle=0),**k))
IN=lambda n,h=None,**k: T(n,zone="Site",**dict(dict(settle=.9,shot=True),**(dict(has=h) if h else {}),**k))
EXPL=lambda n,**k: IN(n,"Experiments",type="button",**k)
MORE=lambda n,**k: IN(n,"Load more",type="button",**k)
UPS=lambda n,k=1,**o: [DOWN(n+"-u%d"%i,**dict(dict(shot=i==k-1,settle=.7,x1=.5,x2=.5,y1=.5,y2=.12),**o)) for i in range(k)]
DNS=lambda n,k=1,**o: [DOWN(n+"-d%d"%i,**dict(dict(shot=False,settle=.7,y1=.25,y2=.55),**o)) for i in range(k)]
MARK=lambda k: S("mark-"+k)     # the page before the menu, and after it: the two pictures are laid over each other here
MOVED=lambda k,n: S(n,settle=.6)
PULL=lambda k: DOWN(k+"-pull",y1=.35,y2=.5,speed=400,hold=.2,settle=.9,shot=False)     # the band goes away on the way down; a short pull brings it back
def look(k,first=False):
    first=False   # one page: open, to the foot, the line, Load more, the last card, close with the X
    a=[GO(k),DOWN(k+"-scroll",y1=.7,y2=.3,speed=500,hold=.2,settle=1.2,shot=False),PULL(k),MARK(k),MENU(k+"-open",list=first),M(k+"-m0")]+UPS(k+"-foot",2)+[M(k+"-m1")]
    if k in ("law","truck","about"): a+=[EXPL(k+"-line"),M(k+"-m2")]+UPS(k+"-foot2",1)+[M(k+"-m3"),EXPL(k+"-line2"),M(k+"-m4")]
    a+=DNS(k+"-top",3)+[MORE(k+"-more"),M(k+"-m5")]
    if k in ("law","truck"): a+=[EXPL(k+"-line3")]
    a+=UPS(k+"-foot3",3)+[M(k+"-m6")]+UPS(k+"-past",1)+[MENU(k+"-x"),MOVED(k,k+"-moved"),M(k+"-shut")]
    a+=[MENU(k+"-again"),M(k+"-m7"),MENU(k+"-x2",shot=False)]
    return a
P["probe"]=[{"all":SKIP+look("home",True)+look("law",True)}]
def ways():   # through a card and back, by the page's own cards
    a=[]
    for k,c,h in (("home","The Grammar Trap","The Grammar Trap"),("law","Where the Light Begins","Where the Light Begins"),("c1","Human or Machine?","Human or Machine?"),("feel","The Mirror Search","The Mirror Search")):
        a+=[GO(k),DOWN(k+"-w-scroll",y1=.75,y2=.3,speed=500,hold=.2,settle=1,shot=False),PULL(k+"-w"),MARK("w"+k),MENU(k+"-w-open",shot=False)]+([EXPL(k+"-w-line",shot=False)] if k=="law" else [])
        a+=[IN(k+"-w-card",c,type="link",settle=2.5),V("url",k+"-w-url"),V("read",k+"-w-read",texts=[h]),SBACK(k+"-w-back",settle=2),V("url",k+"-w-url2"),MOVED("w"+k,k+"-w-moved"),M(k+"-w-shut")]
        a+=[MENU(k+"-w-open2",shot=False),IN(k+"-w-art","Still Point Gallery",type="link",settle=2.5),SBACK(k+"-w-back2",settle=2),MOVED("w"+k,k+"-w-moved2"),M(k+"-w-shut2")]
    # Back while the menu is open; a press beside it
    a+=[GO("home"),MENU("b-o",shot=False),IN("b-to","Artificial Minds and the Law",type="link",settle=2.5),MENU("b-open"),SBACK("b-back",settle=2),V("url","b-url"),M("b-m")]
    a+=[GO("truck"),MARK("b"),MENU("b2-open",shot=False),V("tapxy","b2-beside",x=.5,y=.86,settle=1.2,shot=True),M("b2-m"),V("url","b2-url")]
    return a
def turns():
    a=[]
    for k in ("home","law"):
        a+=[GO(k),MENU(k+"-t-open"),M(k+"-t0")]+[dict(ROT("left",k+"-t-left"),shot=True),M(k+"-t1")]+UPS(k+"-t-f",2,y1=.6,y2=.2)+[M(k+"-t1b"),MORE(k+"-t-more"),M(k+"-t2")]
        if k=="law": a+=[EXPL(k+"-t-line"),M(k+"-t3")]
        a+=UPS(k+"-t-g",3,y1=.6,y2=.2)+[M(k+"-t4"),dict(ROT("portrait",k+"-t-up"),shot=True),M(k+"-t5"),dict(ROT("right",k+"-t-right"),shot=True),M(k+"-t6"),MENU(k+"-t-x"),dict(ROT("portrait",k+"-t-end"),shot=True),M(k+"-t7")]
    return a
ALLOF=lambda n: V("list",n,all=True,settle=0)
P["probe2"]=[{"all":SKIP+[GO("law"),MENU("q-open"),M("q-m"),ALLOF("q-l"),V("chrome","q-c",settle=0),DOWN("q-up",y1=.45,y2=.25),S("q-up2"),EXPL("q-line"),M("q-m2"),MORE("q-more"),M("q-m3"),V("speak","q-s",settle=0),GO("home"),MENU("q-hopen"),M("q-hm"),ALLOF("q-hl")]}]
P["one"]=[{"all":SKIP+look("home",True)+look("law",True)+look("feel")+look("c1",True)+look("truck")},{"all":ways()+turns()}]
OPENDUO=[V("duo","unfold",degrees=180,settle=2.5,shot=True)]
P["duo"]=[{"duo":SKIP+OPENDUO+look("home",True)+look("law")+look("c1")+ways()[:20]+[V("duo","fold",degrees=0,settle=2)]}]
# larger text, Reduce Motion, VoiceOver
ZOOM150=lambda: [V("bar","z-menu",any=["MoreMenuButton","PageFormatMenuButton","Page Menu"],settle=1.5,shot=True),V("chrome","z-bars",settle=0),V("bar","z-zoom",any=["Page Zoom","Zoom"],settle=1.5,shot=True),V("chrome","z-bars2",settle=0)]
def voices():
    a=[GO("law"),VO("Menu",shot=True),V("speak","v-open",settle=0),VO("Experiments",shot=True),V("speak","v-line",settle=0),VO("Load more",shot=True),V("speak","v-more",settle=0),VO("Experiments","vo-shut",shot=True),V("speak","v-shut",settle=0),VO("Experiments","vo-on"),VO("4 The Stitched Movie","vo-card",settle=2.5,shot=True),V("url","v-url")]
    return a+[GO("home"),VO("Menu","vo-menu2"),V("speak","v-home",settle=0)]
def large():
    a=[HOST("textsize accessibility-extra-extra-extra-large",settle=1.5)]
    for k in ("home","law"): a+=[GO(k),MENU(k+"-L-open"),M(k+"-L0"),MORE(k+"-L-more"),M(k+"-L1")]+([EXPL(k+"-L-line")] if k=="law" else [])+UPS(k+"-L-f",3)+[M(k+"-L2"),MENU(k+"-L-x",shot=False)]
    return a+[HOST("textsize large",settle=1)]
def quietly():
    a=[MO("reduced")]
    for k in ("home","law"): a+=[GO(k),FILM("film-rm-"+k),MENU(k+"-r-open"),MORE(k+"-r-more")]+([EXPL(k+"-r-line"),EXPL(k+"-r-line2")] if k=="law" else [])+[MENU(k+"-r-x"),CUT]
    return a+[MO("full")]
P["two"]=[{"all":SKIP+voices()+large()+quietly()},{"all":ZOOM150()}]

# ---- brief 17, job 3: the five cards under the chapters, and at the end of each experiment ----
FIVE="The five experiments"
F5=lambda n,**k: V("menu",n,**dict(dict(settle=0,zone=FIVE),**k))
def contents17():
    a=[V("live","j-feel",path=PAGE[0]+"#contents",has="Can artificial minds feel",settle=2,shot=True),F5("j-m0")]
    for i,c in enumerate(("The Mirror Search","Human or Machine?","The Grammar Trap","The Stitched Movie","Where the Light Begins"),1):
        a+=[V("tap","j-card%d"%i,has=c,type="link",zone=FIVE,settle=2.5,shot=True),V("url","j-u%d"%i),SBACK("j-back%d"%i,settle=2),V("url","j-v%d"%i),F5("j-m%d"%i)]
    return a+[dict(ROT("left","j-left"),shot=True),F5("j-side"),dict(ROT("portrait","j-up"),shot=True),F5("j-up-m")]
def ends17():
    a=[]; L5=[dict(x,do="live") if x.get("do")=="open" else x for x in short5("e")]
    for x,y in zip(L5,L5[1:]+[{}]):
        a.append(x)
        if x["do"]=="drag" and y.get("do")!="drag": a.append(F5(x["name"]+"-five"))
    return a
def frame17():   # Where the Light Begins at Safari's larger pages, the Sources open
    end=[LQ("b","black",4),LQ("r","red",7),T("m",MEAN,settle=1.4),T("k-src","Sources",type="button",settle=1.5,shot=True),DOWN("k-d",speed=700,y1=.6,y2=.4),T("k-shut","Sources",type="button",settle=1)]
    return [V("live","k5",path=PAGE[5],has="Where the Light Begins",settle=2)]+end
P["oneb"]=P["one"]+[{"all":contents17()}]
P["j3"]=[{"all":SKIP+contents17(),"ipad":SKIP+contents17()+frame17()+ZOOM150()},{"all":ends17()}]

# Safari's Page Zoom, by its own buttons
def zoomto(n,k,ys): return [V("bar",n+"-menu",any=["MoreMenuButton","PageFormatMenuButton"],settle=1.6,shot=True),V("bar",n+"-zoom",any=["Page Zoom"],settle=1.6,shot=True),V("chrome",n+"-bars",settle=0)]+[V("tapxy",n+"-in%d"%i,x=ys[0],y=ys[1],settle=.8) for i in range(k)]+[S(n+"-after")]
P["zm"]=[{"max":SKIP+zoomto("z",3,(.71,.929))+[V("tapxy","z-close",x=.5,y=.12,settle=1.2,shot=True)]+look("home")+look("law")+contents17(),
 "all":SKIP+[V("chrome","z-c0",settle=0)]+zoomto("z",0,(0,0))}]

P["rest"]=[{"duo":P["duo"][0]["duo"],"se":SKIP+voices()+large()+quietly(),"mini":SKIP+voices()+large()+quietly(),"ipad":SKIP+contents17()+frame17()+zoomto("z",0,(0,0))}]

def leak(ks=("feel","law","home"),ts=(.3,2,5),xs=(.97,.5)):   # a finger on the open menu soon after a page opens: does the page behind move?
    a=[]
    for k in ks:
        for t in ts:
            for x in xs:
                n="k-%s-%d-%d"%(k,round(t*10),round(x*100))
                a+=[V("live",n,path=AT[k][0],has=AT[k][1],settle=t),MENU(n+"-o",settle=.6,shot=False),DOWN(n+"-a",x1=x,x2=x,y1=.75,y2=.35,speed=700,settle=.8,shot=False),M(n+"-m"),DOWN(n+"-b",x1=x,x2=x,y1=.75,y2=.35,speed=700,settle=.8,shot=True),M(n+"-m2"),MENU(n+"-x",settle=.9,shot=True)]
    return a
P["leak"]=[{"all":SKIP+leak()}]

def duoturn():   # the closed Duo turned to its side and back, on the page itself: is the page whole again, and at its place?
    a=[]
    for i,(k,p) in enumerate((("feel","#contents"),("feel","#contents"),("law","#contents"),("home",""),("truck",""))):
        n="u%d-%s"%(i,k); a+=[V("live",n,path=AT[k][0]+p,has=AT[k][1],settle=2,shot=True)]+([DOWN(n+"-d",y1=.7,y2=.3,shot=True)] if not p else [])
        for to in ("left","right"): a+=[dict(ROT(to,n+"-"+to),shot=True),dict(ROT("portrait",n+"-up-"+to),shot=True),V("wait","w",seconds=3),S(n+"-later-"+to)]
        a+=[DOWN(n+"-then",y1=.6,y2=.5,shot=True)]
    return a
P["duoturn"]=[{"duo":duoturn(),"all":[S("rest")]}]

# ---- brief 16: the five experiments, live. The steps of brief 15 on the live site, each second finger an event of its own ----
def LIVED(steps): return [dict(x,do="live") if x.get("do")=="open" and x.get("path")!="duet-diag.html" else x for x in steps]
WIDE=lambda n,*t: V("read",n,texts=list(t),settle=0)
GAPS10=(.07,.1,.12,.15,.18,.22,.26,.3,.34,.38)
def zoom16(op,p,which=("start","show","part")):
    a=[]; Zz=lambda n: WIDE(n+"-z","What does this","Start","Show me","Close all the gaps","The Stitched Movie")
    if "start" in which: a+=[x for i,g in enumerate(GAPS10) for x in [op(4,p+"4"),V("twice",p+"-start%d"%i,label="Start",gapp=g,settle=1.6,shot=i in(0,5,9)),Zz(p+"-start%d"%i)]]
    if "show" in which:
        for i,g in enumerate(GAPS10):
            if i%3==0: a+=[op(4,p+"4"),T("s","Start",settle=2)]
            else: a+=[T("n","Next picture",settle=1.6)]
            a+=[V("twice",p+"-show%d"%i,label="Show me",gapp=g,settle=1.4,shot=i in(0,4,8)),Zz(p+"-show%d"%i)]
    if "part" in which:
        for i,g in enumerate(GAPS10): a+=[op(4,p+"4"),T("s","Start",settle=1.8)]+[T("x","Show me",settle=.8),T("y","Next picture",settle=1.4),T("x","Show me",settle=.8),T("y","Next picture",settle=1.4),T("x","Show me",settle=.8)]+[V("twice",p+"-part%d"%i,label=GAPS,gapp=g,settle=1.4,shot=i in(0,5,9)),Zz(p+"-part%d"%i)]
    return a+[op(4,p+"4b"),T("s","Start",settle=2),APART(p+"-two-fingers",list=False),Zz(p+"-two-fingers")]
def guard16():   # does the page ever keep a tap that a reader meant?
    a=[]
    for t in (.35,.45,.55,.7,.9): n="g-m%d"%round(t*100); a+=MS(1)+[SEQ(n,*[at(A1[1+i],i*t) for i in range(4)],apart=True,settle=1.6),C(n+"-c")]
    a+=[REOPEN(2,"c"),START("s")]
    for t in (.4,.5,.6,.8): n="g-h%d"%round(t*100); a+=[SEQ(n,at("Human",0),at("Next",t),apart=True,settle=1.4),C(n+"-c")]
    for t in (.35,.5,.65): n="g-n%d"%round(t*100); a+=[G("right"),SEQ(n,at("Next",0),at("Machine",t),apart=True,settle=1.4),C(n+"-c"),NX()] if t<.6 else [G("right"),SEQ(n,at("Next",0),at("Machine",t),apart=True,settle=1.4),C(n+"-c")]
    a+=[REOPEN(4,"c4"),T("s","Start",settle=2),T("x","Show me",settle=1.2)]
    for i,t in enumerate((.5,.5,.45,.6)): a+=[SEQ("g-pause%d"%i,at("Pause the blinking",0),at("Pause the blinking" if False else "Pause the blinking",t),apart=True,settle=.8,shot=True),WIDE("g-pause%d-r"%i,"Pause","Go on"),T("go","Go on",wait=1,settle=.6)]
    a+=[T("y","Next picture",settle=1.6),T("x","Show me",settle=1),T("y","Next picture",settle=1.6),T("x","Show me",settle=1),T("y",GAPS,settle=1.2)]
    S2=lambda t: [dict({"has":"Two days","type":"button"},at=0),dict({"has":"Two days","type":"button"},at=t)]
    for i,t in enumerate((.5,.5,.45,.6)): a+=[S("g-strip%d-0"%i),V("seq","g-strip%d"%i,taps=S2(t),apart=True,settle=1.4,shot=True,list=i==0),WIDE("g-strip%d-r"%i,"Two days","Ten seconds","Close all")]
    return a
def lines16(p,op): return typing(p,op)
def row16():   # Human or Machine? on the smallest phone: the row of numbers after a guess and after a tap on a small portrait
    a=[REOPEN(2,"n"),START("n-s")]
    for i in range(3): a+=[G("right","n-g%d"%i,shot=True,list=True),NX("n-n%d"%i,shot=True)]
    a+=[G("wrong","n-g3",shot=True),T("n-portrait",has="2009",type="button",settle=1.3,shot=True,list=True),PASS("n-again"),G("right","n-new",shot=True,list=True),T("n-backto",has="Back to card",wait=2,settle=1.2,shot=True,list=True)]
    return a
def inout16():
    a=[]
    for i in (1,2,3,4,5):
        w=HEAD[i].rstrip("?"); a+=[V("live","io",path=PAGE[0]+"#experiments",has="run on themselves",settle=1.5),T("io-in%d"%i,has=w,type="link",nth=2 if i<5 else 1,settle=2.5,shot=True),V("url","io-u%d"%i),SBACK("io-back%d"%i,settle=1.8),V("url","io-v%d"%i)]
    a+=[V("live","fi",path="A-Salon-of-Witnesses/who-killed-aldous-finch.html",has="Artificial Minds, home",settle=2),WIDE("fi-line","He came down")]
    return a
INLIVE=REOPEN
P["z1"]=[{"all":SKIP+LIVED(zoom16(REOPEN,"z"))},{"se":LIVED(typing("y",REOPEN)+row16()),"max":LIVED(typing("y",REOPEN)+row16()),"duo":LIVED(typing("y",REOPEN)+row16()),"mini":LIVED(typing("y",REOPEN)+guard16())}]
P["z2"]=[{"all":SKIP+zoom16(INAPP,"q")+typing("q",INAPP)+[V("insafari","back")]},{"all":LIVED(guard16())+inout16()}]
P["mv1"]=[{"se":SKIP+LIVED(filmed("f")),"mini":[S("rest")]},{"mini":SKIP+LIVED(filmed("f")),"se":[S("rest")]},{"all":LIVED(taps())}]
P["mv2"]=[{"all":SKIP+LIVED(breakfly())},{"all":LIVED(quiet())}]
P["mv3"]=[{"all":SKIP+LIVED(breakcount())},{"all":[MO("reduced")]+LIVED(filmed("m"))+[MO("full")]}]

def leak2():   # the same on a page that has been scrolled and still loads, as it happened once on iPhone SE
    a=[]
    for i,k in enumerate(("feel","feel","law","feel","feel","home","feel","feel")):
        n="l%d-%s"%(i,k); a+=[GO(k,n),DOWN(n+"-s",y1=.75,y2=.3,speed=500,hold=.2,settle=1,shot=False),PULL(n),S(n+"-mark"),MENU(n+"-o",settle=.6,shot=False)]
        a+=[DOWN(n+"-a",x1=.72 if i%2 else .97,x2=.72 if i%2 else .97,y1=.8,y2=.42,speed=700,hold=.25,settle=.8,shot=False),M(n+"-m"),DOWN(n+"-b",y1=.8,y2=.42,speed=700,hold=.25,settle=.8,shot=True),M(n+"-m2"),MENU(n+"-x",settle=.9,shot=True)]
    return a
END3=[V("live","e3",path=PAGE[3],has=HEAD[3],settle=1.5),T("w1",WORDS[0],settle=1),T("w2",WORDS[1],settle=1),T("w3",WORDS[2],settle=1),T("w4",WORDS[3],settle=1.5,shot=True),T("m",MEAN,settle=1.3),DOWN("e3-d1"),DOWN("e3-d2"),DOWN("e3-d3"),F5("e3-five")]
P["mvA"]=[{"se":SKIP+leak2(),"max":SKIP+leak2(),"duo":SKIP+duoturn(),"mini":SKIP+LIVED(filmed("f"))},{"se":LIVED(filmed("f")),"all":END3+LIVED(breakfly())},{"all":LIVED(breakcount())}]

def duoturn2():   # is it the page or Safari? a bare page of my own beside two of the site's, and a press on Menu afterwards
    a=[]
    for i,(d,p,h) in enumerate((("open","duet-diag.html",None),("live",AT["law"][0],AT["law"][1]),("open","duet-diag.html",None),("live",AT["home"][0],AT["home"][1]),("live",AT["feel"][0],AT["feel"][1]))):
        n="v%d"%i; a+=[V(d,n,path=p,settle=2,shot=True,**({"has":h} if h else {})),dict(ROT("left",n+"-left"),shot=True),dict(ROT("portrait",n+"-up"),shot=True)]
        if d=="live": a+=[DOWN(n+"-pull",y1=.35,y2=.5,speed=400,hold=.2,settle=1,shot=True),V("burger",n+"-menu",settle=1,shot=True),M(n+"-m"),V("wait","w",seconds=8),S(n+"-later")]
        a+=[dict(ROT("right",n+"-right"),shot=False),dict(ROT("portrait",n+"-up2"),shot=True)]
    return a
P["mvA"]=[dict(P["mvA"][0],duo=SKIP+duoturn2())]+P["mvA"][1:]

ZL=lambda: look("home")+look("law")+contents17()
P["last"]=[{"se":SKIP+leak2(),"max":SKIP+zoomto("z",3,(.71,.929))+[V("tapxy","z-close",x=.5,y=.12,settle=1.2,shot=True)]+ZL(),"duo":SKIP+duoturn2(),
 "mini":SKIP+[V("chrome","z-c0",settle=0),V("tapxy","z-pill",x=.29,y=.048,settle=1.6,shot=True),V("chrome","z-c1",settle=0),V("bar","z-zoom",any=["Page Zoom","Zoom"],settle=1.6,shot=True),V("chrome","z-c2",settle=0)]}]

def duoturn3():   # a bare long page of my own, scrolled, beside a page of the site's
    a=[]
    for i,(d,p,h) in enumerate((("open","duet-long.html","Bare page"),("live",AT["law"][0]+"#contents",AT["law"][1]),("open","duet-long.html","Bare page"),("live",AT["feel"][0]+"#contents",AT["feel"][1]),("open","duet-long.html","Bare page"),("live",AT["law"][0],AT["law"][1]))):
        n="x%d"%i; a+=[V(d,n,path=p,settle=2,has=h),DOWN(n+"-s",y1=.7,y2=.3,settle=1.2,shot=True),dict(ROT("left",n+"-left"),shot=True),dict(ROT("portrait",n+"-up"),shot=True),V("wait","w",seconds=4),S(n+"-later")]
        if d=="live": a+=[DOWN(n+"-pull",y1=.35,y2=.5,speed=400,hold=.2,settle=1,shot=True),V("burger",n+"-menu",settle=1,shot=True),V("burger",n+"-menu2",settle=.8)]
        a+=[dict(ROT("right",n+"-right"),shot=True),dict(ROT("portrait",n+"-up2"),shot=True)]
    return a
P["dt"]=[{"duo":duoturn3(),"all":[S("rest")]}]
P["mvB"]=[{"duo":SKIP+duoturn3(),"se":SKIP+LIVED(filmed("f")),"mini":SKIP+LIVED(filmed("f")),"max":SKIP+leak2()}]+P["mvA"][1:]

def creep():   # does the page behind creep a few points with each opening, or does it only come to rest?
    a=[]
    for k in ("law","home"):
        a+=[GO(k,"y-"+k),DOWN("y-s",y1=.75,y2=.3,speed=500,hold=.2,settle=1,shot=False),PULL("y-"+k),S("y-%s-0"%k),V("wait","w",seconds=3),S("y-%s-1"%k)]
        for i in (2,3,4,5): a+=[MENU("y-o",settle=1,shot=False),MENU("y-c",settle=1.2,shot=False),S("y-%s-%d"%(k,i))]
    return a
P["mvB"][0]["se"]=SKIP+creep()+LIVED(filmed("f"))

def two(n,l,g,**k): return SEQ(n,at(l,0),at(l,g),apart=True,settle=1.5,**k)     # each finger an event of its own: the other way does not reach the page every time
def zoom16b(op,p,which=("start","show","part"),gaps=GAPS10):
    a=[]; Z4=lambda n: WIDE(n+"-z","What does this","Start","Show me","Close all the gaps","Go to part 2","Next picture","The Stitched Movie")
    for i,g in enumerate(gaps):
        if "start" in which: a+=[op(4,p+"4"),two(p+"-start%d"%i,"Start",g,shot=i in(0,5,9)),Z4(p+"-start%d"%i)]
        if "show" in which: a+=[op(4,p+"4"),T("s","Start",settle=1.9),two(p+"-show%d"%i,"Show me",g,shot=i in(0,5,9)),Z4(p+"-show%d"%i)]
        if "part" in which: a+=[T("y","Next picture",settle=1.3),T("x","Show me",settle=.7),T("y","Next picture",settle=1.3),T("x","Show me",settle=.8),two(p+"-part%d"%i,GAPS,g,shot=i in(0,5,9)),Z4(p+"-part%d"%i)]
    return a+[op(4,p+"4b"),T("s","Start",settle=2),V("pinch",p+"-pinch",scale=2.2,settle=1.4,shot=True),Z4(p+"-pinch")]
def guard17():   # three taps on one place: if one is lost, the end shows it
    a=[]
    for i,t in enumerate((.45,.5,.55,.6,.8)):
        a+=[REOPEN(4,"c4"),T("s","Start",settle=2),SEQ("h-pause%d"%i,*[at("Pause the blinking",j*t) for j in range(3)],apart=True,settle=1,shot=True),WIDE("h-pause%d-r"%i,"Pause","Go on")]
    a+=[REOPEN(4,"c4"),T("s","Start",settle=2)]+[T("x","Show me",settle=.8),T("y","Next picture",settle=1.4)]*2+[T("x","Show me",settle=.8),T("y",GAPS,settle=1.2)]
    S3=lambda t: [dict({"has":"Two days","type":"button"},at=j*t) for j in range(3)]
    for i,t in enumerate((.45,.5,.55,.6,.8)): a+=[V("seq","h-strip%d"%i,taps=S3(t),apart=True,settle=1.6,shot=True),V("tap","h-strip%d-back"%i,has="Two days",type="button",settle=1.4,shot=True)]
    for t in (.35,.45,.55,.7,.9): n="h-m%d"%round(t*100); a+=MS(1)+[two(n,A1[1],t),C(n+"-c")]      # the same place twice: the next question has an answer there too
    for t in (.4,.45,.5,.55,.6): n="h-n%d"%round(t*100); a+=[REOPEN(2,"c"),START("s"),SEQ(n,at("Human",0),at("Next",t),apart=True,settle=1.4),C(n+"-c")]
    return a
P["go1"]=[{"se":SKIP+creep()+LIVED(zoom16b(REOPEN,"q")),"max":SKIP+LIVED(zoom16b(REOPEN,"q")),"duo":SKIP+duoturn3()+LIVED(zoom16b(REOPEN,"q",("start","show"))),"mini":SKIP+LIVED(filmed("f"))},
 {"se":LIVED(filmed("f")),"mini":LIVED(guard17()),"max":LIVED(typing("y",REOPEN)+guard17()),"duo":LIVED(guard17())}]
P["go2"]=[{"all":SKIP+LIVED(breakfly())},{"all":LIVED(breakcount())+inout16()}]
P["go3"]=[{"all":SKIP+zoom16b(INAPP,"w",gaps=GAPS10[::2])+typing("q",INAPP)+[V("insafari","back")]}]
P["go4"]=[{"se":SKIP+zoom16b(INAPP,"w")+typing("q",INAPP)+[V("insafari","back")],"max":SKIP+zoom16b(INAPP,"w")+typing("q",INAPP)+[V("insafari","back")],"duo":SKIP+zoom16b(INAPP,"w",("start","show"))+typing("q",INAPP)+[V("insafari","back")],"mini":SKIP+LIVED(quiet())+[MO("reduced")]+LIVED(filmed("m"))+[MO("full")]},
 {"se":LIVED(quiet())+[MO("reduced")]+LIVED(filmed("m"))+[MO("full")],"max":LIVED(quiet())}]
if __name__=="__main__":
    R=P[sys.argv[1]]; out=sys.argv[2]; os.makedirs(out,exist_ok=True)
    for f in os.listdir(out): os.remove(out+"/"+f)
    for i,d in enumerate(R+([] if os.environ.get("NOEND") else [{"end":[]}]),1): json.dump(d,open(f"{out}/{i}.json","w"),indent=0,ensure_ascii=False)
    print([{k:len(v) for k,v in r.items()} for r in R])
