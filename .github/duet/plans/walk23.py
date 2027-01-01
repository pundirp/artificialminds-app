"""Brief 23: build 69, the version that may go to Apple. python3 walk23.py PLAN OUTDIR. Stands on walk22, walk20, walk18 and walk13."""
import json,sys,os
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import walk20 as z
from walk20 import w,y,conv,PG,AP,A_,pad_,LS,q
import walk13 as g, walk22 as h
H=h.H; ROT=h.ROT; HOST=h.HOST; DUO=h.DUO; KEEP=h.KEEP
def O(v,name,**k): return dict({"do":"o-"+v,"name":name},**k)
READY=lambda **k: O("ready","ready",**k)
P={}
def try_(side=False): return [w.FRESH,w.LAUNCH("a-open",settle=3)]+([ROT("left")] if side else [])+[READY(),O("go","go",n=3),O("mid","tap",how="tap",times=[1.2,2.6]),O("mid","leave",how="leave",times=[2.0])]
P["try"]=[{"se":try_(),"max":try_(),"duo":try_(),"mini":try_()}]
# ---- part 1, the opening ----
TAPS=dict(how="tap",times=[.6,.9,1.2,1.6,2.1,2.7,3.3,4.0]); CARD_=dict(how="tap",y=.72,times=[.8,1.4,2.2,3.0,3.8,4.4])
TURNS=dict(how="turn",times=[.7,1.3,1.9,2.6,3.4,4.1]); LEAVES=dict(how="leave",times=[.5,1.0,1.6,2.4,3.3,4.2])
GO=lambda n,k=20,**x: O("go",n,n=k,**x); MID=lambda n,d,**x: O("mid",n,**dict(d,**x))
LINKS=["https://artificial-minds.org/lora-fine-tuning/same-camera-new-lens.html","https://artificial-minds.org/stillpoint/stillpoint.html","https://artificial-minds.org/can-artificial-minds-feel/c05-grammar-trap.html"]
BEGIN=lambda: [w.FRESH,w.LAUNCH("a-open",settle=3),READY()]
def special(k=4):   # Reduce Motion, the largest text, a busy machine, an app that loads for 8 seconds, an address, what VoiceOver finds
    a=[HOST("motion","reduced"),GO("calm",k),HOST("motion","full"),HOST("textsize","accessibility-extra-extra-extra-large"),GO("large",k),HOST("textsize","large")]
    a+=[HOST("load","on"),GO("busy",2,secs=9),HOST("load","on"),GO("busyb",2,secs=9)]
    a+=[O("switches","sw",to="-uiTestingForce SLOWSTART",tool="SLOWSTART"),GO("slow",2,secs=15),O("switches","sw2")]
    return a+[O("link","link",urls=LINKS),O("tree","tree"),O("look","look")]
SIDE=[{"do":"home","name":"h","settle":1,"shot":False},ROT("left")]; UP=[ROT("portrait")]
P["open"]=[{"se":BEGIN()+[GO("go")],"max":BEGIN()+[GO("go")],"duo":BEGIN()+[GO("shut")],"mini":BEGIN()+[GO("up")]},
 {"se":[READY(),MID("tap",TAPS),MID("leave",LEAVES),MID("turn",TURNS)],"max":[READY(),MID("tap",TAPS),MID("leave",LEAVES),MID("turn",TURNS)],"duo":[READY(),DUO(180),GO("wide")],"mini":SIDE+[READY(),GO("side")]+UP},
 {"se":[READY()]+special(3)+[MID("card",CARD_)],"max":[READY()]+special(3)+[MID("card",CARD_)],"duo":[DUO(180),READY(),MID("wtap",TAPS,times=[.9,1.6,2.7,3.6]),MID("wleave",LEAVES,times=[1.0,2.0,3.3]),MID("wturn",TURNS,times=[1.0,2.0,3.3]),DUO(0),MID("leave",LEAVES,times=[1.0,2.0,3.3]),MID("turn",TURNS,times=[1.0,2.0,3.3])],"mini":[READY(),MID("tap",TAPS),MID("leave",LEAVES,times=[1.0,1.6,2.4,3.3]),MID("turn",TURNS)]},
 {"se":[],"max":[],"duo":[READY()]+special(3),"mini":[READY()]+special(3)}]
# ---- part 2, Home while it turns ----
IN=lambda n="in",**k: H("in",n,**k)
def home2(wide=False,n=10): return ([DUO(180),H("glass","glass")] if wide else [])+[IN(),H("turn","turn",n=n),KEEP("turn"),IN("in2"),H("open","open",n=n),KEEP("open")]
def folds2(): return sum([[IN("f%d"%i,start=i==0),H("fold","fold%d"%i,to=180 if i%2==0 else 0,g=(.05,.2,.35,.5)[i//2%4])] for i in range(10)],[])+[KEEP("fold"),DUO(0),IN("fo"),H("open","openfold",n=5,fold=True),KEEP("openfold"),DUO(0)]
P["home"]=[{"duo":[w.FRESH]+home2(),"mini":[w.FRESH]+home2(),"max":[w.FRESH]+home2()},{"duo":home2(True)+[DUO(0)],"mini":[ROT("left"),IN("s"),H("open","sideopen",n=5),ROT("portrait")],"max":[]},{"duo":folds2(),"mini":[],"max":[]}]
# ---- part 3, the place in an essay that still glides as the app is ended from the App Switcher ----
TEN=[("10",4,0),("10",5,.3),("6a",3,0),("10",4,.8),("2b",6,.2),("10",2,0),("6a",7,.1),("4",5,.5),("10",6,0),("3",4,.2)]
KILLS=[("front",0),("home",.3),("front",0),("home",.1),("front",0),("home",.6),("front",0),("home",.3),("front",0),("home",1.2)]
def glide(button,tries=TEN,x="",x1=.5,y1=.5):
    a=[w.FRESH]
    for j,(i,k,d) in enumerate(tries,1):
        n="g%s%02d"%(x,j)
        a+=[w.LAUNCH(n+"-open",settle=2.5),w.ROOT]+w.newmenu(w.OPENP(i,n+"-in",shot=False))+[w.FILM("op-"+n)]+[z.FLICK(n+"-f%d"%m,settle=.35) for m in range(1,k)]+[z.FLICK(n+"-last")]+([w.WAIT(d)] if d else [])
        if button: a+=[O("kill",n+"-kill",how=KILLS[j-1][0],rest=KILLS[j-1][1]),w.S(n+"-gone",settle=.2)]
        else: a+=[PG("drag",n+"-away",x1=.5,x2=.5,y1=.998,y2=.58,plain=True,rest=.03,speed=1100,hold=1.0,settle=.5),w.S(n+"-cards",settle=0),PG("drag",n+"-throw",aslast=True,x1=x1,x2=x1,y1=y1,y2=.01,plain=True,rest=.02,speed=3500,hold=0,settle=1.2),w.S(n+"-gone",settle=.2)]
        a+=[w.CUT,w.LAUNCH(n+"-back",settle=3.5),w.S(n+"-kept",settle=0)]
    return a+[KEEP("glide"),w.ROOT]
P["glide"]=[{"se":glide(True),"mini":pad_(glide(False)),"max":glide(False,TEN[:6]),"duo":[]}]
# ---- part 4, each essay and each experiment in the app ----
ESS=("2a","2b","3","4","5","6a","6b","7","8","9","10")
def essay(i):   # its top, four places further down, its end, and back to the tabs
    n="e"+i; return w.newmenu(w.OPENP(i,n+"-top"))+[x for k in range(1,5) for x in [w.DOWN("d",shot=False,settle=.4) for _ in range(2)]+[w.S(n+"-%d"%k,settle=1)]]+[w.END(n+"-end",45,settle=1.8),w.ROOT]
ESSAYS=lambda ids=ESS: sum([essay(i) for i in ids],[])
FIVE=lambda p: conv(y.all5(p,(2,2,2,2,2)))+[w.ROOT]
P["pages"]=[{"se":A_+ESSAYS(),"mini":pad_(A_+ESSAYS()),"max":A_+FIVE("x"),"duo":A_+FIVE("x")},{"se":FIVE("x"),"mini":pad_(FIVE("x")),"max":[],"duo":[DUO(180)]+ESSAYS(("2a","5","7","10"))+[DUO(0)]}]
# ---- part 5, the first start with no network ----
def plane(pad=False):
    a=[HOST("net","none"),w.FRESH,HOST("kept","before"),O("switches","sw",to="-uiTestingOffline"),HOST("asked","before"),O("go","first",n=1,secs=8),O("front","front"),w.S("n-home"),HOST("asked","first")]
    a+=w.newmenu(w.OPENP("2b","n-law"))+[w.DOWN("n-law1"),w.DOWN("n-law2"),w.END("n-law-end",45,settle=1.8),w.ROOT]+w.newmenu(w.OPENP("9","n-fold"))+[w.DOWN("n-fold1"),w.ROOT]
    a+=conv(y.short5("n"))+[w.ROOT]
    for q_ in ("octopus","memory"): a+=[w.ROOT]+w.H()+[w.B("Search","s",shot=False,settle=1.4),w.FIELD,w.TYPE(q_,"n-"+q_,settle=1.8),LS("n-"+q_+"-l")]
    a+=[w.ROOT]+w.H()+[w.B("Search","s",shot=False,settle=1.4),w.FIELD,w.TYPE("octopus","n-oct2",settle=1.8),w.T("n-oct-go",id="search-row",wait=2,settle=3),w.ROOT,w.tab("Gallery","n-gallery",settle=2),w.tab("Latest","n-latest",settle=2),w.tab("Experiments","n-exp",settle=2),HOST("asked","all"),HOST("kept","after"),HOST("net","fast"),O("switches","sw2")]
    return a
P["plane"]=[{"se":[READY()]+plane(),"mini":[READY()]+pad_(plane()),"max":[READY()]+plane(),"duo":[READY()]+plane()}]
# ---- part 6, the icon and the widget ----
STY=lambda n,to,**k: dict(do="i-style",name=n,to=to,**k)
def icons(): return [dict(do="i-home",name="i-default"),STY("i-dark","Dark"),STY("i-clear","Clear"),STY("i-tinted","Tinted",slide=[.02,.95]),STY("i-tinted2","Tinted",slide=[.6,.95]),STY("i-back","Default")]
def wid(sizes,looks=True):
    a=[w.LAUNCH("wi-open",settle=4),g.TODAY("wi-gallery0")]+[g.ADD(k,"wi-add%d"%k,stay=1.5) for k in sizes]+[g.LISTW("wi-list",pages=4)]
    for k in sizes: a+=[w.QUIT("q"),g.TAP(k,"wi-tap%d"%k),g.CLOSE("wi-close%d"%k)]
    for k in sizes: a+=[w.ROOT,g.HOME,g.TAP(k,"wi-warm%d"%k),g.CLOSE("wi-shut%d"%k)]
    return a+([x for to in ("Dark","Clear","Tinted") for x in (g.LOOK("k-"+to.lower(),to),g.LISTW("wi-"+to.lower(),pages=4))]+[g.LOOK("k-def","Default")] if looks else [])
P["icon"]=[{"max":[w.FRESH,w.LAUNCH("a",settle=3),READY()]+icons(),"mini":[w.FRESH,w.LAUNCH("a",settle=3),READY()]+icons(),"se":[w.FRESH,w.LAUNCH("a",settle=3),READY()]+icons(),"duo":[w.FRESH,w.LAUNCH("a",settle=3),READY()]+wid([0,1,2])},{"max":wid([0,1,2]),"mini":wid([0,1,2,3]),"se":wid([0,1,2]),"duo":[DUO(180),dict(do="i-home",name="i-open"),g.LISTW("wi-opened",pages=4),DUO(0)]}]
DMID=lambda: [MID("wtap",TAPS,times=[.9,1.6,2.7,3.6]),MID("wleave",LEAVES,times=[1.0,2.0,3.3]),MID("wturn",TURNS,times=[1.0,2.0,3.3])]
CMID=lambda: [MID("tap",TAPS,times=[.9,1.6,2.7,3.6]),MID("leave",LEAVES,times=[1.0,2.0,3.3]),MID("turn",TURNS,times=[1.0,2.0,3.3])]
P["mix"]=[{"duo":BEGIN()+[GO("shut")],"mini":[w.FRESH]+home2(),"max":[w.FRESH]+home2(),"se":glide(True)},
 {"duo":[READY(),DUO(180),GO("wide"),DUO(0)],"mini":pad_(glide(False)),"max":glide(False,TEN[:6]),"se":[READY()]+plane()},
 {"duo":home2(),"mini":[READY()]+pad_(plane()),"max":[READY()]+plane(),"se":[w.FRESH,w.LAUNCH("a",settle=3),READY()]+icons()},
 {"duo":home2(True)+[DUO(0)],"mini":[w.FRESH,w.LAUNCH("a",settle=3),READY()]+icons(),"max":[w.FRESH,w.LAUNCH("a",settle=3),READY()]+icons(),"se":home2()},
 {"duo":[READY()]+CMID()+[DUO(180)]+DMID()+[DUO(0)],"mini":[],"max":[],"se":[]}]
HM=lambda: [w.LAUNCH("hm-open",settle=3),w.ROOT]+w.H()+[READY()]   # Home is the kept screen, so the opening plays
WHITE=lambda n,y_: MID(n,dict(how="tap",y=y_,times=[2.9,3.2,3.5,3.8,4.1,4.4]))
Q=lambda n,k=20,**x: O("quick",n,n=k,**x)
P["rest"]=[{"duo":HM()+[O("films","films"),Q("shut"),Q("tap",how="tap",times=[.9,1.6,2.7,3.6]),Q("leave",how="leave",times=[1.0,2.0,3.3],secs=9),Q("turn",how="turn",times=[1.0,2.0,3.3]),Q("open",how="fold",times=[1.0,2.0,3.3],secs=9)],"max":HM()+[MID("leave",LEAVES),MID("turn",TURNS),WHITE("white",.5),WHITE("whiteb",.72)],"se":glide(True),"mini":pad_(wid([0,1,2,3]))},
 {"duo":[w.ROOT]+folds2(),"max":HM()+[O("tree","tree")]+special(3),"se":HM()+[O("tree","tree"),WHITE("white",.5),WHITE("whiteb",.72),MID("red",dict(how="tap",y=.72,times=[.8,1.4,2.2]))],"mini":[ROT("left"),IN("s"),H("open","sideopen",n=5),ROT("portrait")]+HM()+special(3)},
 {"duo":wid([0,1,2]),"max":wid([0,1,2]),"se":wid([0,1,2]),"mini":[]}]
P["mixb"]=[{"duo":[w.FRESH]+home2(),"mini":pad_(glide(False,x1=.76,y1=.33)),"max":glide(False,TEN[:6]),"se":[READY()]+plane()},
 {"duo":[w.FRESH]+home2(True)+[DUO(0)],"mini":[w.FRESH,w.LAUNCH("a",settle=3),READY()]+icons(),"max":[w.FRESH,w.LAUNCH("a",settle=3),READY()]+icons(),"se":[w.FRESH,w.LAUNCH("a",settle=3),READY()]+icons()},
 {"duo":[],"mini":[READY()]+pad_(plane()),"max":[READY()]+plane(),"se":home2()}]
P["pagesm"]=[{"se":A_+ESSAYS(("2a","2b","3","4","5","6a")),"mini":pad_(A_+ESSAYS(("6b","7","8","9","10"))),"max":A_+FIVE("x"),"duo":A_+ESSAYS(("7","8","9","10"))},{"se":FIVE("x"),"mini":pad_(FIVE("x")),"max":ESSAYS(("2a","6a","9")),"duo":FIVE("x")}]
# ---- part 7, two screens for the store pictures ----
PNG=lambda n: [w.WAIT(1.2),HOST("png",n),w.S(n)]
L=lambda n,c,to: conv([y.LQ("st-"+n,c,to)])
def store(): return [w.FRESH,HOST("bar","store")]+A_+z.XP(5,"st")+[w.WAIT(4)]+PNG("rest")+L("b6","black",6)+PNG("b6")+L("r4","red",4)+PNG("b6r4")+L("r3","red",3)+PNG("b6r3")+L("b5","black",5)+L("b6b","black",6)+PNG("b6r3black")+L("r4b","red",4)+L("b5b","black",5)+L("b6c","black",6)+PNG("b6r4black")+[w.ROOT]
FILMS=lambda a=20,b=20: HM()+[HOST("display","1"),GO("filma",a),DUO(180),HOST("display","3"),GO("filmb",b),DUO(0),HOST("display","any")]
P["store"]=[{"pro":store()+FIVE("x")+ESSAYS(("2a","2b","3")),"ipad":store()+pad_(FIVE("x")+ESSAYS(("2a","2b"))),"duo":FILMS(20,12),"se":A_+ESSAYS(("2a","2b","3","4","5","6a"))},
 {"pro":ESSAYS(("6b","7","8","9","10")),"ipad":pad_(ESSAYS(("3","4","5","6a"))),"duo":A_+FIVE("x"),"se":ESSAYS(("6b","7","8","9","10"))},
 {"pro":ESSAYS(("4","5","6a")),"ipad":pad_(ESSAYS(("6b","7","8","9","10"))),"duo":ESSAYS(("2a","9","10")),"se":FIVE("x")}]
# ---- "See both lines" with the keyboard up: does the first press count? ----
import walk14 as m14
def both(k,film=True):
    a=[]
    for j in range(1,k+1):
        n="b%d"%j; st=m14.mirror(n,each=False,look=False); last=dict(st[-1],list=False,settle=1.6,name=n+"-one")
        if j%2==0: last.update(do="hold",seconds=.1)
        a+=conv([dict(x,shot=False,list=False) if i<len(st)-2 else dict(x,list=False) for i,x in enumerate(st[:-1])])
        a+=([w.FILM("op-"+n)] if film else [])+conv([last,m14.EXP(n+"-there","What you found",wait=1)])+([w.CUT] if film else [])+conv([dict(last,name=n+"-two",do="tap"),m14.EXP(n+"-then","What you found",wait=1)])+[w.ROOT]
    return a
P["both"]=[{"pro":A_+both(8),"max":A_+both(8),"duo":A_+both(4,False),"se":A_+both(6)}]
def write(rounds,out):
    os.makedirs(out,exist_ok=True)
    for f in os.listdir(out): os.remove(out+"/"+f)
    for i,r in enumerate(rounds,1):
        with open(out+"/%d.json"%i,"w") as f: f.write("{\n"+",\n".join('"%s": [\n%s\n]'%(k,",\n".join(json.dumps(x) for x in v)) for k,v in r.items())+"\n}\n")
if __name__=="__main__": write(P[sys.argv[1]],sys.argv[2])
