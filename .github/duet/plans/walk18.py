"""Brief 18: the whole app, build 66. python3 walk18.py PLAN OUTDIR. The experiments' steps come from walk14 and walk15 (the website's walks) and are turned into steps inside the app."""
import json,sys,os
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HERE)
import walk11f as w
class NS: pass
def load(n):
    d={"__file__":HERE+"/%s.py"%n,"__name__":n}; exec(compile(open(HERE+"/%s.py"%n).read(),n,"exec"),d); return d
Y=load("walk15"); y=NS(); y.__dict__.update(Y)
ID={1:"mirror-search",2:"human-or-machine",3:"grammar-trap",4:"stitched-movie",5:"where-the-light-begins"}
PATH={v:k for k,v in Y["PAGE"].items()}
# ---- a step of the website's walks as a step in the app ----
NATIVE={"rotate","duo","film","cut","home","wait","quit"}
def XP(i,n,**k):   # an experiment from the list of the tab Experiments
    return [w.ROOT,dict(w.tab("Experiments","e",shot=False),settle=1.0),w.T(n,id="experiment-"+ID[i],wait=5,settle=2.0,**k)]
def conv(steps,opener=XP):
    out=[]
    for s in steps:
        d=s.get("do"); q=dict(s)
        if d in("open","live","inapp"):
            i=PATH[s["path"]]
            if i==0: raise SystemExit("an essay cannot be opened by "+s["name"])
            out+=opener(i,s["name"],shot=bool(s.get("shot")))
            if s.get("list"): out.append({"do":"list","name":s["name"]+"-l","page":True,"settle":0})
        elif d in("url","insafari","chrome","words"): pass
        elif d=="bar":
            if "BackButton" in s.get("any",[]): out.append(dict(q,do="back",shot=bool(s.get("shot"))))
        elif d=="host":
            a=s["ask"].split(" ",1); out.append(dict(q,what=a[0],to=a[1] if len(a)>1 else "",shot=False))
        elif d=="app": out.append({"do":"openapp","in":"settings","name":s["name"],"settle":s.get("settle",1),"shot":False})
        elif d=="front": out.append(dict(q,shot=bool(s.get("shot"))))
        elif d=="lock": out.append({"do":"wlock","name":s["name"],"settle":s.get("settle",1),"shot":False})
        elif d=="unlock": out.append(dict(q,shot=False))
        elif d in NATIVE: out.append(dict(q,shot=bool(s.get("shot")))) if d!="quit" else out.append({"do":"terminate","name":s["name"],"settle":1,"shot":False})
        else: out.append(dict(q,page=True))
    return out
PG=lambda do,n,**k: dict({"do":do,"name":n,"page":True},**k)
AP=lambda do,n,**k: PG(do,n,app=True,**k)          # the whole app, its own bars and sheets too
LS=lambda n,**k: AP("list",n,**dict(dict(settle=0.2,shot=True),**k))
A_=[w.FRESH,w.LAUNCH("a-open",settle=4)]
pad_=w.pad_
P={}
# ---- job 1 ----
def careful(p="u"): return conv(y.all5(p,(3,3,3,3,3)))
def fast(): return conv(y.clumsy())
SETAPP={"do":"openapp","in":"settings","name":"other","settle":1,"shot":False}
FRONT=lambda n,**k: dict({"do":"front","name":n,"settle":1.2,"shot":True},**k)
LOCK={"do":"wlock","name":"lock","settle":4,"shot":False}; WAKE=[{"do":"wlock","name":"wake","settle":1,"shot":False},{"do":"unlock","name":"unlock","settle":1,"shot":False}]
def turns(): return conv(y.turns())
def MARK(n): return PG("mark","mark-"+n,**{"as":n,"settle":0})
def MOVED(n): return PG("moved",n+"-moved",**{"as":n,"settle":0})
def leave(ks=(1,2,3,4,5),secs=8):   # another app, the lock screen, the Home Screen: in the middle of each
    a=[]
    for i in ks:
        n="a%d"%i; a+=XP(i,n)+conv(y.MID[i])+[w.S(n+"-before",settle=.3),MARK(n),SETAPP,w.WAIT(secs),FRONT(n+"-app"),MOVED(n),LOCK]+WAKE+[FRONT(n+"-lock"),MOVED(n),{"do":"home","name":"home","settle":2,"shot":False},FRONT(n+"-home"),MOVED(n)]
    return a
P["first"]=[{"all":A_+careful()},{"all":fast()},{"all":turns()},{"all":leave()}]

# ---- job 2: the cards ----
E5=("mirror-search","human-or-machine","grammar-trap","stitched-movie","where-the-light-begins")
FEEL=lambda n,**k: w.newmenu(w.OPENP("2a",n,**k))
CONT=lambda n="cont",**k: w.B("Contents",n,**dict(dict(wait=3,settle=1.4,shot=False),**k))
SEEC=lambda i,n="see",pre="menu-",**k: dict({"do":"until","id":pre+i,"name":n,"max":14,"from":0.7,"to":0.45,"shot":False,"settle":0.5},**k)
SHUTX=lambda n,**k: w.B("Close",n,**dict(dict(wait=3,settle=1.6),**k))
SWB=lambda n: {"do":"back","name":n,"settle":1.8}
ESCX=lambda n: w.KEY(n,w.ESC,settle=1.8)
WAYS=(SHUTX,SWB,ESCX,SHUTX,SWB)
def incontents(pad=False):   # from Contents of the essay, each card, and three ways back
    a=FEEL("c-in")+[w.DOWN("d%d"%k,shot=False) for k in range(5)]+[w.NUDGE("c-place")]
    for k,i in enumerate(E5):
        n="c%d"%(k+1)
        a+=([] if pad else [CONT()])+[SEEC(i,pre="contents-")]+([LS(n+"-list")] if k in(0,4) else [])+[w.S(n+"-from",settle=.2),w.T(n+"-go",id="contents-"+i,wait=2,settle=2.6),PG("read",n+"-r",texts=[y.HEAD[k+1]]),WAYS[k](n+"-back")]
    return a+[w.ROOT]
CTX2=("home","gallery","essay","search")
def inmenu():
    a=[]
    for c,ks in (("home",(0,1,2,3,4)),("latest",(3,)),("gallery",(1,)),("essay",(2,4)),("search",(0,)),("about",(3,))):
        for k in ks:
            n="m-%s%d"%(w.SH[c],k+1); a+=w.ctx(c,n)+[w.S(n+"-place",settle=.3),w.MENU()]+[SEEC(E5[k])]+([LS(n+"-list")] if c=="home" and k in(0,4) else [])+[w.S(n+"-from",settle=.2),w.T(n+"-go",id="menu-"+E5[k],wait=2,settle=2.8),WAYS[k](n+"-back")]
    return a+[w.ROOT]
def more():     # Load more pushes them down; pressed twice; a card where Load more stood
    a=[w.ROOT]+w.H()+[w.MENU("lm-top",shot=True),SEEC("more",id="menu-more"),LS("lm-before"),w.T("lm-more",id="menu-more",wait=2,settle=.2),w.S("lm-1",settle=.5),LS("lm-after"),SEEC(E5[4]),LS("lm-low"),w.T("lm-go",id="menu-"+E5[4],wait=2,settle=2.6),SHUTX("lm-back"),w.MENU("lm-again",shot=True),w.B("Close","x",wait=2,settle=1,shot=False)]
    a+=[w.MENU(),SEEC("more",id="menu-more"),AP("spot","sp",**{"as":"more","id":"","has":"Load more","type":"button"}),AP("seq","lm-twice",taps=[{"spot":"more","at":0},{"spot":"more","at":.18}],settle=.3,shot=True),w.S("lm-twice2",settle=1.6),w.ROOT]
    a+=[w.MENU(),SEEC("more",id="menu-more"),AP("spot","sp",**{"as":"more","has":"Load more","type":"button"}),AP("seq","lm-twice3",taps=[{"spot":"more","at":0},{"spot":"more","at":.45}],settle=1.8,shot=True),w.ROOT]
    return a
def clumsycards():
    G=lambda n,**k: [w.MENU(),SEEC(E5[4])]
    M=y.HEAD
    a=[w.ROOT]+w.H()
    a+=G("")+[AP("twice","q-two",has=M[2],type="button",gapp=.12,settle=2.8,shot=True),SHUTX("q-two-back"),w.S("q-two-after",settle=.6),w.ROOT]
    a+=G("")+[AP("seq","q-both",taps=[{"has":M[1],"type":"button","at":0},{"has":M[3],"type":"button","at":.05}],settle=2.8,shot=True),SHUTX("q-both-back"),w.S("q-both-after",settle=1),w.ROOT]
    a+=G("")+[AP("dragfrom","q-scroll",has=M[4],type="button",dy=150,secs=.3,settle=1.2,shot=True),AP("hold","q-hold",has=M[4],type="button",seconds=1.5,settle=2.6,shot=True),SHUTX("q-hold-back"),w.ROOT]
    a+=G("")+[AP("dragfrom","q-off",has=M[4],type="button",dx=0,dy=-110,secs=.6,rest=.4,hold=.2,settle=1.2,shot=True),w.ROOT]
    return a
SPK=lambda n: AP("speak",n,settle=0)
def spoken(): return FEEL("v-in",shot=False)+[w.DOWN("d",shot=False),w.NUDGE("nn",shot=False),CONT(),SEEC(E5[4],pre="contents-"),SPK("v-contents"),AP("vo","v-vo",label=y.HEAD[3],settle=2.6,shot=True),SHUTX("v-back"),w.ROOT]+w.H()+[w.MENU(),SPK("v-menu"),SEEC(E5[4]),SPK("v-menu2"),w.ROOT]
def sizes(ts=("extra-extra-extra-large","accessibility-medium","accessibility-extra-extra-extra-large"),pad=False,turn=False):
    a=[]
    for t in ts:
        n="z%d"%(ts.index(t)+1)
        a+=[w.ROOT,w.HOST("textsize",t),w.WAIT(1)]+w.H()+[w.MENU(n+"-menu",shot=True),dict(SEEC(E5[0]),max=30),w.S(n+"-menu-a"),dict(SEEC(E5[4]),max=20),LS(n+"-menu-b"),w.T(n+"-menu-go",id="menu-"+E5[4],wait=2,settle=2.6),SHUTX(n+"-menu-back",shot=False),w.ROOT]
        a+=[dict(q) for q in FEEL(n+"-essay")]+[w.DOWN("d",shot=False),w.NUDGE("nn",shot=False),CONT(n+"-cont",shot=True),dict(SEEC(E5[0],pre="contents-"),max=25),w.S(n+"-cont-a"),dict(SEEC(E5[4],pre="contents-"),max=12),LS(n+"-cont-b"),w.T(n+"-cont-go",id="contents-"+E5[1],wait=2,settle=2.6),SHUTX(n+"-cont-back"),w.ROOT]
    return a+[w.HOST("textsize","large")]
def sidecards(): return [w.ROOT,w.ROT("left","tl",shot=False)]+[w.MENU("s-menu",shot=True),SEEC(E5[4]),LS("s-menu-l"),w.T("s-go",id="menu-"+E5[4],wait=2,settle=2.8),SHUTX("s-back"),w.ROT("portrait","s-up")]
P["cards"]=[{"se":A_+incontents(),"max":A_+incontents(),"duo":A_+incontents(),"ipad":pad_(A_+incontents(True))},
 {"se":inmenu()+more(),"max":inmenu()+clumsycards(),"duo":more()+clumsycards()+sidecards(),"ipad":pad_(inmenu()+more())},
 {"se":sizes(),"max":spoken()+sidecards()+sizes(),"duo":sizes(),"ipad":pad_(sizes(pad=True)+spoken()+sidecards())}]

# ---- job 3: the soft press, and the widget ----
FG,F_=w.FG,w.F_
def one_(n,shut=None,rd=(),quick=True,**q):   # one button under every kind of finger
    sp=dict(q,web=True); R=[w.RE("r",**sp)]; back=list(shut or [])
    READ=[PG("read",n+"-read",texts=list(rd))] if rd else []
    F=lambda up,**k: dict(dict(sp,down=0,up=up),**k)
    a=R+[w.S(n+"-rest",settle=.3)]+READ
    a+=[FG(n+"-hold",[F(1.3)],mid=.6),w.S(n+"-held",settle=.3)]+READ+back
    a+=R+[FG(n+"-off",[F(1.6,dy=150,slide=.5)],mid=.5),w.S(n+"-offed",settle=.3)]+READ
    a+=R+[PG("dragfrom",n+"-scroll",dy=-170,secs=.25,settle=1.2,shot=True,**q)]+READ
    if quick: a+=R+[PG("twice",n+"-twice",gapp=.14,settle=1.6,shot=True,**q)]+READ+back
    return a
def likely(p=""):
    a=w.newmenu(w.OPENP("4",p+"l-in",shot=False))
    a+=one_(p+"pa",rd=("Passage A","Passage B"),label="Passage A",type="button")+one_(p+"sure",rd=("Sure","Not sure"),label="Sure",type="button")
    a+=one_(p+"run",rd=("Run Pangram",),has="Run Pangram on Passage A",type="button")+one_(p+"twain",has="Separate Twain",type="button")
    a+=one_(p+"hum",has="Humanize Passage A",type="button")+one_(p+"next",label="Next move",type="button")+[w.RE("r",label="Show all moves",web=True),w.T(p+"all",label="Show all moves",web=True,wait=2,settle=2)]
    return a+[w.ROOT]
SHUTP=[w.T("sc",id="share-close",wait=2,settle=1,shot=False)]
def foot(i="8",p="",rows=("Sources",)):
    a=w.newmenu(w.OPENP(i,p+"f-in",shot=False))+[w.END("ff",45,shot=False,settle=1.5)]
    a+=one_(p+"share",shut=SHUTP,has="Share this article",type="button")
    for r in rows: a+=one_(p+"ap",rd=("Close",r),has=r,type="button")
    return a+one_(p+"load",has="Load more",type="button",quick=False)+[w.ROOT]
def tryagain():
    a=[w.LAUNCH("t-open","-uiTestingForce","NOLOAD",settle=4)]+w.newmenu(w.OPENP("8","t-in"))+[w.WAIT(34),w.S("t-line")]
    return a+[FG("t-off",[dict(label="Try again",type="button",down=0,up=1.6,dy=150,slide=.5)],mid=.5),w.S("t-offed"),FG("t-hold",[dict(label="Try again",type="button",down=0,up=1.3)],mid=.6),w.S("t-later",settle=3),w.ROOT,w.LAUNCH("t-end",settle=3)]
def still_(): return [w.QUIT("q"),w.HOST("motion","reduced"),w.LAUNCH("rm",settle=4)]+foot("8","m")+likely("m")+[w.HOST("motion","full")]
import walk13 as g
def widget(sizes,pad=False):
    a=[w.LAUNCH("wi-open",settle=4),g.TODAY("wi-gallery0")]+[g.ADD(k,"wi-add%d"%k,stay=1.5,see=k==sizes[0]) for k in sizes]+[g.LISTW("wi-list"),g.TODAY("wi-gallery")]
    for k in sizes: a+=[w.QUIT("q"),g.TAP(k,"wi-tap%d"%k),g.CLOSE("wi-close%d"%k)]
    return a
P["press"]=[{"se":A_+likely(),"max":A_+foot(),"mini":pad_(A_+likely()),"duo":A_+foot()},
 {"se":foot("8")+tryagain(),"max":likely()+tryagain(),"mini":pad_(foot())+tryagain(),"duo":still_()},
 {"se":[w.FRESH]+widget([0,1]),"max":[w.FRESH]+widget([0,1,2]),"mini":pad_([w.FRESH]+widget([0,1,2,3])),"duo":[]}]
def write(name,out,live=False):
    R=P[name]; os.makedirs(out,exist_ok=True)
    for f in os.listdir(out): os.remove(out+"/"+f)
    for i,d in enumerate(R+([] if live else [{"end":[]}]),1): json.dump(d,open(f"{out}/{i}.json","w"),indent=0,ensure_ascii=False)
    print([{k:len(v) for k,v in r.items()} for r in R])
if __name__=="__main__": write(sys.argv[1],sys.argv[2],"live" in sys.argv)
