"""Brief 17: the site's new menu, live. Brief 16: the five experiments, live. python3 walk17.py PLAN OUTDIR. Stands on walk15.py."""
import json,sys,os
exec(open(os.path.dirname(os.path.abspath(__file__))+"/walk15.py").read().split("\nif __name__==")[0])
P={}
AT={"home":("index.html","Artificial Minds, home"),"feel":(PAGE[0],"Can artificial minds feel"),"law":("artificial-minds-and-the-law/artificial-minds-and-the-law.html","Artificial Minds, home"),
 "truck":("feeding-an-ai-agent-the-facts/your-order-is-on-the-truck.html","Artificial Minds, home"),"c1":(PAGE[1],"Artificial Minds, home"),"c5":(PAGE[5],"Artificial Minds, home"),"about":("about/about.html","Artificial Minds, home")}
def GO(k,n=None,**k2): return V("live",n or "go-"+k,path=AT[k][0],has=AT[k][1],settle=1.6,**k2)
SKIP=[V("live","skip",path="index.html#toggle-goatcounter",settle=3,shot=True),V("chrome","skip-l",settle=0),V("bar","skip-close",any=["Close","OK"],wait=5,settle=1)]
MENU=lambda n,**k: T(n,"Menu",type="button",**dict(dict(settle=.9,shot=True),**k))
M=lambda n,**k: V("menu",n,**dict(dict(settle=0),**k))
IN=lambda n,h=None,**k: T(n,zone="Site",**dict(dict(settle=.9,shot=True),**(dict(has=h) if h else {}),**k))
EXPL=lambda n,**k: IN(n,"Experiments",type="button",**k)
MORE=lambda n,**k: IN(n,"Load more",type="button",**k)
UPS=lambda n,k=1,**o: [DOWN(n+"-u%d"%i,**dict(dict(shot=i==k-1,settle=.7,x1=.5,x2=.5,y1=.72,y2=.22),**o)) for i in range(k)]
DNS=lambda n,k=1,**o: [DOWN(n+"-d%d"%i,**dict(dict(shot=False,settle=.7,y1=.3,y2=.8),**o)) for i in range(k)]
MARK=lambda k: V("mark","mark",**{"as":k})
MOVED=lambda k,n: V("moved",n,**{"as":k})
def look(k,first=False):   # one page: open, to the foot, the line, Load more, the last card, close with the X
    a=[GO(k),DOWN(k+"-scroll",y1=.7,y2=.3,speed=500,hold=.2,settle=1.2,shot=False),MARK(k),MENU(k+"-open",list=first),M(k+"-m0")]+UPS(k+"-foot",2)+[M(k+"-m1")]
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
        a+=[GO(k),DOWN(k+"-w-scroll",y1=.7,y2=.4,speed=500,hold=.2,settle=1,shot=False),MARK("w"+k),MENU(k+"-w-open",shot=False)]+([EXPL(k+"-w-line",shot=False)] if k=="law" else [])
        a+=[IN(k+"-w-card",c,type="link",settle=2.5),V("url",k+"-w-url"),V("read",k+"-w-read",texts=[h]),SBACK(k+"-w-back",settle=2),V("url",k+"-w-url2"),MOVED("w"+k,k+"-w-moved"),M(k+"-w-shut")]
        a+=[MENU(k+"-w-open2",shot=False),IN(k+"-w-art","Still Point Gallery",type="link",settle=2.5),SBACK(k+"-w-back2",settle=2),MOVED("w"+k,k+"-w-moved2"),M(k+"-w-shut2")]
    # Back while the menu is open; a press beside it
    a+=[GO("home"),GO("law"),MENU("b-open"),SBACK("b-back",settle=2),V("url","b-url"),M("b-m")]
    a+=[GO("truck"),MARK("b"),MENU("b2-open",shot=False),V("tapxy","b2-beside",x=.5,y=.86,settle=1.2,shot=True),M("b2-m"),V("url","b2-url")]
    return a
def turns():
    a=[]
    for k in ("home","law"):
        a+=[GO(k),MENU(k+"-t-open"),M(k+"-t0")]+[dict(ROT("left",k+"-t-left"),shot=True),M(k+"-t1")]+UPS(k+"-t-f",2,y1=.8,y2=.35)+[M(k+"-t1b"),MORE(k+"-t-more"),M(k+"-t2")]
        if k=="law": a+=[EXPL(k+"-t-line"),M(k+"-t3")]
        a+=UPS(k+"-t-g",3,y1=.8,y2=.3)+[M(k+"-t4"),dict(ROT("portrait",k+"-t-up"),shot=True),M(k+"-t5"),dict(ROT("right",k+"-t-right"),shot=True),M(k+"-t6"),MENU(k+"-t-x"),dict(ROT("portrait",k+"-t-end"),shot=True),M(k+"-t7")]
    return a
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
if __name__=="__main__":
    R=P[sys.argv[1]]; out=sys.argv[2]; os.makedirs(out,exist_ok=True)
    for f in os.listdir(out): os.remove(out+"/"+f)
    for i,d in enumerate(R+[{"end":[]}],1): json.dump(d,open(f"{out}/{i}.json","w"),indent=0,ensure_ascii=False)
    print([{k:len(v) for k,v in r.items()} for r in R])
