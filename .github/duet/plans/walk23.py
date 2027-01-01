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
def write(rounds,out):
    os.makedirs(out,exist_ok=True)
    for f in os.listdir(out): os.remove(out+"/"+f)
    for i,r in enumerate(rounds,1):
        with open(out+"/%d.json"%i,"w") as f: f.write("{\n"+",\n".join('"%s": [\n%s\n]'%(k,",\n".join(json.dumps(x) for x in v)) for k,v in r.items())+"\n}\n")
if __name__=="__main__": write(P[sys.argv[1]],sys.argv[2])
