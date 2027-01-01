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
    return a+[O("link","link",urls=LINKS),O("tree","tree")]
SIDE=[{"do":"home","name":"h","settle":1,"shot":False},ROT("left")]; UP=[ROT("portrait")]
P["open"]=[{"se":BEGIN()+[GO("go")],"max":BEGIN()+[GO("go")],"duo":BEGIN()+[GO("shut")],"mini":BEGIN()+[GO("up")]},
 {"se":[READY(),MID("tap",TAPS),MID("leave",LEAVES),MID("turn",TURNS)],"max":[READY(),MID("tap",TAPS),MID("leave",LEAVES),MID("turn",TURNS)],"duo":[READY(),DUO(180),GO("wide")],"mini":SIDE+[READY(),GO("side")]+UP},
 {"se":[READY()]+special()+[MID("card",CARD_)],"max":[READY()]+special()+[MID("card",CARD_)],"duo":[DUO(180),READY(),MID("wtap",TAPS,times=[.9,1.6,2.7,3.6]),MID("wleave",LEAVES,times=[1.0,2.0,3.3]),MID("wturn",TURNS,times=[1.0,2.0,3.3]),DUO(0),MID("leave",LEAVES,times=[1.0,2.0,3.3]),MID("turn",TURNS,times=[1.0,2.0,3.3])],"mini":[READY(),MID("tap",TAPS),MID("leave",LEAVES,times=[1.0,1.6,2.4,3.3]),MID("turn",TURNS)]},
 {"se":[],"max":[],"duo":[READY()]+special(3),"mini":[READY()]+special(3)}]
# ---- part 2, Home while it turns ----
IN=lambda n="in",**k: H("in",n,**k)
def home2(wide=False,n=10): return ([DUO(180),H("glass","glass")] if wide else [])+[IN(),H("turn","turn",n=n),KEEP("turn"),IN("in2"),H("open","open",n=n),KEEP("open")]
def folds2(): return sum([[IN("f%d"%i,start=i==0),H("fold","fold%d"%i,to=180 if i%2==0 else 0,g=(.05,.2,.35,.5)[i//2%4])] for i in range(10)],[])+[KEEP("fold"),DUO(0),IN("fo"),H("open","openfold",n=5,fold=True),KEEP("openfold"),DUO(0)]
P["home"]=[{"duo":[w.FRESH]+home2(),"mini":[w.FRESH]+home2(),"max":[w.FRESH]+home2()},{"duo":home2(True)+[DUO(0)],"mini":[ROT("left"),IN("s"),H("open","sideopen",n=5),ROT("portrait")],"max":[]},{"duo":folds2(),"mini":[],"max":[]}]
def write(rounds,out):
    os.makedirs(out,exist_ok=True)
    for f in os.listdir(out): os.remove(out+"/"+f)
    for i,r in enumerate(rounds,1):
        with open(out+"/%d.json"%i,"w") as f: f.write("{\n"+",\n".join('"%s": [\n%s\n]'%(k,",\n".join(json.dumps(x) for x in v)) for k,v in r.items())+"\n}\n")
if __name__=="__main__": write(P[sys.argv[1]],sys.argv[2])
