"""Brief 18: the whole app, build 66. python3 walk18.py PLAN OUTDIR. The experiments' steps come from walk14 and walk15 (the website's walks) and are turned into steps inside the app."""
import json,sys,os
HERE=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,HERE)
import walk11f as w
class NS: pass
def load(n):
    d={"__file__":HERE+"/%s.py"%n,"__name__":n}; exec(compile(open(HERE+"/%s.py"%n).read(),n,"exec"),d); return d
Y=load("walk15"); y=NS(); y.__dict__.update(Y)
ID={1:"c01-mirror-search",2:"c03-two-reports",3:"c05-grammar-trap",4:"c09-stitched-movie",5:"c08-where-light-begins"}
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
def write(name,out,live=False):
    R=P[name]; os.makedirs(out,exist_ok=True)
    for f in os.listdir(out): os.remove(out+"/"+f)
    for i,d in enumerate(R+([] if live else [{"end":[]}]),1): json.dump(d,open(f"{out}/{i}.json","w"),indent=0,ensure_ascii=False)
    print([{k:len(v) for k,v in r.items()} for r in R])
if __name__=="__main__": write(sys.argv[1],sys.argv[2],"live" in sys.argv)
