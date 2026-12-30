"""Brief 15: the five experiments, mended and with new movements, before they go live. python3 walk15.py PLAN OUTDIR. Stands on walk14.py."""
import json,sys,os
_s=open(os.path.dirname(os.path.abspath(__file__))+"/walk14.py").read().split('if __name__=="__main__":')[0].replace('"Next: Close the gaps"','GAPS')
GAPS="Go to part 2"
exec(_s)
P={}
# two fingers that go apart, as a reader zooms
APART=lambda n,**k: V("pair",n,**dict(dict(a=[.45,.42,.12,.25],b=[.55,.5,.88,.7],settle=1.2,shot=True,list=True),**k))
UP=lambda n: mirror(n,line="x",each=False,look=False)[:-3]    # Mirror Search up to step 7, the field not yet pressed
def zooms(k,O):
    a=[O(4,k+"4"),T("s","Start",settle=2.2,shot=True)]
    for j,g in enumerate((.12,.2,.07)):
        a+=[V("twice",k+"-show%d"%j,label="Show me",gapp=g,settle=1.4,shot=True,list=j==0),T("n","Next picture" if j<2 else GAPS,settle=1.8 if j<2 else 1.0,shot=True)]
    a+=[V("hold",k+"-strip",has="Ten seconds of looking",type="button",seconds=1.6,settle=1.0,shot=True),V("tapxy","away",x=.5,y=.08,settle=1),V("hold",k+"-strip2",has="Two days",type="button",seconds=1.0,oy=-10,settle=1.0,shot=True)]
    return a
def keep(k,O):
    st=(O(1,k+"1"),)+(T("s","Start",settle=.7),)+tuple(steps1(6))
    a=[]
    for j,g in enumerate((.12,.25)): a+=list(st)+[V("twice",k+"-keep%d"%j,label="Keep it to myself",gapp=g,settle=1.4,shot=True,list=True)]
    return a+[O(1,k+"p"),APART(k+"-apart"),O(4,k+"p4"),T("s","Start",settle=2.2),APART(k+"-apart4")]
def typing(k,O):
    st=[O(1,k+"k"),T("s","Start",settle=.7)]+steps1(6)+[T(k+"-field",type="field",settle=1.3,shot=True,list=True)]
    a=[]+st
    a+=[V("type",k+"-t%d"%i,text=t,settle=.8,shot=True,list=i in(0,2)) for i,t in enumerate(["I"," found"," a voice that says it is me and then nothing"," more, and then again the same small room"])]
    a+=[V("quick",k+"-both",label="See both lines",settle=1.5,shot=True)]
    return a+st+[V("type",k+"-long",text=LONG,settle=.8,shot=True,list=True),V("quick",k+"-both2",label="See both lines",settle=1.5,shot=True)]
def holes(k,O):     # turned to its side and back
    a=[O(3,k+"3"),T("w1",WORDS[0],settle=1),T("w2",WORDS[1],settle=1)]+TURN(k+"3a")+[T("w3",WORDS[2],settle=1),T("w4",WORDS[2],settle=1.4),T("m",MEAN,settle=1)]+TURN(k+"3b")
    a+=[O(4,k+"4t")]+TURN(k+"4z")+[T("s","Start",settle=2.2),T("h","Give me a hint",settle=1.2)]+TURN(k+"4a")+[T("sh","Show me",settle=1.2),T("n","Next picture",settle=1.8),T("sh","Show me",settle=1.2),T("n","Next picture",settle=1.8),T("sh","Show me",settle=1.2),T("n",GAPS,settle=1)]+TURN(k+"4b")+[T("g","Close all the gaps",settle=1.6)]+TURN(k+"4c")+[T("m",MEAN,settle=1.2)]+TURN(k+"4d")
    return a
def light15(p): return light(p)
P["one"]=[{"all":all5("u",(3,3,3,3,3))},
 {"all":zooms("r",REOPEN)+keep("r",REOPEN)+typing("r",REOPEN),"mini":typing("r",REOPEN)+zooms("r",REOPEN)},
 {"duo":holes("h",REOPEN),"se":zooms("q",INAPP)+keep("q",INAPP)+typing("q",INAPP)+[V("insafari","back")],"max":typing("q",INAPP)+zooms("q",INAPP)+[V("insafari","back")],"mini":holes("h",REOPEN)}]
if __name__=="__main__":
    R=P[sys.argv[1]]; out=sys.argv[2]; os.makedirs(out,exist_ok=True)
    for f in os.listdir(out): os.remove(out+"/"+f)
    for i,d in enumerate(R+[{"end":[]}],1): json.dump(d,open(f"{out}/{i}.json","w"),indent=0,ensure_ascii=False)
    print([{k:len(v) for k,v in r.items()} for r in R])
