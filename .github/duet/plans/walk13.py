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
if __name__=="__main__":
    R=P[sys.argv[1]]; out=sys.argv[2]; os.makedirs(out,exist_ok=True)
    for f in os.listdir(out): os.remove(out+"/"+f)
    for i,d in enumerate(R+[{"end":[]}],1): json.dump(d,open(f"{out}/{i}.json","w"),indent=0)
    print([{k:len(v) for k,v in r.items()} for r in R])
