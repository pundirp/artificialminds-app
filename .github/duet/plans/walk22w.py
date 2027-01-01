"""Brief 22, job 4: the website's new version, and why the Menu button on iPhone SE did not answer. python3 walk22w.py PLAN OUTDIR. Stands on walk21.py."""
import json,sys,os
exec(open(os.path.dirname(os.path.abspath(__file__))+"/walk21.py").read().split("\nif __name__==")[0])
P={}
OP=lambda go,k,n: V(go,n,path=AT[k][0],has="Artificial Minds, home",settle=2.5)
TO=lambda n,f=.66: V("goto",n,part=f,settle=1.5)
TR=lambda n,tool="coord",k=10,**o: V("tries",n,**dict(dict(tool=tool,times=k,settle=0),**o))
AX=lambda n: V("axmenu",n,settle=0)
SITE=lambda w: V("host","site-"+w,ask="site "+w,settle=0)
def menu1(go,pages,spy=True,old=False):
    a=[SITE("site2")] if old else []; a+=SKIP if go=="live" else []
    for k in pages:
        a+=[OP(go,k,k+"-o"),TO(k+"-goto")]
        for n,o in((k+"-look",dict(look=True)),(k+"-coord",{}),(k+"-press",dict(tool="press"))): a+=[TR(n,**o)]+([SPY(n)] if spy else [])
        a+=[AX(k+"-ax")]
    return a
P["menu1"]=[{"sea":menu1("live",["still"],False),"seb":menu1("open",["still"]),"sec":menu1("open",["canon"],True,True)}]
FI=json.load(open(os.path.dirname(os.path.abspath(__file__))+"/../finds.json"))
def words():   # the copy: each corrected place in the middle of the window, and what the page says of its place
    a=[]
    for f,l in FI.items():
        for x in l: a+=[V("open","w%02d"%x["n"],path="%s#find-%d"%(f,x["n"]),settle=3,shot=True)]
        a+=[SPY("w-"+f.split("/")[-1][:12].replace(".","-"))]
    return a
FIG9=max(x["n"] for x in FI["why-so-much-data/who-learns-faster-a-toddler-or-a-chatbot.html"])
def fig9(): return [V("open","fig9",path="why-so-much-data/who-learns-faster-a-toddler-or-a-chatbot.html#find-%d"%FIG9,settle=3,shot=True),DOWN("fig9-up",y1=.35,y2=.68,hold=.3,speed=700),V("tapxy","fig9-tap",x=.5,y=.45,settle=1.6,shot=True)]
SPT=lambda l,**k: V("spot","spot-l",**dict({"as":"l","type":"link","bring":True,"settle":0},**(dict(label=l) if l else {}),**k))
def mends(k):
    a=[]
    for r in(1,2):
        for g in("law","canon","story"): q="h%d-%s"%(r,g); a+=[HOME(),GO(g),HOLD(q+"-share",has="Share this article"),S(q+"-share-later",settle=1),HOME(),GO(g),HOLD(q+"-lens",has="Search the site"),HOME(),GO(g),HOLD(q+"-menu","Menu",type="button")]
    for l in("Fiction","Nonfiction"):
        for g in(.2,.35,.5,.7,.9): n="j-%s%d"%(l[:3].lower(),round(g*100)); a+=[HOME(),GO("canon"),SPT(l),SEQ(n,at("#l",0),at("#l",g),apart=True,settle=1.6,shot=True)]
        n="j-%s-honest"%l[:3].lower(); a+=[HOME(),GO("canon"),SPT(l),SEQ(n,at("#l",0),at("#l",1.35),apart=True,settle=1.6,shot=True)]
    for h,w in(("Humanize Passage A","a"),("Humanize the mixed","m")):
        for g in(.2,.35,.5,.8): n="z-%s%d"%(w,round(g*100)); a+=[HOME(),PG("story","humanizers",n+"-p")]+([DOWN(n+"-pull",y1=.72,y2=.25,speed=500,hold=.3,settle=1.5,shot=False)] if w=="m" and k!="mini" else [])+[SPT(None,has=h,type="button"),SEQ(n,at("#l",0),at("#l",g),apart=True,settle=1.8,shot=True)]
    a+=[HOME(),PG("story","humanizers","z-hon-p"),SPT(None,has="Humanize Passage A",type="button"),S("z-hon-0"),SEQ("z-honest",at("#l",0),at("#l",1.35),apart=True,settle=1.8,shot=True)]
    return a
def human(k):
    a=[LO(2,"d-open"),T("s","Start",settle=1.5,shot=True)]
    for i in range(1,9): a+=[G("right" if i%3 else "wrong","d-g%d"%i,shot=True),T("d-n%d"%i,"Next" if i<8 else "See results",settle=1.4,shot=True)]
    return a
def turns(k,go="live"):
    a=[]
    for page in("still","canon"):
        a+=[OP(go,page,"t-%s-o"%page)]
        for f in(.35,.66,.88):
            q="t-%s%d"%(page,round(f*100)); a+=[TO(q+"-goto",f),MID(q+"-0")]
            for i,r in enumerate(("left","portrait","right","portrait"),1): a+=[ROT(r),MID(q+"-%d%s"%(i,r[0]))]
        a+=[ROT("left"),DOWN("t-%s-read"%page,y1=.75,y2=.35,speed=600,hold=.2,settle=1.2,shot=False),MID("t-%s-r0"%page),ROT("portrait"),MID("t-%s-r1"%page),DOWN("t-%s-flick"%page,y1=.8,y2=.25,speed=2200,hold=0,settle=.1,shot=False),ROT("left"),MID("t-%s-f1"%page),ROT("portrait"),MID("t-%s-f2"%page)]
        if k=="duo": a+=[V("duo","t-unfold",degrees=180,settle=2.5),MID("t-%s-open"%page),V("duo","t-fold",degrees=0,settle=2.5),MID("t-%s-shut"%page)]
    a+=[SP("t-pic",37),S("t-pic0"),ROT("left"),S("t-pic1"),ROT("portrait"),S("t-pic2")]
    return a
def again(page,go,fs=(.35,.66,.88),n=3,tag="",shot=True):   # the same turn again and again, at some depths; then a pull on its side before the turn back
    a=[OP(go,page,"u-%s%s-o"%(page,tag))]
    for f in fs:
        q="u-%s%s%d"%(page,tag,round(f*100)); a+=[TO(q+"-goto",f),MID(q+"-0",shot=shot)]
        for i in range(1,n+1): a+=[ROT("left"),MID(q+"-%dl"%i,shot=shot),ROT("portrait"),MID(q+"-%dp"%i,shot=shot)]
        a+=[ROT("left"),DOWN(q+"-pull",y1=.75,y2=.35,speed=600,hold=.2,settle=1.2,shot=False),MID(q+"-rl",shot=shot),ROT("portrait"),MID(q+"-rp",shot=shot)]+([SPY(q)] if go=="open" else [])
    return a
P["words"]=[{k:words()+fig9() for k in("se","duo","mini")},{k:SKIP+mends(k)+human(k) for k in("se","duo","mini")},{k:turns(k) for k in("se","duo","mini")}]
def heights(k,go="open"):
    a=[OP(go,k,k+"-h-o"),TO(k+"-h-goto")]
    for y in(23,28,34,42.3,50,58,64): a+=[TR(k+"-y%d"%y,"press",4,x=347,y=y)]
    for x in(327,335,358,367): a+=[TR(k+"-x%d"%x,"press",3,x=x,y=43)]
    return a+([SPY(k+"-h")] if go=="open" else [])
def bars(k,go="open"):
    a=[OP(go,k,k+"-b-o"),TO(k+"-b-goto")]
    for n,o in(("small",dict(dy=22,speed=60,hold=.4)),("mid",dict(dy=60,speed=120,hold=.3)),("large",dict(dy=260,speed=700,hold=.3)),("soon",dict(rest=.15)),("late",dict(rest=3))): a+=[TR(k+"-b-"+n,"press",6,**o)]+([SPY(k+"-b-"+n)] if go=="open" else [])
    return a
def tools(k,go="open",names=("raw","thumb","element")):
    a=[OP(go,k,k+"-t-o"),TO(k+"-t-goto")]
    for n in names: a+=[TR(k+"-t-"+n,n,3 if n=="element" else 8)]+([SPY(k+"-t-"+n)] if go=="open" else [])
    return a
def mouse(k,go="open"): return [V("host","simapp",ask="simapp on",settle=2),OP(go,k,k+"-m-o"),TO(k+"-m-goto"),V("host","scr",ask="screen",settle=0),TR(k+"-m-mouse","mouse",10),SPY(k+"-m-mouse"),V("host","scr",ask="screen",settle=0)]
P["menu2"]=[{"sea":SKIP+ten("se","still",.66),"seb":heights("still")+bars("still"),"sec":[SITE("site")]+heights("canon")+bars("canon")},{"sea":ten("se","canon",.66),"seb":tools("still"),"sec":tools("canon")},{"sea":[],"seb":mouse("still"),"sec":[]}]
def old(l): return [SITE("site2")]+[dict(s,do="open") if s["do"]=="live" else s for s in l]
def deep(k): return [OP("open",k,k+"-w-o"),V("wait","w",seconds=4),TO(k+"-w-goto"),TR(k+"-w-look",look=True),SPY(k+"-w-look"),TR(k+"-w-press","press",10),SPY(k+"-w-press")]
P["menu3"]=[{"sea":old(ten("se","still",.66)+[SPY("ten-still")]+ten("se","canon",.66)+[SPY("ten-canon")]),"seb":[SITE("site2")]+deep("still")+deep("canon"),"sec":[SITE("site2")]+deep("canon")+[SITE("site")]+deep("canon")}]
AT["plain"]=("duet/plain.html","")
XY=dict(se={},max=dict(x=404.8,y=84.7))
def glide(d,k,go,p,times=6,rests=(("soon",.15),("mid",.9),("late",3))):   # the same tap so long after the same pull
    a=[OP(go,k,p+"-o"),V("wait","w",seconds=2),TO(p+"-goto",.6)]
    for n,r in rests: a+=[TR(p+"-"+n,"press",times,rest=r,**XY[d])]+([SPY(p+"-"+n)] if go=="open" else [])
    return a
P["mac27"]=[{"se":old(ten("se","still",.66)+[SPY("ten-still")])},{"se":[SITE("site2")]+glide("se","still","open","old")+glide("se","plain","open","plain",4)}]
P["glide"]=[{d:SKIP+glide(d,"canon","live","canon")+glide(d,"plain","open","plain")+[OP("live","talk","talk-o"),V("wait","w",seconds=1),TR("talk-soon","press",6,rest=.15,**XY[d]),TR("talk-late","press",6,rest=3,**XY[d])] for d in("se","max")}]
P["again"]=[{k:again("still","open",(.88,.5),2)+again("still","live",(.88,),2) for k in("se","duo","mini")}]
P["again5"]=[{k:again("still","open",(.35,.66,.88),4,shot=False)+again("canon","open",(.35,.88),3) for k in("se","duo","mini")}]
def hum(k): return [x for x in _groups(mends(k)) if any(str(y.get("name","")).startswith(("z-m","z-a20")) for y in x)]
def _groups(a):
    g=[]
    for x in a:
        if x.get("name")=="home" or not g: g.append([])
        g[-1].append(x)
    return g
P["six"]=[{k:sum(hum(k),[])+sum([x for x in _groups(mends(k)) if any("-menu" in str(y.get("name","")) and str(y.get("name","")).startswith("h") for y in x)][:6],[]) for k in("se","duo","mini")}]
P["minilive"]=[{"mini":again("canon","live",(.3,.6),3,"L")}]
def lens(k):
    a=[]
    for r in(1,2):
        for g in("law","canon","story"): a+=[HOME(),GO(g),HOLD("l%d-%s"%(r,g),has="Search the site"),S("l%d-%s-later"%(r,g),settle=6)]
    for g in(.2,.35,.5,.8):
        n="y-m%d"%round(g*100); a+=[HOME(),PG("story","humanizers",n+"-p")]+[DOWN(n+"-pull%d"%i,y1=.8,y2=.25,speed=500,hold=.3,settle=2.5,shot=False) for i in(1,2)]+[SPT(None,has="Humanize the mixed",type="button",bring=False),S(n+"-before",settle=.3),SEQ(n,at("#l",0),at("#l",g),apart=True,settle=1.8,shot=True)]
    return a
P["lens"]=[{k:lens(k) for k in("se","duo")}]
WT=lambda a: [x for x in a]
P["mini27"]=[{"mini":again("canon","live",(.35,.88),4,"L")+again("canon","open",(.6,),4)}]
P["rest27"]=[{k:again("still","open",(.35,.66,.88),4,shot=False)+again("still","live",(.5,.88),3,"L")+again("canon","open",(.35,.88),3)+[SP("t-pic",37),S("t-pic0"),ROT("left"),S("t-pic1"),ROT("portrait"),S("t-pic2")] for k in("se","duo","mini")},{k:mends(k)+human(k) for k in("se","duo","mini")}]
if __name__=="__main__":
    R=P[sys.argv[1]]; out=sys.argv[2]; os.makedirs(out,exist_ok=True)
    for f in os.listdir(out): os.remove(out+"/"+f)
    for i,d in enumerate(R+([{"end":[]}] if os.environ.get("END") else []),1): json.dump(d,open(f"{out}/{i}.json","w"),indent=0,ensure_ascii=False)
    print([{k:len(v) for k,v in r.items()} for r in R])
