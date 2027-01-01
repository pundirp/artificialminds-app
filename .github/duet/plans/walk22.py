"""Brief 22: Home's list, the appendix under VoiceOver, the icon. python3 walk22.py PLAN OUTDIR"""
import json,sys,os
def H(v,name,**k): return dict({"do":"h-"+v,"name":name},**k)
FILM=lambda n: {"do":"film","name":n,"settle":.3,"shot":False}
CUT={"do":"cut","name":"cut","settle":.3,"shot":False}
ROT=lambda to: {"do":"rotate","to":to,"name":"turn-"+to,"settle":2,"shot":False}
HOST=lambda a,b: {"do":"host","what":a,"to":b,"name":a+"-"+b,"settle":1.2,"shot":False}
SWAP=lambda to: {"do":"swap","to":to,"name":"swap-"+to,"settle":1,"shot":False}
DUO=lambda d: {"do":"duo","degrees":d,"name":"hinge-%d"%d,"settle":1.5,"shot":True}
KEEP=lambda n: H("keep",n)
D=[0,.5,2.0]
def first(side=False): return [H("kinds","kinds")]+([ROT("left")] if side else [])+[H("in","in"),H("loop","logo",way="logo",n=6,delays=D),H("loop","tab",way="tab",n=6,delays=D),H("article","page",n=2,delays=[.5,2]),KEEP("a")]
P={}
P["try"]=[{"se":first(),"max":first(),"duo":first(),"mini":first(True)}]
# ---- job 1 ----
def forty(side=False,n=40): return ([ROT("left")] if side else [])+[H("in","in"),H("loop","logo",way="logo",n=n,delays=D,secs=330),H("loop","tab",way="tab",n=n,delays=D,secs=330),KEEP("forty")]
def rest(side=False,n=12): return ([ROT("left")] if side else [])+[H("in","in2"),H("article","page",n=n,delays=[.3,.8,2]),H("finger","finger",n=4),H("finger","fingertab",way="tab",n=2),H("finger","drag",drag=True,n=3),H("hand","hand",n=3),KEEP("rest")]
def turn(side=False,n=4): return [] if side else [H("in","in3"),H("turn","turn",n=n),H("turn","turntab",way="tab",n=2),KEEP("turn")]
def quit(side=False): return ([ROT("left")] if side else [])+[H("in","in4"),H("quit","quit",n=4),H("quit","killed",how="kill",n=2),H("quit","quittab",way="tab",n=2),KEEP("quit")]
def firsts(side=False): return ([ROT("left")] if side else [])+[H("in","in5"),H("first","start",n=12,delays=[0,.1,.2,.4,.8,1.5]),]+([] if side else [H("first","turned",turn=True,n=8,delays=[.1,.3,.6,1.2])])+[KEEP("first")]
def calm(side=False): return [HOST("motion","reduced")]+([ROT("left")] if side else [])+[H("in","in6"),H("loop","calm",way="logo",n=9,delays=D),H("loop","calmtab",way="tab",n=9,delays=D),H("article","calmpage",n=3,delays=[.8]),KEEP("calm"),HOST("motion","full")]
def tip(f,side=False,**k): return [SWAP("tip")]+f(side,**k)
ALL=lambda f,**k: {q:f(q=="mini",**k) for q in ("se","max","duo","mini")}
P["big"]=[ALL(forty)]
for q,f in (("rest",rest),("turn",turn),("quit",quit),("firsts",firsts),("calm",calm)): P[q]=[ALL(f)]
P["tip"]=[ALL(lambda side: tip(rest,side)+[H("loop","tiplogo",way="logo",n=12,delays=D),H("loop","tiptab",way="tab",n=12,delays=D),KEEP("tip")])]
OPEN=[DUO(180),H("glass","glass"),H("in","open"),H("loop","openlogo",way="logo",n=40,delays=D,secs=330),H("loop","opentab",way="tab",n=40,delays=D,secs=330),H("article","openpage",n=6,delays=[.5,2]),KEEP("open"),DUO(0)]
FOLD=[H("in","f0"),H("fold","open1",to=180),H("in","f1",start=False),H("fold","shut1",to=0),H("in","f2",start=False),H("fold","open2",to=180,way="tab"),H("in","f3",start=False),H("fold","shut2",to=0),KEEP("fold")]
EXTRA=[H("in","x0"),H("size","size",n=4),KEEP("size")]
def half(side=False): return ([ROT("left")] if side else [])+[H("in","in"),H("loop","logo",way="logo",n=40,delays=[.1,.5,2.0,.3],secs=330),H("loop","tab",way="tab",n=40,delays=[.1,.5,2.0,.3],secs=330)]
def fing(side=False): return [H("finger","finger",n=6),H("finger","fingertab",way="tab",n=2),H("finger","drag",drag=True,n=4)]
P["real"]=[ALL(lambda side: half(side)+fing(side)+[KEEP("real")]),{"se":firsts()+quit(),"max":turn()+quit(),"duo":FOLD,"mini":rest(True,8)[1:]+quit(True)[1:]},
 {"duo":turn()+quit(),"mini":calm(True)+[H("wheel","wheel",n=3),H("key","key",n=2)],"se":turn()+EXTRA,"max":firsts()+EXTRA}]
P["second"]=[{"mini":forty(True)+rest(True,8)[2:],"duo":OPEN,"se":firsts()+quit()[0:]+EXTRA,"max":turn()+firsts()+quit()},
 {"duo":FOLD+turn()+quit(),"mini":calm(True)+firsts(True)+quit(True)+[H("wheel","wheel",n=3),H("key","key",n=2)],"se":calm()+turn(),"max":calm()+EXTRA}]
CAM="lora-fine-tuning/same-camera-new-lens.html"; LIK="did-ai-write-this/a-likely-story.html"
P["rows"]=[{"se":[H("rows","cam",title="Same Camera",n=12),KEEP("rows")],"max":[H("rows","cam",title="Same Camera",n=8)]},{"se":[H("rows","lik",title="A Likely Story",n=8),H("safari","live",path=CAM,near="conclusion",first="How the adapters",n=8)],"max":[H("safari","live",path=CAM,near="conclusion",first="How the adapters",n=4),H("rows","lik",title="A Likely Story",n=4)]},
 {"se":[H("safari","livelik",path=LIK,first="Most-visited",n=4)],"max":[]}]
def cmp(tag,side=False,n=24): return ([ROT("left")] if side else [])+[H("in",tag+"-in"),FILM(tag+"-film"),H("watch",tag+"-logo",n=2),H("watch",tag+"-tab",way="tab",n=2),CUT,H("loop",tag+"-l",way="logo",n=n,delays=[.1,.3,.5,2.0],secs=200),H("loop",tag+"-t",way="tab",n=n,delays=[.1,.3,.5,2.0],secs=200),KEEP(tag)]
P["compare"]=[ALL(lambda side: cmp("new",side,4)),ALL(lambda side: [SWAP("b67")]+cmp("old",side)),ALL(lambda side: [SWAP("tip")]+cmp("tip",side)+[H("article","tippage",n=8,delays=[.3,.8,2]),KEEP("tip2")])]
OLD=lambda side,n=20: [SWAP("b67")]+cmp("old",side,n)
TIP=lambda side,n=20: [SWAP("tip")]+cmp("tip",side,n)+[H("article","tippage",n=8,delays=[.3,.8,2]),KEEP("tip2")]
nofilm=lambda a:[x for x in a if x["do"] not in("film","cut")]
P["fourth"]=[{"duo":OPEN,**{q:nofilm(TIP(q=="mini")) for q in("se","max","mini")}},{"duo":FOLD,**{q:nofilm(OLD(q=="mini")) for q in("se","max","mini")}},{"duo":nofilm(TIP(False)),"se":turn()+EXTRA,"max":firsts()+EXTRA,"mini":calm(True)+[H("wheel","wheel",n=3),H("key","key",n=2)]}]
I=lambda duo=False: ([DUO(180)] if duo else [])+[w_LAUNCH,dict(do="i-home",name="i-default"),dict(do="i-style",name="i-dark",to="Dark"),dict(do="i-style",name="i-clear",to="Clear"),dict(do="i-style",name="i-tinted",to="Tinted",slide=[.02,.95]),dict(do="i-style",name="i-tinted2",to="Tinted",slide=[.6,.95]),dict(do="i-style",name="i-back",to="Default"),dict(do="i-switcher",name="i-switcher"),dict(do="i-spotlight",name="i-spotlight"),dict(do="i-settings",name="i-settings"),dict(do="i-list",name="i-list")]
w_LAUNCH={"do":"launch","name":"open","settle":3,"shot":False}
P["icon"]=[{"max":I(),"mini":I(),"duo":I(True)}]
def folds(tag): return [H("in",tag+"f0"),H("fold",tag+"open1",to=180,g=.2),H("in",tag+"f1",start=False),H("fold",tag+"shut1",to=0,g=.2),H("in",tag+"f2",start=False),H("fold",tag+"open2",to=180,g=.35),H("in",tag+"f3",start=False),H("fold",tag+"shut2",to=0,g=.35),H("in",tag+"f4",start=False),H("fold",tag+"open3",to=180,g=.05,way="tab"),DUO(0),KEEP(tag+"fold")]
def mid(tag,n=8,side=False): return [H("in",tag+"in"),H("turn",tag+"turn",n=n),H("turn",tag+"turntab",way="tab",n=4),H("quit",tag+"quit",n=4),H("quit",tag+"quittab",way="tab",n=3),H("hand",tag+"hand",n=4),KEEP(tag+"mid")]
SHORT=lambda tag,side=False,n=20: ([ROT("left")] if side else [])+[H("in",tag+"-in"),H("watch",tag+"-logo",n=2),H("watch",tag+"-tab",way="tab",n=2),H("loop",tag+"-l",way="logo",n=n,delays=[0,.3,.5,2.0],secs=200),H("loop",tag+"-t",way="tab",n=n,delays=[0,.3,.5,2.0],secs=200),KEEP(tag)]
P["fifth"]=[{"se":[SWAP("tip")]+mid("tip"),"max":[SWAP("tip")]+mid("tip"),"mini":[SWAP("tip")]+mid("tip",4)[:3]+[ROT("left")]+SHORT("tip")[0:],"duo":[SWAP("tip")]+mid("tip",4)[:4]+folds("tip")},
 {"se":[SWAP("b67")]+mid("old")+SHORT("old"),"max":[SWAP("b67")]+mid("old")+SHORT("old"),"mini":[ROT("portrait"),SWAP("b67")]+mid("old",4)[:3]+[ROT("left")]+SHORT("old"),"duo":[SWAP("b67")]+mid("old",4)[:4]+folds("old")},
 {"se":[SWAP("tip")]+SHORT("tip")+firsts()+EXTRA,"max":[SWAP("tip")]+SHORT("tip")+calm(),"mini":[ROT("left"),SWAP("tip")]+calm(True)+rest(True,8)[1:]+[H("wheel","wheel",n=3),H("key","key",n=2)],"duo":[SWAP("tip")]+SHORT("tip")+OPEN}]
def main40(side=False,n=40): return ([ROT("left")] if side else [])+[H("in","in"),H("loop","logo",way="logo",n=n,delays=[0,.5,2.0,.3],secs=330),H("loop","tab",way="tab",n=n if not side else 8,delays=[0,.5,2.0,.3],secs=330)]
def after(side=False): return [H("article","page",n=9,delays=[.3,.8,2]),H("finger","finger",n=4),H("finger","drag",drag=True,n=3),KEEP("main")]
P["main"]=[ALL(lambda side: main40(side)+after(side)),{"duo":OPEN,"se":firsts()+calm(),"max":firsts()+calm(),"mini":calm(True)+[H("wheel","wheel",n=3),H("key","key",n=2)]}]
P["sixth"]=[{"se":mid("tip"),"max":mid("tip"),"mini":mid("tip",4)[:3]+[ROT("left")]+SHORT("tip",n=8),"duo":mid("tip",4)[:4]+folds("tip")},
 {"se":[SWAP("b67")]+mid("old"),"max":[SWAP("b67")]+mid("old"),"mini":[ROT("portrait"),SWAP("b67")]+mid("old",4)[:3]+[ROT("left")]+SHORT("old",n=8),"duo":[SWAP("b67")]+mid("old",4)[:4]+folds("old")},
 {"se":SHORT("old",n=16)+firsts(),"max":SHORT("old",n=16)+firsts(),"mini":[H("wheel","wheel",n=3)],"duo":SHORT("old",n=12)}]
P["atonce"]=[ALL(lambda side: [H("in","once-in"),H("loop","once-logo",way="logo",n=40 if not side else 12,delays=[0],secs=230),H("loop","once-tab",way="tab",n=40 if not side else 4,delays=[0],secs=230)]),P["icon"][0]]
P["rows2"]=[{"se":[H("rows","cam",title="Same Camera",n=12)],"max":[H("rows","cam",title="Same Camera",n=12)]},
 {"se":[H("rows","lik",title="A Likely Story",n=8),H("safari","live",path=CAM,near="conclusion",first="How the adapters",n=6)],"max":[H("safari","live",path=CAM,near="conclusion",first="How the adapters",n=6),H("rows","lik",title="A Likely Story",n=8)]},
 {"se":[H("safari","livelik",path=LIK,first="Most-visited",n=6)],"max":[H("safari","livelik",path=LIK,first="Most-visited",n=6)]}]
T=lambda n,**k: dict(do="i-style",name="i-"+n,to="Tinted",**k)
P["tint"]=[{"max":[w_LAUNCH,T("blue",hue=[.132,.752,.637]),T("bluedark",tone=[.5,.941]),T("reddark",hue=[.637,.752,.86]),T("red",tone=[.336,.941]),T("green",hue=[.86,.752,.36]),dict(do="i-style",name="i-cleardark",to="Clear",tone=[.5,.941])],
 "mini":[w_LAUNCH,T("blue",hue=[.256,.685,.59]),T("bluedark",tone=[.5,.85]),T("reddark",hue=[.59,.685,.735]),T("red",tone=[.4,.85]),T("green",hue=[.735,.685,.41])]}]
RIM=[SWAP("rim"),w_LAUNCH,dict(do="i-home",name="i-rim"),dict(do="i-style",name="i-rimclear",to="Clear"),dict(do="i-style",name="i-rimback",to="Default")]
P["tint"].append({"max":RIM,"mini":RIM})
P["flicks"]=[{"se":[H("flicks","flicks",n=3,k=10)],"duo":[H("flicks","flicks",n=3,k=10)],**P["tint"][0]},
 {"se":[H("flicks","likely",title="A Likely Story",n=2,k=10)],"duo":[H("rows","lik",title="A Likely Story",n=5)],**P["tint"][1]},
 {q:[H("safari","live",path=CAM,near="conclusion",first="How the adapters",n=5),H("safari","livelik",path=LIK,first="Most-visited",n=5)] for q in("se","max")}]
P["flicks2"]=[{"se":[H("flicks","flicks",n=3,k=10)],"duo":[H("flicks","flicks",n=3,k=10)],"max":[H("rows","lik",title="A Likely Story",n=8)]},
 {"se":[H("safari","livelik",path=LIK,near="summary",first="Most-visited",n=6)],"max":[H("safari","livelik",path=LIK,near="summary",first="Most-visited",n=6)],"duo":[H("flicks","likely",title="A Likely Story",n=2,k=10)]}]
P["flicks3"]=[{"se":[H("flicks","flicks",n=3,k=10)],"duo":[H("flicks","likely",title="A Likely Story",n=3,k=10)],"max":[H("flicks","flicks",n=3,k=10)]},
 {"se":[H("rows","lik",title="A Likely Story",n=6)],"max":[H("rows","lik",title="A Likely Story",n=6)],"duo":[H("rows","cam",title="Same Camera",n=6)]}]
P["end"]=[{"end":[]}]
def write(rounds,out):
    os.makedirs(out,exist_ok=True)
    for i,r in enumerate(rounds,1):
        with open(out+"/%d.json"%i,"w") as f: f.write("{\n"+",\n".join('"%s": [\n%s\n]'%(k,",\n".join(json.dumps(x) for x in v)) for k,v in r.items())+"\n}\n")
if __name__=="__main__": write(P[sys.argv[1]],sys.argv[2])
