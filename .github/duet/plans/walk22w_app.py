"""Brief 22, job 4: the Canon's new page in the app, turned. python3 walk22w_app.py PLAN OUTDIR. Stands on walk20.py."""
import json,sys,os
import walk20 as z
from walk20 import w,y,PAD,PG,AP
P={}
def turns(k,n=4):
    a=[w.LAUNCH("a0-open",settle=3)]+w.newmenu(w.OPENP("7","a0-in",shot=False))+[w.WAIT(8),w.ROOT,w.LAUNCH("a1-open",settle=3)]+w.newmenu(w.OPENP("7","a1-in",shot=True))+[w.WAIT(3)]
    for q,b in(("army","Army of None"),("robots","Rise of the Robots"),("techno","Technofeudalism")):
        a+=[dict(do="reach",name=q+"-to",has="Open details for "+b,web=True,settle=2,shot=False),w.S(q+"-0",settle=.5)]
        for i in range(1,n+1): a+=[w.ROT("left",q+"-t%dl"%i,settle=2.6),w.S(q+"-%dl"%i,settle=0),w.ROT("portrait",q+"-t%dp"%i,settle=2.6),w.S(q+"-%dp"%i,settle=0)]
        a+=[w.ROT("left",q+"-quick",settle=.5),w.ROT("portrait",q+"-quickback",settle=2.8),w.S(q+"-q",settle=0)]
    return PAD(k,a)
def looks(k):   # every essay opens with its new page; Figure 9
    a=[w.LAUNCH("b0-open",settle=3)]
    for i in("3","4","9","10","6b","2a","8","5","2b","6a"):
        a+=w.newmenu(w.OPENP(i,"b-"+i,shot=True))
        if i=="3": a+=[dict(do="reach",name="fig9",has="adjusts the weights a little after",web=True,settle=1.5,shot=True,secs=90),w.S("fig9-s",settle=.5)]
        a+=[w.ROOT]
    return PAD(k,a)
P["both"]=[{k:turns(k) for k in("se","duo","mini")},{k:looks(k) for k in("se","duo","mini")}]
P["canon"]=[{k:turns(k) for k in("se","duo","mini")}]
if __name__=="__main__":
    out=sys.argv[2]; os.makedirs(out,exist_ok=True)
    for f in os.listdir(out): os.remove(out+"/"+f)
    for i,r in enumerate(P[sys.argv[1]],1): json.dump(r,open(out+"/%d.json"%i,"w"),indent=0)
    print([{k:len(v) for k,v in r.items()} for r in P[sys.argv[1]]])
