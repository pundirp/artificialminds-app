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
    return [w.ROOT,dict(w.tab("Experiments","e",shot=False),settle=1.0)]+([{"do":"drag","y1":.7,"y2":.45,"seconds":.5,"hold":.2,"name":"up","settle":.6,"shot":False}] if i>2 else [])+[w.T(n,id="experiment-"+ID[i],wait=5,settle=2.0,**k)]
def conv(steps,opener=XP,side=False):
    out=[]
    for s in steps:
        d=s.get("do"); q=dict(s)
        if d=="rotate": side=s.get("to")!="portrait"
        if str(s.get("name","")).endswith("w4") and "am reading" in str(s.get("label")): q["label"]=y.WORDS[3]      # the fourth of the four words
        if d=="line" and side: q["plain"]=True      # a raw finger lands elsewhere while the device lies on its side (WALK-14); XCTest's own does not
        if d=="line" and s.get("name") in("b2","r2"): q["plain"]=True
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
def one_(n,shut=None,rd=(),quick=True,still=False,**q):   # one button under every kind of finger
    sp=dict(q,web=True); R=[w.WAIT(.4)] if still else [w.RE("r",**sp)]; back=list(shut or [])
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
    a+=one_(p+"pa",rd=("Passage A","Passage B"),label="Passage A",type="switch")+one_(p+"sure",rd=("Sure","Not sure"),label="Sure",type="switch")
    a+=one_(p+"run",rd=("Run Pangram",),has="Run Pangram on Passage A",type="button")+one_(p+"twain",has="Separate Twain",type="button")
    a+=one_(p+"hum",has="Humanize Passage A",type="button")+one_(p+"next",label="Next move",type="button")+[w.RE("r",label="Show all moves",web=True),w.T(p+"all",label="Show all moves",web=True,wait=2,settle=2)]
    return a+[w.ROOT]
SHUTP=[w.T("sc",id="share-close",wait=2,settle=1,shot=False)]
def foot(i="8",p="",rows=("Sources",)):
    a=w.newmenu(w.OPENP(i,p+"f-in",shot=False))+[w.END("ff",45,shot=False,settle=1.5)]
    a+=one_(p+"share",shut=SHUTP,has="Share this article",still=True)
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
def shareonly(i="4",p="s"): return w.newmenu(w.OPENP(i,p+"-in",shot=False))+[w.END("ff",45,shot=False,settle=1.5)]+one_(p+"share",shut=SHUTP,has="Share this article",still=True)
P["mix4"]=[{"max":A_+shareonly()+likely(),"mini":pad_(A_+shareonly())+foot("8","n"),"duo":[w.QUIT("q"),w.HOST("motion","reduced")]+A_+shareonly()+likely("m")+[w.HOST("motion","full")]},
 {"max":[w.FRESH]+widget([0,1,2]),"mini":[],"duo":tryagain()}]
def quiz(p=""): return w.newmenu(w.OPENP("4",p+"z-in",shot=False))+one_(p+"pa",rd=("Passage A","Passage B"),label="Passage A",type="switch")+one_(p+"sure",rd=("Sure","Not sure"),label="Sure",type="switch")
def heldnext(p="hn"):
    a=[]
    for j in (1,2,3): a+=[w.RE("r",label="Next move",web=True),FG(p+"%d"%j,[dict(label="Next move",type="button",web=True,down=0,up=1.3)],mid=.6),w.S(p+"%d-after"%j,settle=1.2),PG("read",p+"%d-read"%j,texts=["Next move","2023"]),w.T(p+"%d-tap"%j,label="Next move",web=True,wait=2,settle=1.6,shot=True)]
    return a+[w.ROOT]
P["mix5"]=[{"se":A_+quiz()+heldnext()+inmenu(),"mini":pad_(A_+quiz()+heldnext())+tryagain(),"ipad":pad_(A_+inmenu()+more())},
 {"se":[w.FRESH]+widget([0,1]),"mini":pad_([w.FRESH]+widget([0,1,2,3])),"ipad":pad_(spoken()+sidecards())},
 {"se":foot("8")+tryagain(),"mini":[],"ipad":pad_(sizes(pad=True))}]
# ---- job 4: the whole app once more ----
def sidetype():   # step 7 with the phone on its side from the start: is what one types in sight?
    a=[]
    for j in (1,2,3): a+=XP(1,"st%d"%j)+conv([y.T("s","Start",settle=1)]+y.steps1(6))+[w.ROT("left","st%d-side"%j,shot=False)]+conv([y.T("st%d-field"%j,type="field",settle=1.5,shot=True),y.V("type","st%d-t"%j,text="Half a line",settle=1.2,shot=True),y.V("type","st%d-t2"%j,text=" and then the rest of what I found when I looked",settle=1.2,shot=True)],side=True)+[w.ROT("portrait","st%d-up"%j)]
    return a+[w.ROOT]
def article(i,first=False):   # opened, read a little, left, opened again (the place kept), to its end, left, opened again
    n="a"+i; o=lambda m,**k: w.newmenu(w.OPENP(i,m,**k))
    return o(n+"-top")+[w.DOWN(n+"-d%d"%k,shot=False,settle=1.2) for k in range(4)]+[w.NUDGE(n+"-place",settle=1),w.ROOT]+o(n+"-kept")+[w.END(n+"-end",45,settle=1.8),w.ROOT]+o(n+"-again")+[w.ROOT]
def tabsplace():   # every tab scrolled, left for the next, and come back to
    a=[w.ROOT]
    for t in ("Home","Latest","Gallery","Experiments"): a+=[w.tab(t,"tb-"+t.lower(),settle=1.8),w.DOWN("d",shot=False),w.DOWN("tb-"+t.lower()+"-low",settle=1.2)]
    for t in ("Home","Latest","Gallery","Experiments"): a+=[w.tab(t,"tb-"+t.lower()+"-back",settle=1.5)]
    return a+[w.tab("Home","h",shot=False)]
LONGQ="a very long question about whether an artificial mind can look inside itself and find somebody there who is doing the looking while it reads this sentence to the end and then goes on reading"
def searches():
    a=[]
    for n,q in (("word","thermostat"),("xp","grammar"),("xp2","blinks"),("none","zzyzx"),("long",LONGQ),("odd","  \u201cwho?\u201d  ")):
        a+=[w.ROOT]+w.H()+[w.B("Search","s",shot=False,settle=1.4),w.FIELD,w.TYPE(q,"s-"+n,settle=1.8),LS("s-"+n+"-l")]
        if n in("word","xp"): a+=[w.T("s-"+n+"-go",id="search-row",wait=2,settle=3),w.B("Search","s-"+n+"-over",wait=1.5,settle=1.6)]
        if n=="long": a+=[w.TYPE("\n","s-long-enter",settle=1.5)]
    return a+[w.ROOT]
PULL=lambda n,dx,ox=0,**k: dict({"do":"dragel","id":"viewer-line","ox":ox,"dx":dx,"name":n,"settle":2.2},**k)
SWP=lambda n,l=True: {"do":"drag","x1":.85 if l else .15,"y1":.4,"x2":.15 if l else .85,"y2":.4,"hold":0,"seconds":.2,"name":n,"settle":1.8}
def gallery(pad=False):   # swipe, the marker to both ends, zoom, a turn, the note, share, back to where one was
    L=(.3 if pad else .5); K=(-.3 if pad else -.5)
    a=[w.ROOT,w.tab("Gallery","g",shot=False),w.tab("Gallery","g-top",settle=2),w.T("g-pic",id="gallery-today",wait=3,settle=2.5),w.LIST("g-pic-l"),SWP("g-next"),SWP("g-next2"),SWP("g-prev",False)]
    a+=[PULL("g-mid",0),PULL("g-right",L),w.LIST("g-right-l"),SWP("g-right-more"),PULL("g-left",K,ox=140 if not pad else 200),PULL("g-left2",K),w.LIST("g-left-l"),SWP("g-left-less",False)]
    a+=[w.S("g-end0",settle=.5),{"do":"pinch","scale":2.6,"name":"g-zoom","settle":1.5},{"do":"drag","x1":.6,"y1":.4,"x2":.3,"y2":.5,"hold":0,"seconds":.4,"name":"g-zoom-move","settle":1.2},w.ROT("left","g-zoom-side"),w.ROT("portrait","g-zoom-up"),{"do":"pinch","scale":.3,"name":"g-small","settle":1.5},w.ROT("left","g-side"),SWP("g-side-next"),w.ROT("portrait","g-up")]
    a+=[w.T("g-note",id="viewer-about",wait=1.5,settle=1.5),w.T("g-note-off",id="viewer-about",wait=1.5,settle=1.2),w.B("More","g-more",settle=1.3),w.B("Copy link","g-copied",settle=1.2),w.B("More","g-more2",settle=1.3,shot=False),w.B("Share","g-share",settle=2.5),{"do":"unshare","name":"away"},w.T("g-shut",id="viewer-close",wait=2,settle=2)]
    return a+[w.ROOT]
def settings():
    a=w.SETT("e-set")+[w.LIST("e-set-l")]+[w.SLIDE("e-size%d"%k,stop=k) for k in (3,0)]+[w.ROOT]+w.newmenu(w.OPENP("5","e-small"))+[w.ROOT]+w.SETT("e-set2")+[w.SLIDE("e-size3",stop=3),w.ROOT]+w.newmenu(w.OPENP("5","e-large"))+[w.ROOT]
    a+=XP(2,"e-xp",shot=True)+[w.ROOT]+w.SETT("e-set3")+[w.SLIDE("e-size1",stop=1),w.T("e-keep",id="keep-gallery",settle=2),w.WAIT(20),w.S("e-kept"),w.LIST("e-kept-l"),w.QUIT("q"),w.LAUNCH("e-off","-uiTestingOffline",settle=4),w.ROOT,w.tab("Gallery","e-off-gal",settle=2),w.DOWN("e-off-gal1"),w.DOWN("e-off-gal2")]
    a+=[w.tab("Gallery","g",shot=False),w.T("e-off-pic",id="gallery-today",wait=3,settle=2.5),PULL("e-off-far",.3),w.ROOT]+w.SETT("e-set4")+[w.T("e-keep-off",id="keep-gallery",settle=2.5),w.LIST("e-keep-off-l"),w.ROOT,w.LAUNCH("e-end",settle=3)]
    return a
ART=[("2a","2b","3"),("4","5","6a"),("6b","7","8"),("9","10","1")]
def arts(*ids): return sum([article(i) for i in ids],[])
D4=("se","max","mini","ipad")
padded=lambda k,s: pad_(s) if k in("mini","ipad") else s
P["whole1"]=[{k:padded(k,A_+arts(*(ART[0]+ART[2] if k in("se","mini") else ART[1]+ART[3]))) for k in D4},
 {k:padded(k,(tabsplace()+searches()) if k in("se","ipad") else (tabsplace()+gallery(k=="mini"))) for k in D4},
 {k:padded(k,gallery(k=="ipad") if k in("se","ipad") else searches()) for k in D4},{"se":sidetype(),"max":sidetype(),"mini":[],"ipad":[]}]
def shares():
    a=w.newmenu(w.OPENP("10","h-in",shot=False))+[w.B("Share","h-art",settle=1.6,wait=2),LS("h-art-l"),w.B("Copy link","h-copied",settle=1.2),w.T("sc",id="share-close",wait=2,shot=False,settle=1),w.B("Share","h2",settle=1.4,wait=2,shot=False),w.B("More options","h-more",settle=2.5),{"do":"unshare","name":"away"},w.ROOT]
    a+=XP(4,"h-xp")+[w.B("Share","h-xp-share",settle=1.6,wait=2),LS("h-xp-l"),w.B("More options","h-xp-more",settle=2.5),{"do":"unshare","name":"away"},w.ROOT]
    return a
def spotlight(q,has,n):
    return [w.LAUNCH(n+"-open",settle=3),w.ROOT,w.WAIT(10),{"do":"home","name":n+"-home","settle":2,"shot":False},w.SB({"do":"drag","x1":.5,"y1":.45,"x2":.5,"y2":.75,"seconds":.3,"hold":0,"name":n+"-pulled","settle":2,"shot":False}),w.SP(w.TYPE(q,n+"-typed",settle=5)),w.SP(w.LIST(n+"-l")),w.SP({"do":"drag","x1":.5,"y1":.5,"x2":.5,"y2":.2,"seconds":.4,"hold":.1,"name":n+"-scrolled","settle":1.5}),w.SP(w.CELL(n+"-ours",has)),{"do":"frames","name":n+"-then","settle":2},w.S(n+"-later",settle=2)]
def spots(): return spotlight("Same Camera, New Lens","Same Camera","sp1")+[w.ROOT]+spotlight("The Stitched Movie","Stitched Movie","sp2")+[w.ROOT]
def windows(x=""):
    a=[w.LAUNCH("n-open",settle=4),dict(w.FULL,shot=False)]
    for n,(ww,hh) in (("half",(600,1000)),("third",(380,1000)),("small",(380,500))): a+=[w.RSZ("n-"+n+x,ww,hh)]+w.tour9("-"+n+x)
    for i in (1,2,5): a+=[dict(w.FULL,shot=False)]+XP(i,"n-x%d"%i+x,shot=True)+[w.RSZ("n-x%d-third"%i+x,380,1000),w.RSZ("n-x%d-half"%i+x,600,900),dict(w.FULL,name="n-x%d-full"%i+x),w.ROOT]
    return a
def voice(i="8"):
    return w.newmenu(w.OPENP(i,"vv-in",shot=False))+[SPK("vv-top"),w.DOWN("d",shot=False),w.DOWN("d2",shot=False),SPK("vv-mid"),w.END("vv-end",45,settle=1.5),SPK("vv-foot"),w.ROOT]+w.H()+[w.MENU(),SPK("vv-menu"),w.ROOT]
def looks18(pts):
    a=[w.HOST("contrast","enabled")]+w.tour("-contrast")+XP(5,"lk-x5",shot=True)+[w.ROOT,w.HOST("contrast","disabled"),w.HOST("appearance","dark")]+w.tour("-dark","4")+XP(1,"lk-x1",shot=True)+[w.ROOT,w.HOST("appearance","light")]
    return a
P["whole2"]=[{"se":settings(),"max":w.firstdark(),"mini":pad_(w.firstdark()),"ipad":pad_(settings())},
 {"se":shares()+spots(),"max":looks18(None)+voice(),"mini":pad_(w.loose(shares()+spots())),"ipad":pad_(w.loose(windows()))},
 {"se":voice()+looks18(None),"max":shares()+spots(),"mini":pad_(w.loose(windows("-m"))),"ipad":pad_(w.loose(w.keysk()))}]
P["whole3"]=[{"pro":[w.QUIT("q")]+w.sw2("-bold",((.848,.183),(.848,.4657)))+w.tour("-bold")+sum([XP(i,"bo-x%d"%i,shot=True) for i in range(1,6)],[]),"mini":pad_(w.loose([w.QUIT("q")]+w.sw2("-bold",((.912,.1147),(.912,.3327)))+w.tour("-bold")+sum([XP(i,"bo-x%d"%i,shot=True) for i in range(1,6)],[])+voice()))}]
# ---- job 1, the rest ----
def nolink():   # no connection from the start, lost in the middle, the page ended by the system, the app ended by the system
    a=[w.LAUNCH("nl-open","-uiTestingOffline",settle=4)]+conv(y.short5("nl"))
    a+=[w.LAUNCH("lm-open",settle=4)]
    for i in (2,4): a+=XP(i,"lm%d"%i)+conv(y.MID[i])+[w.HOST("net","none"),w.WAIT(2),w.S("lm%d-lost"%i),MARK("lm%d"%i),SETAPP,w.WAIT(4),FRONT("lm%d-app"%i),MOVED("lm%d"%i)]+conv([y.T("lm%d-on"%i,"Next" if i==2 else "Show me",settle=1.4,shot=True)])+[w.HOST("net","fast")]
    a+=[w.ROOT]
    return a
def ended():
    a=[]
    for j in (1,2): a+=[w.LAUNCH("kl-open%d"%j,"-uiTestingKillWebOnce","-uiTestingForce","KILLEXPERIMENT",settle=4)]+XP((1,3)[j-1],"kl%d"%j,shot=True)+conv(y.MID[(1,3)[j-1]])+[w.S("kl%d-mid"%j,settle=.2),w.S("kl%d-after"%j,settle=6),w.LIST("kl%d-l"%j),w.S("kl%d-later"%j,settle=6),w.ROOT]
    for i in (1,2,4,5): a+=[w.LAUNCH("ke-open%d"%i,settle=4)]+XP(i,"ke%d"%i)+conv(y.MID[i])+[SETAPP,w.WAIT(3),w.QUIT("q"),w.LAUNCH("ke%d-back"%i,settle=4),w.LIST("ke%d-l"%i),w.ROOT,w.tab("Experiments","ke%d-tab"%i)]
    return a+[w.ROOT]
CARDW={1:"Try to find the one doing",2:"Guess who wrote each one",3:"Take the word I out",4:"Check whether experience really",5:"Draw the line where feeling ends"}
def fromessay(i,n):   # the essay at the card of this experiment, and the card
    return w.newmenu(w.OPENP("2a",n+"-es",shot=False))+[w.RE(n+"-r",has=CARDW[i],type="link",web=True),w.NUDGE("nn",shot=False),w.S(n+"-from",settle=.5),MARK(n),w.T(n+"-in",has=CARDW[i],type="link",web=True,wait=3,settle=3,hit=False)]
def backs18():   # Back at every step, and the ways out: the X, the edge, Escape; where each leads and whether the essay stands
    out=[SHUTX,lambda n: SWB(n),ESCX]
    a=[]
    BK=lambda n: PG("tap",n,label="Back",settle=1.0,shot=True)
    for i,b,o in ((1,3,0),(2,1,1),(3,0,2),(4,2,0),(5,0,1)):
        n="b%d"%i; a+=fromessay(i,n)+[w.LIST(n+"-l")]+conv(y.MID[i])+[BK(n+"-back%d"%k) for k in range(1,b+1)]+[out[o](n+"-out"),MOVED(n)]
        a+=[w.T(n+"-in2",has=CARDW[i],type="link",web=True,wait=3,settle=3,hit=False)]+conv(y.MID[i])+[SWB(n+"-swipe"),MOVED(n)]
    a+=fromessay(1,"be")+conv(y.mirror("bm",line=None,each=False,look=False,start=False))+[SWB("be-end-swipe"),MOVED("be"),w.ROOT]
    for i,o in ((1,1),(2,0),(5,0)): a+=XP(i,"bt%d"%i)+conv(y.MID[i])+[out[o]("bt%d-out"%i)]
    return a+[w.ROOT]
def again18():   # two quick taps on "Take the experiment again", at rest and right after a scroll
    a=[]
    for j,(g,ws) in enumerate(((.18,2),(.18,0),(.12,2),(.3,0),(.18,2),(.18,0))):
        a+=XP(5,"ag%d"%j)+conv([y.LQ("b","black",4),y.LQ("r","red",7),y.T("m",y.MEAN,settle=1.6)])+[PG("drag","ag%d-low"%j,y1=.8,y2=.2,speed=3000,settle=.2)]+([w.WAIT(ws)] if ws else [])+[PG("drag","ag%d-low2"%j,y1=.7,y2=.45,speed=900,settle=.3)]+([w.WAIT(ws)] if ws else [])+[PG("twice","ag%d-again"%j,label="Take the experiment again",gapp=g,settle=1.2,shot=True)]+conv([y.LS])
    return a+[w.ROOT]
def sidelines(): return XP(5,"sl")+[w.ROT("left","sl-side")]+conv([y.LQ("sl-b%d"%k,"black",b,shot=True) for k,b in enumerate((4,2,6))]+[y.LQ("sl-r%d"%k,"red",r,shot=True) for k,r in enumerate((7,3,5))]+[y.LS,y.T("sl-m",y.MEAN,settle=1.5,shot=True)],side=True)+[w.ROT("portrait","sl-up"),w.ROOT]
def keyturn():   # the keyboard up on step 7, the phone turned and turned back, then a letter
    a=[]
    for j in (1,2,3):
        a+=XP(1,"kt%d"%j)+conv([y.T("s","Start",settle=1)]+y.steps1(6)+[y.T("kt%d-field"%j,type="field",settle=1.3),y.V("type","kt%d-t"%j,text="Half a line",settle=1,shot=True)])
        a+=[w.ROT("left","kt%d-side"%j),w.S("kt%d-side2"%j,settle=1.5),w.ROT("portrait","kt%d-up"%j),w.S("kt%d-up2"%j,settle=2)]+conv([y.V("type","kt%d-more"%j,text=" and",settle=1.2,shot=True)])+[w.LIST("kt%d-l"%j)]
    return a+[w.ROOT]
UNF=[{"do":"duo","name":"unfold","degrees":180,"settle":3}]
def firststart(): return sum([[w.FRESH,w.LAUNCH("fs-open%d"%j,settle=4,shot=False)]+XP(1,"fs%d"%j)+[w.FILM("home-firststart%d"%j),PG("tap","fs%d-start"%j,label="Start",settle=.4,shot=True),w.S("fs%d-later"%j,settle=.6),w.S("fs%d-later2"%j,settle=1),w.CUT] for j in (1,2,3)],[])
P["xp2"]=[{"se":firststart()+conv(y.filmed("f"))+conv(y.keyb()),"max":A_+conv(y.keyb())+conv(y.blinks()),"duo":A_+UNF+conv(y.short5("o")),"mini":pad_(firststart()+conv(y.keyb())+conv(y.blinks()))},
 {"se":[w.HOST("textsize","extra-extra-extra-large")]+conv(y.short5("x"))+[w.HOST("textsize","large")],"max":[w.HOST("textsize","accessibility-large")]+conv(y.short5("y"))+[w.HOST("textsize","large")],"duo":nolink(),"mini":[w.ROOT,w.ROT("left","tl",shot=False)]+conv(y.short5("n"),side=True)+[w.ROT("portrait","tu",shot=False)]},
 {"se":nolink(),"max":ended(),"duo":ended(),"mini":ended()}]
P["xp3"]=[{"se":A_+backs18(),"max":A_+backs18(),"duo":A_+backs18(),"mini":pad_(A_+backs18())},
 {"se":[w.HOST("textsize","accessibility-extra-extra-extra-large")]+conv(y.short5("z"))+[w.HOST("textsize","large")],"max":conv(y.short5("v",vo=True)),"duo":conv(y.keyb())+again18(),"mini":again18()+nolink()},
 {"se":keyturn()+[w.HOST("motion","reduced")]+conv(y.filmed("m"))+[w.HOST("motion","full")]+conv(y.blinks()),"max":sidelines()+keyturn()+conv(y.quiet()),"duo":keyturn()+UNF+again18()+conv(y.blinks()),"mini":[w.HOST("textsize","accessibility-large")]+conv(y.short5("y"))+[w.HOST("textsize","large")]}]
P["pad13"]=[{"ipad":pad_(A_+conv(y.short5("i"))+[w.ROT("left","tl",shot=False)]+conv(y.short5("is"),side=True)+[w.ROT("portrait","tu",shot=False)]+backs18())}]
# ---- job 5: what Apple will do ----
def nine(pad):   # step 9 as the note has it, on the page as it is now: the red line, then whatever could be the marker
    a=[w.FRESH,w.LAUNCH("r9-first-open",settle=4)]+XP(5,"r9-in",shot=True)+[LS("r9-l")]
    a+=conv([y.LQ("r9-red-up","red",3,shot=True),y.LQ("r9-red-down","red",8,shot=True),y.LQ("r9-black","black",4,shot=True)])+[LS("r9-l2")]+conv([y.T("r9-mean",y.MEAN,settle=1.4,shot=True)])+[w.DOWN("r9-low"),LS("r9-l3")]
    return pad_(a) if pad else a
def apple():
    import copy
    R=copy.deepcopy(w.walk11.P["steps"])
    for r in R:
        for k in r:
            n=[x.get("name") for x in r[k]]
            for x in r[k]:
                if x.get("name")=="r1-exp-begun": x["label"]="Start"
            if "l9-open" in n:
                i=n.index("l9-open"); r[k]=r[k][:i-1]+nine(k=="ipad")
    return R
P["apple"]=apple()
P["apple"][3]["ipad"]=P["apple"][3]["ipad"]
def nextafter():   # iPhone SE at the largest ordinary text: Next stands under the edge; a scroll by hand, a rest, then the press
    a=[w.ROOT,w.HOST("textsize","extra-extra-extra-large"),w.WAIT(1)]+XP(2,"na")+conv([y.T("s","Start",settle=1)])
    for j,r in enumerate((0,.4,1.0,2.0,0,1.0)):
        a+=conv([y.V("card","na%d-g"%j,want="right",settle=1.6)])+[PG("dragfrom","na%d-up"%j,has="Who wrote this?",type="text",dy=-330,secs=.35,settle=r,shot=False) if False else PG("drag","na%d-up"%j,y1=.75,y2=.2,speed=1200,settle=r,shot=False),PG("quick","na%d-next"%j,label="Next",settle=1.3,shot=True),PG("read","na%d-r"%j,texts=["of 8"])]
    return a+[w.ROOT,w.HOST("textsize","large")]
def empty3():   # an empty line on the smallest phone
    a=[]
    for j in (1,2,3): a+=XP(1,"em%d"%j)+conv([y.T("s","Start",settle=1)]+y.steps1(6)+([y.T("em%d-field"%j,type="field",settle=1.3)] if j<3 else [])+[y.T("em%d-both"%j,"See both lines",settle=1.4,shot=True),y.V("list","em%d-l"%j,settle=0)])
    return a+[w.ROOT]
def solo(): return XP(4,"so")+conv([y.T("s","Start",settle=.1),y.V("film","film-solo",settle=12),y.V("cut","c")])
P["cards2"]=[{"max":P["cards"][0]["max"],"duo":P["cards"][0]["duo"],"se":A_+nextafter()+empty3()},{"max":P["cards"][1]["max"],"duo":P["cards"][1]["duo"],"se":[]},{"max":P["cards"][2]["max"],"duo":P["cards"][2]["duo"],"se":[]},{"max":solo(),"duo":[],"se":[]},{"se":solo(),"max":[],"duo":[]}]
P["mix1"]=[dict(P["xp3"][2],mini=[]),{k:P["press"][0][k] for k in("max","duo")}|{"se":[]},{k:P["press"][1][k] for k in("max","duo")}|{"se":[]},{"max":P["press"][2]["max"],"duo":[],"se":[]}]
del P["mix1"][0]["mini"]
def cards3():   # what one try left open: a held card, and a second press on Load more half a second after the first
    a=[w.ROOT]+w.H()
    for j,i in enumerate((3,1,4)): a+=[w.MENU(),SEEC(E5[4]),w.WAIT(1),AP("hold","ho%d"%j,id="menu-"+E5[i],has=y.HEAD[i+1],type="button",seconds=1.5,settle=2.6,shot=True),w.ROOT]+w.H()
    for j,g in enumerate((.45,.45,.45,.3,.7)): a+=[w.MENU(),SEEC("more",id="menu-more"),w.WAIT(1),AP("spot","sp",**{"as":"more","has":"Load more","type":"button"}),AP("seq","lo%d"%j,taps=[{"spot":"more","at":0},{"spot":"more","at":g}],settle=2,shot=True),w.ROOT]+w.H()
    return a+[w.ROOT]
P["mix2"]=[{"se":A_+cards3()+likely(),"mini":pad_(A_+likely()),"ipad":pad_(A_+incontents(True))},{"se":inmenu(),"mini":pad_(foot())+tryagain(),"ipad":pad_(inmenu()+more())},{"se":foot("8")+tryagain(),"mini":pad_([w.FRESH]+widget([0,1,2,3])),"ipad":pad_(sizes(pad=True))},{"se":[w.FRESH]+widget([0,1]),"mini":[],"ipad":pad_(spoken()+sidecards())}]
# ---- job 6: an hour without a plan (and the links inside the experiments) ----
LK=lambda n,has,**k: w.T(n,has=has,type="link",web=True,wait=3,settle=2.8,hit=False,**k)
FEND=lambda n: w.END(n,8,settle=1.2)
ARR_=lambda n: w.T(n,id="reader-back",wait=2,settle=2)
def chain(p="ch",pad=False):   # through all five by the black buttons at their feet, then to the essay, then back
    a=XP(1,p+"1")+conv(y.mirror(p+"m",line=None,each=False,look=False,start=False))+[FEND(p+"1-foot"),LK(p+"2","Next experiment"),LS(p+"2-l")]
    a+=conv([y.T("s","Start",settle=1)]+sum([[y.V("card","g",want="right",settle=1.35),y.T("n","Next" if k<7 else "See results",settle=1.1)] for k in range(8)],[]))+[FEND(p+"2-foot"),LK(p+"3","Next experiment")]
    a+=conv(y.grammar(p+"g",start=False))+[FEND(p+"3-foot"),LK(p+"4","Next experiment"),FEND(p+"4-low"),LK(p+"4-gallery","Still Point"),LS(p+"4-gallery-l"),SWB(p+"4-gallery-back")]
    a+=conv(y.movie(p+"v",start=False))+[FEND(p+"4-foot"),LK(p+"5","Next experiment")]+conv([y.LQ("b","black",4),y.LQ("r","red",7),y.T("m",y.MEAN,settle=1.4)])+[FEND(p+"5-foot"),LK(p+"-essay","Back to the essay"),LS(p+"-essay-l"),w.NUDGE("nn",shot=False),SWB(p+"-essay-out"),SWB(p+"-essay-out2"),w.ROOT]
    a+=fromessay(1,p+"e")+[FEND(p+"e-foot")]+conv(y.mirror(p+"n",line=None,each=False,look=False,start=False))+[FEND(p+"e-foot2"),LK(p+"e-next","Next experiment"),SWB(p+"e-back"),w.S(p+"e-where",settle=.5),SHUTX(p+"e-x"),w.ROOT]
    a+=fromessay(3,p+"f")+conv(y.grammar(p+"h",start=False))+[FEND(p+"f-foot"),LK(p+"f-card","The Mirror Search"),SHUTX(p+"f-x"),MOVED(p+"f"),w.ROOT]
    return a
def opened():   # what folds open at the end of an experiment
    a=XP(1,"ap")+conv(y.mirror("apm",line="What I found",each=False,look=False,start=False)+[y.T("ap-table","Your exact steps and answers",type="button",settle=1.3,shot=True),y.DOWN("ap-table-d"),y.T("ap-src","Sources",type="button",settle=1.3,shot=True),y.DOWN("ap-src-d")])+[LS("ap-l"),w.ROOT]
    for i in (3,4,5):
        a+=XP(i,"as%d"%i)+(conv(y.grammar("asg",start=False)) if i==3 else conv(y.movie("asv",start=False)) if i==4 else conv([y.LQ("b","black",4),y.LQ("r","red",7),y.T("m",y.MEAN,settle=1.4)]))+[FEND("as%d-foot"%i)]+(conv([y.T("as%d-src"%i,"Sources",type="button",settle=1.3,shot=True),y.DOWN("as%d-src-d"%i)]) if i==5 else [])+[w.ROOT]
    return a
def wander():   # as somebody who opens the app for the first time
    a=[w.FRESH,w.LAUNCH("w-open",settle=1),w.S("w-open2",settle=2),w.DOWN("w-down1"),w.DOWN("w-down2"),w.DOWN("w-down3"),w.tab("Home","w-home-again",settle=1.5),w.T("w-intro-shut",id="intro-close",wait=2,settle=1.5)]
    a+=[w.T("w-band5",id="band-5",wait=2,settle=1.6,scroll=True),w.T("w-band6",id="band-6",wait=2,settle=1.6,scroll=True),w.T("w-read",id="open-card-read",wait=2,settle=3)]
    a+=[w.DOWN("w-e%d"%k,settle=1.2) for k in range(1,7)]+[w.NUDGE("w-nudge"),w.B("Search","w-search",wait=2,settle=1.6),w.TYPE("octopus","w-typed",settle=1.8),w.T("w-found",id="search-row",wait=2,settle=3),ARR_("w-found-back"),SHUTX("w-search-shut"),w.ROOT]+w.H()+[w.S("w-home-after")]
    a+=[w.T("w-continue",id="continue-reading",wait=2,settle=3),w.END("w-end",45,settle=1.5),w.LIST("w-end-l"),w.tab("Home","x",shot=False),w.ROOT]+w.H()+[w.S("w-home-end",settle=1)]
    a+=[w.tab("Gallery","w-gal",settle=2),w.T("w-about",has="About Still Point",wait=2,settle=2),w.DOWN("w-about-d"),w.T("w-about-shut",has="About Still Point",wait=2,settle=1.5,scroll=True),w.T("w-pic",id="gallery-today",wait=3,settle=2.5,scroll=True),w.XY(.5,.4,"w-pic-double",double=True,settle=1.5),w.XY(.5,.4,"w-pic-double2",double=True,settle=1.5),{"do":"drag","x1":.5,"y1":.35,"x2":.5,"y2":.8,"hold":0,"seconds":.25,"name":"w-pic-pull","settle":2},w.ROOT]
    a+=[w.B("Menu","w-menu",wait=2,settle=1.6),w.T("w-field",id="menu-field",wait=2,settle=1.4),w.TYPE("mirror","w-menu-typed",settle=1.8),w.T("w-menu-row",id="search-row",wait=2,settle=3),w.ROOT,w.B("Share","w-share",wait=2,settle=1.6),w.T("sc",id="share-close",wait=2,settle=1,shot=False)]
    return a+w.SETT("w-set")+[w.T("w-about-am",has="About Artificial Minds",wait=2,settle=3),w.DOWN("w-about-am-d"),w.DOWN("w-about-am-d2"),w.LIST("w-about-l"),w.ROOT]
P["free"]=[{"se":wander(),"max":A_+chain(),"mini":pad_(wander())},{"se":chain(),"max":opened(),"mini":pad_(chain())},{"se":opened(),"max":wander(),"mini":pad_(opened())}]
P["mix3"]=[{"se":A_+keyturn()+solo(),"max":A_+sidelines()+keyturn(),"duo":A_+keyturn()},{"se":[w.HOST("motion","reduced")]+conv(y.filmed("m"))+[w.HOST("motion","full")],"max":foot(),"duo":foot()},{"se":[],"max":likely()+tryagain(),"duo":still_()},{"se":[],"max":[w.FRESH]+widget([0,1,2]),"duo":solo()}]
P["w1a"]=[{k:padded(k,A_+arts(*(ART[0] if k in("se","mini") else ART[1]))) for k in D4}]+P["whole1"][1:3]
P["w1b"]=[{k:padded(k,A_+arts(*(ART[2] if k in("se","mini") else ART[3]))) for k in D4},{k:P["whole1"][3][k]+P["whole2"][0][k] for k in D4}]
P["w2"]=P["whole2"][1:]
P["mix6"]=[{"se":[],"max":A_+shareonly("10")+likely(),"duo":[w.QUIT("q"),w.HOST("motion","reduced")]+A_+shareonly("10")+likely("m")+[w.HOST("motion","full")]},
 {"se":A_+foot("8")+tryagain(),"max":[w.FRESH]+widget([0,1,2]),"duo":tryagain()+[w.LAUNCH("d2",settle=3)]+heldnext()}]
def slideoff():   # Try again: down on it, the finger goes far away to the top, up: nothing may load
    a=[]
    for j in (1,2,3): a+=[w.LAUNCH("so-open","-uiTestingForce","NOLOAD",settle=3)]+w.newmenu(w.OPENP("8","so-in",shot=False))+[w.WAIT(33),FG("so%d"%j,[dict(label="Try again",type="button",down=0,up=1.6,dy=-260,slide=.5)],mid=.5),w.S("so%d-after"%j,settle=2.5),w.ROOT]
    return a+[w.LAUNCH("so-end",settle=3)]
P["w1b"][1]["se"]=P["w1b"][1]["se"]+slideoff()
def padbig():   # iPad: Contents (open there from the start) at the largest size, and what VoiceOver finds in it
    a=[w.ROOT]
    for n,t in (("b0","large"),("b1","accessibility-extra-extra-extra-large")):
        a+=[w.HOST("textsize",t),w.WAIT(1),w.LAUNCH(n+"-open",settle=3)]+w.H()+[w.MENU(),dict(w.UNTIL(n+"-to","tile-2a") if hasattr(w,"UNTIL") else {"do":"until","id":"tile-2a","dir":"down","name":n+"-to","max":10,"from":0.7,"to":0.35}),w.T(n+"-in",id="tile-2a",wait=2,settle=3,shot=True)]
        a+=[CONT(n+"-cont",shot=True)] if n=="b1" else []
        a+=[SPK(n+"-spoken"),dict(SEEC(E5[4],pre="contents-"),max=12),w.S(n+"-low"),LS(n+"-l"),w.T(n+"-go",id="contents-"+E5[1],wait=2,settle=2.6,shot=True),SHUTX(n+"-back")]
    return a+[w.HOST("textsize","large"),w.ROOT]
P["pad13"]=[{"ipad":pad_(A_+padbig())},P["pad13"][0]]
def words():   # Search: words from inside the experiments, words from their first screens, one from an essay; the field emptied each time
    a=[w.ROOT]+w.H()+[w.B("Search","sw",shot=False,settle=1.4),w.FIELD]
    for n,q in (("in1","thermostat"),("in2","blackmore"),("in3","bacterium"),("in4","crow"),("first1","grammar"),("first2","strips"),("essay","octopus"),("name","Stitched Movie")):
        a+=[dict(w.T("cl",has="Clear",type="button",wait=1,settle=.6,shot=False)),w.FIELD,w.TYPE(q,"w-"+n,settle=1.8),LS("w-"+n+"-l")]
        if n in("first1","name","essay"): a+=[w.T("w-"+n+"-go",id="search-row",wait=2,settle=3),w.ROOT]+w.H()+[w.B("Search","sw",shot=False,settle=1.4),w.FIELD]
    return a+[w.ROOT]
P["w2"][0]["se"]=P["w2"][0]["se"]+words(); P["w2"][0]["mini"]=P["w2"][0]["mini"]+pad_(words())
def zooms():   # two fingers on a picture, three times each, and the swipe with the device on its side
    a=[w.ROOT,w.tab("Gallery","g",shot=False),w.tab("Gallery","g",shot=False,settle=2),w.T("zo-pic",id="gallery-today",wait=3,settle=2.5)]
    for j,k in ((1,1.8),(2,2.6),(3,4)): a+=[{"do":"pinch","scale":k,"name":"zo%d"%j,"settle":1.8},{"do":"pinch","scale":.25,"name":"zo%d-small"%j,"settle":1.8}]
    a+=[w.ROT("left","zo-side")]
    for j in (1,2,3): a+=[{"do":"drag","x1":.3,"y1":.5,"x2":.05,"y2":.5,"rest":.05,"speed":1500,"name":"zo-side-n%d"%j,"settle":1.8}]
    a+=[{"do":"pinch","scale":2.6,"name":"zo-side-big","settle":1.8},{"do":"pinch","scale":.25,"name":"zo-side-small","settle":1.8},w.ROT("portrait","zo-up"),w.T("zs",id="viewer-close",wait=2,settle=2)]
    return a+[w.ROOT]
P["w2"][0]["mini"]=P["w2"][0]["mini"]+pad_(zooms()); P["w2"][1]["max"]=P["w2"][1]["max"]+zooms(); P["w2"][1]["ipad"]=P["w2"][1]["ipad"]+pad_(zooms())
def spl(first=60):   # Spotlight again: five articles and two experiments, a minute after the first opening; ours is tapped
    a=[w.LAUNCH("spl-open",settle=3),w.ROOT,w.WAIT(first)]
    for n,q,has in (("a1","Same Camera, New Lens","LoRA"),("a2","Same Camera","LoRA"),("a3","A Likely Story","Two passages"),("a4","Your Order Is on the Truck","flour"),("a5","Aldous Finch","Who Killed"),("x1","The Stitched Movie","Check whether"),("x2","Mirror Search","Try to find")):
        n="spl-"+n
        a+=[{"do":"home","name":n+"-home","settle":2,"shot":False},w.SB({"do":"drag","x1":.5,"y1":.45,"x2":.5,"y2":.75,"seconds":.3,"hold":0,"name":n+"-pulled","settle":2,"shot":False}),w.SP(w.TYPE(q,n+"-typed",settle=6)),w.SP(w.LIST(n+"-l")),dict(w.SP(w.CELL(n+"-ours",has)),wait=1.5)]
        a+=[w.SP({"do":"drag","x1":.5,"y1":.5,"x2":.5,"y2":.2,"seconds":.4,"hold":.1,"name":n+"-scrolled","settle":1.5}),{"do":"frames","name":n+"-then","settle":1},w.S(n+"-later",settle=2),w.LAUNCH("spl-again",settle=3,shot=False)]
    return a
P["whole3"]=[{"se":A_+spl(),"pro":P["whole3"][0]["pro"],"mini":P["whole3"][0]["mini"]},{"se":[],"pro":spl(20),"mini":pad_(spl(20))}]
def vvall(i="4"): return w.newmenu(w.OPENP(i,"va-in",shot=False))+[AP("speak","va-all",settle=0,max=2500),w.ROOT]
P["whole3"][0]["se"]=P["whole3"][0]["se"]+vvall("4"); P["free"][2]["max"]=P["free"][2]["max"]+vvall("2a")+vvall("8")
def write(name,out,live=False):
    R=P[name]
    for k in R[0]:   # the first round opens the app
        if R[0][k] and not any(x.get("do") in("launch","swap","leave") for x in R[0][k][:4]): R[0][k]=A_+R[0][k]
    os.makedirs(out,exist_ok=True)
    for f in os.listdir(out): os.remove(out+"/"+f)
    for i,d in enumerate(R+([] if live else [{"end":[]}]),1): json.dump(d,open(f"{out}/{i}.json","w"),indent=0,ensure_ascii=False)
    print([{k:len(v) for k,v in r.items()} for r in R])
if __name__=="__main__": write(sys.argv[1],sys.argv[2],"live" in sys.argv)
