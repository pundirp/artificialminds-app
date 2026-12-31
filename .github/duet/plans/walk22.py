"""Brief 22: Home's list, the appendix under VoiceOver, the icon. python3 walk22.py PLAN OUTDIR"""
import json,sys,os
def H(v,name,**k): return dict({"do":"h-"+v,"name":name},**k)
FILM=lambda n: {"do":"film","name":n,"settle":.3,"shot":False}
CUT={"do":"cut","name":"cut","settle":.3,"shot":False}
ROT=lambda to: {"do":"rotate","to":to,"name":"turn-"+to,"settle":2,"shot":False}
HOST=lambda a,b: {"do":"host","what":a,"to":b,"name":a+"-"+b,"settle":1.2,"shot":False}
SWAP=lambda to: {"do":"swap","to":to,"name":"swap-"+to,"settle":1,"shot":False}
DUO=lambda d: {"do":"duo","degrees":d,"name":"hinge-%d"%d,"settle":1.5,"shot":True}
KEEP=lambda n: H("keep",n)
D=[.1,.5,2.0]
def first(side=False): return [H("kinds","kinds")]+([ROT("left")] if side else [])+[H("in","in"),H("loop","logo",way="logo",n=6,delays=D),H("loop","tab",way="tab",n=6,delays=D),H("article","page",n=2,delays=[.5,2]),KEEP("a")]
P={}
P["try"]=[{"se":first(),"max":first(),"duo":first(),"mini":first(True)}]
def write(rounds,out):
    os.makedirs(out,exist_ok=True)
    for i,r in enumerate(rounds,1):
        with open(out+"/%d.json"%i,"w") as f: f.write("{\n"+",\n".join('"%s": [\n%s\n]'%(k,",\n".join(json.dumps(x) for x in v)) for k,v in r.items())+"\n}\n")
if __name__=="__main__": write(P[sys.argv[1]],sys.argv[2])
