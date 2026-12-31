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
if __name__=="__main__":
    R=P[sys.argv[1]]; out=sys.argv[2]; os.makedirs(out,exist_ok=True)
    for f in os.listdir(out): os.remove(out+"/"+f)
    for i,d in enumerate(R+([{"end":[]}] if os.environ.get("END") else []),1): json.dump(d,open(f"{out}/{i}.json","w"),indent=0,ensure_ascii=False)
    print([{k:len(v) for k,v in r.items()} for r in R])
