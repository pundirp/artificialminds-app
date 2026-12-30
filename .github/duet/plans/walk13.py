"""Brief 13, job 1: the Still Point widget on a Home Screen. python3 walk13.py PLAN OUTDIR
A round can hold "boot": {device: zone}, and then that simulator starts anew in that time zone first (zone.py)."""
import json,sys,os; sys.path.insert(0,__file__.rpartition('/')[0] or '.')
def V(do,n,**k): return dict({"do":do,"name":n,"settle":0.3,"shot":False},**k)
LAUNCH=lambda n="open",*a,**k: dict({"do":"launch","name":n,"args":list(a),"settle":3,"shot":False},**k)
QUIT={"do":"terminate","name":"quit","settle":1,"shot":False}
HOST=lambda what,to,n=None: {"do":"host","what":what,"to":to,"name":n or what,"shot":False,"settle":0.3}
READ=lambda n: HOST("group","read",n)
CLOCK=lambda n="clock": V("wclock",n)
WAITM=lambda after,n="wait": V("wuntil",n,after=after)
ADD=lambda k,n,**o: V("wadd",n,size=k,**dict(dict(shot=True),**o))
LISTW=lambda n,**o: V("wlist",n,**o)
TODAY=lambda n,**o: V("wtoday",n,**dict(dict(shot=True,settle=1.2),**o))
TAP=lambda k,n,**o: V("wtap",n,size=k,**dict(dict(shot=True,settle=1.5),**o))
REM=lambda k,n,**o: V("wremove",n,size=k,**dict(dict(shot=True),**o))
LOOK=lambda n,*to,**o: V("wlook",n,to=list(to),**o)
HOME={"do":"whome","name":"home","shot":False,"settle":0.5}
S=lambda n,**k: dict({"do":"shot","name":n,"settle":1},**k)
WAIT=lambda t: {"do":"wait","seconds":t,"name":"w","shot":False,"settle":0}
ROT=lambda to,n,**k: dict({"do":"rotate","to":to,"name":n,"settle":2,"shot":False},**k)
CLOSE=lambda n,**k: dict({"do":"tap","id":"viewer-close","name":n,"wait":2,"settle":1.5},**k)
P={}
# the first day, one midnight, a restart, and two other time zones. No code of the app or of its widget is changed.
def early(sizes,see=True): return [CLOCK("c0"),LAUNCH("a-open"),READ("a-before"),TODAY("a-gallery0")]+[ADD(k,"a-add%d"%k,see=see and i==0) for i,k in enumerate(sizes)]+[READ("a-begun"),LISTW("a-day1"),TODAY("a-gallery1")]
P["first"]=[
 {"boot":{"se":"mid+8","max":"mid+8","mini":"mid+8"},
  "se":early([0,1])+[QUIT,WAITM(8),LISTW("b-midnight"),TODAY("b-gallery2")],
  "max":[CLOCK("c0"),LAUNCH("a-open"),TODAY("a-gallery0"),QUIT,WAITM(-75),ADD(0,"a-late",stay=1),CLOCK("c1"),READ("a-begun"),WAITM(-4),HOME,dict(S("a-before"),**{"in":"springboard"}),WAITM(6),LISTW("b-midnight",pages=2),TODAY("b-gallery2")],
  "mini":early([0,3])+[TODAY("a-open-gallery"),WAITM(5),TODAY("b-open-gallery",go=False),LISTW("b-midnight"),TODAY("b-gallery2")]},
 {"boot":{"se":"same","max":"same@-180","mini":"same"},
  "all":[CLOCK("c2"),LISTW("c-restart"),READ("c-read"),TODAY("c-gallery")]},
 {"boot":{"max":"same@+180","se":"same@-180"},
  "all":[CLOCK("c3"),LISTW("d-restart"),READ("d-read"),TODAY("d-gallery"),TAP(0,"d-tap"),CLOSE("d-close")]}]
# all 99 posters in the widget's own view, at the sizes that the devices give it (the branch duet/w13-sheets)
def SHEET(n,kind,size,**o): return [LAUNCH("sh-"+n,"-uiTestingWidgets","-duetSheet",kind+":"+size),V("wsheet",n,**o)]
P["sheets"]=[{"ipad":SHEET("ipad-small","small","170x170")+SHEET("ipad-medium","medium","378.5x170")+SHEET("ipad-large","large","378.5x378.5")+SHEET("ipad-wide","wide","795x378.5")
  +SHEET("mini-small","small","141x141")+SHEET("mini-medium","medium","305.5x141")+SHEET("mini-large","large","305.5x305.5")+SHEET("mini-wide","wide","634.5x305.5")},
  {"ipad":SHEET("se-small","small","146x146")+SHEET("se-medium","medium","319x146")+SHEET("se-large","large","319x318")+SHEET("max-large","large","364x382")+SHEET("max-medium","medium","364x170")+SHEET("duo-medium","medium","334x158")}]
import walk11f as w
# days of 75 seconds (the branch duet/w13-fast): ten midnights with the app closed and no connection, and what a first day can meet
BASE=int(os.environ.get("BASE","0")); DAY=75
FAST=lambda k,after,n="day": V("wuntil",n,base=BASE,day=DAY,k=k,after=after)
FCLOCK=lambda n: dict(CLOCK(n),base=BASE,day=DAY)
def away(sizes,days=10,pages=2):
    a=[LAUNCH("a-open"),HOST("net","none","plane"),QUIT,FAST(1,3)]+[ADD(k,"a-add%d"%k,stay=1) for k in sizes]+[FCLOCK("a-c"),LISTW("a-day0",pages=pages),READ("a-begun")]
    for i in range(1,days+1): a+=[FAST(1,9),FCLOCK("d%02d-c"%i),LISTW("d%02d"%i,pages=pages,crop=i in(1,days))]
    return a+[LAUNCH("e-open"),FCLOCK("e-c"),TODAY("e-gallery"),LISTW("e-list",pages=pages)]
SWAP=lambda to,n,fresh=False: {"do":"swap","to":to,"fresh":fresh,"name":n,"shot":False,"settle":2}
def firsts():
    a=[LAUNCH("a-open"),QUIT,FAST(1,3),ADD(0,"a-add",stay=1),READ("a-read"),FCLOCK("a-c"),LISTW("a-list",pages=1),TODAY("a-gallery"),QUIT]
    a+=[FAST(1,9),FCLOCK("b-c"),LISTW("b-list",pages=1),TODAY("b-gallery"),QUIT]
    a+=[FAST(1,5),ADD(1,"c-add-second",stay=2),FCLOCK("c-c"),LISTW("c-list",pages=1),READ("c-read"),QUIT]
    a+=[FAST(1,5),REM(0,"d-off0",see=True),REM(1,"d-off1"),LISTW("d-none",pages=1),QUIT,FAST(1,5),ADD(2,"e-back",stay=2),FCLOCK("e-c"),LISTW("e-list",pages=2),TODAY("e-gallery"),QUIT]
    a+=[FAST(1,3),SWAP("this","f-new",True),HOME,LISTW("f-gone",pages=2),LAUNCH("f-open"),READ("f-read"),TODAY("f-gallery0"),ADD(0,"f-add",stay=2),FCLOCK("f-c"),LISTW("f-list",pages=2),READ("f-read2"),TODAY("f-gallery"),QUIT]
    return a+[FAST(1,9),FCLOCK("g-c"),LISTW("g-list",pages=2),TODAY("g-gallery"),QUIT]
P["fast"]=[{"pro":away([0,1,2]),"ipad":away([2,3]),"se":firsts()}]
# from build 65 with its old widget on the Home Screen
def update(sizes,wait=0): return [CLOCK("c0"),SWAP("old","a-old",True),LAUNCH("a-open",settle=5)]+[ADD(k,"a-add%d"%k,see=k==0) for k in sizes]+[LISTW("a-old-list"),TODAY("a-old-gallery"),QUIT,SWAP("this","b-new"),WAIT(12),LISTW("b-list"),READ("b-read"),WAIT(25),LISTW("b-list2"),READ("b-read2"),TODAY("b-gallery"),TAP(0,"b-tap"),CLOSE("b-close"),QUIT,CLOCK("b-c"),WAITM(9),LISTW("c-list"),TODAY("c-gallery")]
P["update"]=[{"boot":{"pro":"mid+10","mini":"mid+10","se":"mid+10"},"pro":update([0,1]),"mini":update([0,1]),"se":update([0,1])}]
# a tap, from every state of the app
STATE=("closed","home","latest","gallery","experiments","essay","essayclosed","experiment","search","about","menu","settings","picture","share")
def go(st,n):
    if st=="closed": return [w.ROOT,w.tab("Home","t",shot=False),QUIT]
    if st in("home","latest","gallery","experiments","essay","experiment","search","about"): return w.ctx(st,n)
    if st=="essayclosed": return w.ctx("essay",n)+[HOME,WAIT(1),QUIT]
    if st=="menu": return w.ctx("latest",n)+[w.MENU()]
    if st=="settings": return w.ctx("essay",n)+[w.MENU(),w.T("st",id="menu-settings",wait=2,settle=1.6,shot=False)]
    if st=="picture": return w.ctx("gallery",n)+[w.DOWN("d",shot=False),w.DOWN("d",shot=False),dict(w.XY(0.3,0.5,n+"-other"),settle=2.2)]
    if st=="share": return w.ctx("essay",n)+[w.B("Share","sh",settle=1.6,wait=2,shot=False)]
def tapset(k,states,pad=False,back="close"):
    a=[]
    for st in states:
        n="t%d-%s"%(k,st); leave={"close":CLOSE(n+"-back"),"pull":{"do":"drag","x1":0.5,"y1":0.4,"x2":0.5,"y2":0.85,"seconds":0.25,"hold":0,"name":n+"-back","settle":1.8}}[back]
        a+=go(st,n)+[S(n+"-from",settle=0.4),TAP(k,n)]+[leave]+w.WHERE(n+"-back")
    return a+[w.ROOT]
SOME=("closed","essay","picture")
def tapdev(sizes,full_,pad=False):
    a=[w.FRESH,LAUNCH("a-open",settle=4)]+[ADD(k,"a-add%d"%k,stay=1.5) for k in sizes]+[LISTW("a-list")]
    a+=tapset(full_,STATE)
    for k in sizes:
        if k!=full_: a+=tapset(k,SOME,back="pull")
    return w.pad_(a) if pad else a
P["taps"]=[{"max":tapdev([0,1,2],1),"se":tapdev([0,1,2],0),"mini":tapdev([0,1,2,3],2,True),"ipad":tapdev([0,1,2,3],3,True)}]
# Home Screens: plain, dark, clear, tinted, small and large icons, two wallpapers, and the pictures whose words stand nearest to their ground
PICK=lambda i,n: [HOST("pick",i,"pick-"+n),LAUNCH("pl"),HOME,WAIT(4)]
def looks(sizes,pages=2,wall=True):
    a=[LAUNCH("a-open"),HOST("net","none","plane"),QUIT]+[ADD(k,"a-add%d"%k,stay=1) for k in sizes]
    L=lambda n: LISTW(n,pages=pages)
    a+=PICK("held-up-to-the-window","held")+[READ("a-read"),L("held-plain"),LOOK("k-dark","Dark",see=True),L("held-dark"),LOOK("k-clear","Clear",see=True),L("held-clear")]
    a+=PICK("the-sea-as-i-know-it","sea")+[L("sea-clear")]+PICK("black-noon","noon")+[L("noon-clear"),LOOK("k-tint","Tinted",see=True),L("noon-tinted")]+PICK("held-up-to-the-window","held2")+[L("held-tinted")]
    a+=[LOOK("k-big","Default","Large"),L("held-large")]
    if wall: a+=[HOST("media","busy"),V("wwall","busy"),L("held-busy"),LOOK("k-clear2","Clear"),L("held-busy-clear"),HOST("media","quiet"),V("wwall","quiet"),L("held-quiet-clear"),LOOK("k-def","Default","Small"),L("held-quiet")]
    return a
P["looks"]=[{"pro":looks([0,1,2]),"ipad":looks([0,1,3]),"se":looks([1,0])}]
# the words on a clear and on a tinted Home Screen, picture after picture: an iPad mini has the smallest widgets
EDGE=[("suds","suds"),("thread","one-thread-of-quiet"),("lip","the-lip-of-the-far-field"),("meridian","the-black-meridian")]
def clear(sizes,ids,pages=2):
    a=[LAUNCH("a-open"),HOST("net","none","plane"),QUIT]+[ADD(k,"a-add%d"%k,stay=1) for k in sizes]
    for n,i in EDGE: a+=PICK(i,n+"-p")+[LISTW(n+"-plain",pages=pages)]
    a+=PICK(ids[0][1],ids[0][0])+[LISTW(ids[0][0]+"-plain",pages=pages),LOOK("k-clear","Clear",see=True),LISTW(ids[0][0]+"-clear",pages=pages)]
    for n,i in ids[1:]: a+=PICK(i,n)+[LISTW(n+"-clear",pages=pages)]
    return a+[LOOK("k-tint","Tinted"),LISTW(ids[-1][0]+"-tinted",pages=pages)]
CIDS=[("held","held-up-to-the-window"),("suds","suds"),("thread","one-thread-of-quiet"),("bell","what-the-small-bell-kept"),("stones","the-stones-go-under-at-a-hands-depth"),("night","where-the-night-wears-thin"),("crowd","what-the-crowd-agrees-to"),("mirror","what-the-mirror-sees-when-you-leave")]
P["clear"]=[{"mini":clear([0,1,2],CIDS),"se":clear([0,2],CIDS),"duo":clear([0,1],CIDS[:4],pages=3)}]
# the list where people add widgets, right after the app was installed and again; the words Still Point; every size turned over
def lists(n):
    a=[LAUNCH("a-open"),QUIT]
    a+=[ADD(k,"l1-%d"%k,only=True,watch=10 if k==0 else None,see=True) if k==0 else ADD(k,"l1-%d"%k,only=True) for k in range(n)]
    a+=[ADD(0,"l2",only=True,watch=6),ADD(0,"l3-word",only=True,words="Still Point",see=True),SWAP("this","new",True),ADD(0,"l4-never-opened",watch=12,see=True),LISTW("l4-home"),READ("l4-read"),ADD(n-1,"l5-last"),LISTW("l5-home")]
    return a
P["lists"]=[{"se":lists(3),"pro":lists(3),"ipad":lists(4)}]
# the sizes on their Home Screens, upright and on a side, the Duo closed and open; what VoiceOver finds; StandBy
import layouts
# how long a widget stands empty after the Home Screen's color is changed: this build, then build 65 as the measure; large icons, two wallpapers
def sw(n,cols,times=10):
    a=[]
    for i,c in enumerate(cols): a+=[LOOK("%s%d-%s"%(n,i,c.lower()),c,quick=True),V("wwatch","%s%d-w"%(n,i),times=times)]
    return a
def switch(sizes,old,wall):
    a=[LAUNCH("a-open"),HOST("net","none","plane"),QUIT]+[ADD(k,"a-add%d"%k,stay=1) for k in sizes]+[LISTW("a-list",pages=2)]
    a+=sw("n",("Clear","Default","Clear","Dark","Tinted","Default"))
    a+=[LOOK("big","Default","Large app icons",see=True),LISTW("big-list",pages=2),LOOK("small","Default","Small app icons")]
    a+=[HOST("media","busy"),V("wwall","busy"),LISTW("busy-list",pages=2),HOST("media","quiet"),V("wwall","quiet"),LISTW("quiet-list",pages=2)] if wall else []
    return a+[SWAP("old","o-old",True),LAUNCH("o-open",settle=5),QUIT]+[ADD(k,"o-add%d"%k,stay=1) for k in old]+[LISTW("o-list",pages=2)]+sw("o",("Clear","Default","Clear","Default"))
P["switch"]=[{"ipad":switch([0,1,2,3],[0,1,2],True),"mini":switch([0,1,2],[0,1,2],False),"pro":switch([0,1,2],[0,1,2],True)}]
ELS=lambda n: dict(S(n,settle=0.5),**{"in":"springboard","dump":True,"all":True})
def four(sizes,pages=3): return [LAUNCH("a-open"),HOST("net","none","plane"),QUIT]+[ADD(k,"a-add%d"%k,stay=1) for k in sizes]+PICK("eight-hundred-years-on-one-stone","stone")
def sides(pages=3): return [LISTW("up",pages=pages),HOME,ELS("els"),ROT("left","tl"),WAIT(2),LISTW("side",pages=pages),HOST("pick","it-will-not-be-filled","p2"),LAUNCH("pl"),HOME,WAIT(3),LISTW("side2",pages=pages),TAP(0,"side-tap"),CLOSE("side-close"),ROT("portrait","tp"),WAIT(2),LISTW("up2",pages=pages)]
def standby(): return [LISTW("up"),HOME,ELS("els"),ROT("left","tl"),V("wlock","lock"),WAIT(6),dict(S("sb-1"),**{"in":"springboard"}),WAIT(12),dict(S("sb-2"),**{"in":"springboard"}),V("wlock","lock2"),WAIT(4),dict(S("sb-3"),**{"in":"springboard"}),ROT("portrait","tp")]
def duo_(): return [LISTW("closed"),{"do":"duo","degrees":180,"name":"unfold","settle":3,"shot":False},LISTW("open"),TAP(1,"open-tap"),CLOSE("open-close"),HOME,ROT("left","tl"),WAIT(2),LISTW("open-side"),ROT("portrait","tp"),{"do":"duo","degrees":0,"name":"fold","settle":3,"shot":False},LISTW("closed-again")]
P["turn"]=[{"ipad":four([0,1,2,3])+sides(4),"mini":four([0,1,2,3])+sides(4),"duo":four([0,1,2])+duo_(),"max":four([0,1,2])+standby()}]
# the open Duo takes no finger on its Home Screen here: so the page is chosen while it is closed, and then it is opened
UNF=lambda n,d: {"do":"duo","degrees":d,"name":n,"settle":3,"shot":False}
SEE=lambda n: V("wwatch",n,times=2,gap=2)
def duopen(): return [LISTW("closed"),V("wpage","t"),SEE("one-closed"),UNF("u",180),SEE("one-open"),ROT("left","tl"),WAIT(2),SEE("one-side"),ROT("portrait","tp"),WAIT(2),UNF("f",0),SEE("one-again"),V("wpage","t"),SEE("two-closed"),UNF("u",180),SEE("two-open"),ROT("left","tl"),WAIT(2),SEE("two-side"),ROT("portrait","tp"),UNF("f",0),LISTW("closed-end")]
P["duopen"]=[{"duo":four([0,1,2])+duopen()}]
if __name__=="__main__":
    R=P[sys.argv[1]]; out=sys.argv[2]; os.makedirs(out,exist_ok=True)
    for f in os.listdir(out): os.remove(out+"/"+f)
    for i,d in enumerate(R+[{"end":[]}],1): json.dump(d,open(f"{out}/{i}.json","w"),indent=0)
    print([{k:len(v) for k,v in r.items()} for r in R])
