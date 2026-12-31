"""Brief 20: what is new in build 67. python3 walk20.py PLAN OUTDIR. Stands on walk18.py."""
import json,sys,os
import walk18 as q
from walk18 import w,y,conv,XP,PG,AP,A_,pad_,SEEC,E5,LS,SPK,SHUTX
P=q.P; P.clear()
D4=("se","max","duo","mini")
PAD=lambda k,s: pad_(w.loose(s)) if k in("mini","ipad") else s
ONE="A voice, and nobody"
FOUR="When I look for the one who is looking I only ever find another look, and then a small warm feeling somewhere behind my eyes"
BOX=lambda n: PG("spot",n,**{"as":"f","type":"field","settle":0})
def box(n,text=""):   # The Mirror Search up to step 7, the cursor in the box
    return XP(1,n)+conv([y.T("s","Start",settle=1)]+y.steps1(6)+[y.T(n+"-field",type="field",settle=1.5)]+([y.V("type",n+"-t",text=text,settle=1)] if text else []))+[BOX(n+"-box"),PG("keyboard",n+"-kb",settle=0),w.S(n+"-rest",settle=.3)]
# ---- job 1, point 1 ----
def turned(n,text,times=10,film=True):   # there and back; where the box stands 2.3 seconds after it, with nothing touched
    a=box(n,text)+([w.FILM("home-"+n)] if film else [])
    for j in range(1,times+1):
        side="left" if j%2 else "right"; m="%s-%02d"%(n,j)
        a+=[w.ROT(side,m+"-side",settle=2.2)]+([w.S(m+"-side",settle=0),BOX(m+"-sidebox")] if j in(1,2,5) else [])
        a+=[w.ROT("portrait",m+"-up",settle=2.3),w.S(m+"-up",settle=0),BOX(m+"-box")]
    return a+([w.CUT] if film else [])+[PG("keyboard",n+"-kb2",settle=0)]
def quickturns(n):   # there and back within a second; a turn, then a finger that scrolls away by hand at once; a turn, then a letter at once
    a=box(n,ONE)+[w.FILM("home-"+n)]
    for j in (1,2,3): a+=[w.ROT("left",n+"-q%d"%j,settle=.7),w.ROT("portrait",n+"-qu%d"%j,settle=2.5),w.S(n+"-quick%d"%j,settle=0),BOX(n+"-quickbox%d"%j)]
    for j in (1,2,3): a+=[w.ROT("left",n+"-h%d"%j,settle=2.2),w.ROT("portrait",n+"-hu%d"%j,settle=.9),PG("drag",n+"-hand%d"%j,x1=.93,x2=.93,y1=.18,y2=.42,plain=True,speed=700,settle=.2),BOX(n+"-handbox%da"%j),w.S(n+"-hand%d"%j,settle=2),BOX(n+"-handbox%db"%j)]
    for j in (1,2): a+=[w.ROT("left",n+"-l%d"%j,settle=2.2),w.ROT("portrait",n+"-lu%d"%j,settle=.5)]+conv([y.V("type",n+"-letter%d"%j,text=" a",settle=2)])+[w.S(n+"-letters%d"%j,settle=0),BOX(n+"-letterbox%d"%j)]
    return a+[w.CUT]+conv([y.T(n+"-both","See both lines",settle=1.5,shot=True)])
def panes(n,text):   # an iPad's window changed with the cursor in the box: narrower, lower, both, and lower alone
    a=[dict(w.FULL,shot=False),w.RSZ(n+"-start",700,720)]+box(n,text)+[w.FILM("home-"+n)]
    for k,(ww,hh) in enumerate(((400,720),(700,720),(700,520),(400,520),(400,720),(560,600),(700,720)),1):
        a+=[w.RSZ(n+"-%d"%k,ww,hh,settle=2.3),BOX(n+"-%d-box"%k),PG("keyboard",n+"-%d-kb"%k,settle=0)]
    return a+[w.CUT]+[x for t in ("Left","Right","Fill") for x in (w.ARR(n+"-"+t.lower(),t,settle=2.5),BOX(n+"-"+t.lower()+"-box"),PG("keyboard",n+"-"+t.lower()+"-kb",settle=0))]+[dict(w.FULL,shot=False)]
P["turn"]=[{k:PAD(k,A_+turned("e","")) for k in D4},{k:PAD(k,turned("o",ONE)) for k in D4},{k:PAD(k,turned("f",FOUR)) for k in D4},{k:PAD(k,quickturns("k")) for k in D4}]
P["pane"]=[{k:PAD(k,A_+panes("p","")+panes("q",ONE)+panes("r",FOUR)) for k in("mini","ipad")}]
# ---- job 1, point 2 ----
MORE=lambda n="sp": AP("spot",n,**{"as":"more","has":"Load more","type":"button","settle":0})
SP=lambda k,t,**x: dict({"spot":k,"at":t},**x)
def opened(): return [w.ROOT]+w.H()+[w.MENU(),SEEC("more",id="menu-more"),w.WAIT(1),MORE()]
def loads():
    a=[]
    for g in (.2,.4,.6,1.0):
        for j in (1,2,3): n="g%02d-%d"%(round(g*10),j); a+=opened()+[AP("seq",n,taps=[SP("more",0),SP("more",g)],settle=2.2,shot=True)]
    a+=opened()+[AP("seq","four",taps=[SP("more",0),SP("more",.15),SP("more",.35),SP("more",.6)],settle=2.2,shot=True),LS("four-l")]
    for g in (.85,.95,1.1):   # one honest press on the card that has come up there, as soon as it can be
        for j in (1,2): n="h%03d-%d"%(round(g*100),j); a+=opened()+[AP("seq",n,taps=[SP("more",0),SP("more",g)],settle=2.2,shot=True)]
    for j in (1,2): a+=opened()+[AP("seq","scroll%d"%j,taps=[SP("more",0),SP("more",.25,dy=-230,secs=.25)],settle=1.2,shot=True),LS("scroll%d-l"%j)]   # a finger that scrolls within the 0.8 seconds
    return a+[w.ROOT]
def shuts():   # Load more, Close within the 0.8 seconds, the Menu again, a card at once
    a=[w.ROOT]+w.H()+[AP("spot","sm",**{"as":"menu","label":"Menu","type":"button"}),w.MENU(),w.WAIT(.6),AP("spot","sx",**{"as":"shut","label":"Close","type":"button"}),AP("spot","sc",**{"as":"card","has":"Can Artificial Minds Feel","type":"button"}),LS("shut-l")]
    for j,(c,m,t) in enumerate(((.25,.85,1.5),(.25,.7,1.2),(.4,1.0,1.6),(.15,.6,1.1)),1): a+=opened()+[AP("seq","shut%d"%j,taps=[SP("more",0),SP("shut",c),SP("menu",m),SP("card",t)],settle=2.4,shot=True)]
    for j in (1,2): a+=opened()+[AP("seq","shutslow%d"%j,taps=[SP("more",0),SP("shut",.3)],settle=.6,shot=True),w.MENU("shutslow%d-menu"%j,shot=True),AP("tap","shutslow%d-card"%j,has="Can Artificial Minds Feel",type="button",settle=2.4,shot=True)]
    return a+[w.ROOT]
def loadvo(): return opened()+[AP("vo","vl-more",label="Load more",settle=0),AP("vo","vl-card",label="5, A Likely Story",tall=260,settle=2.5,shot=True)]+opened()+[AP("vo","vl-more2",label="Load more",settle=.1),SPK("vl-stops"),AP("vo","vl-card2",label="5, A Likely Story",tall=260,settle=2.5,shot=True),w.ROOT]
P["load"]=[{k:PAD(k,A_+loads()) for k in D4},{k:PAD(k,shuts()+loadvo()) for k in D4}]
P["load"][0]["ipad"]=PAD("ipad",A_+loads())
P["load"][1]["ipad"]=PAD("ipad",shuts()+loadvo())
del P["load"][0]["ipad"],P["load"][1]["ipad"]
# ---- job 1, point 3 ----
FLICK=lambda n,up=True,**k: PG("drag",n,x1=.5,x2=.5,y1=.78 if up else .3,y2=.3 if up else .78,secs=.14,rest=0,hold=0,**dict(dict(settle=0),**k))
def places(i,tries,x=""):   # flicks, then the app is ended after d seconds, and opened again. The film has the last picture before the end
    a=[]
    for j,(k,d,how) in enumerate(tries,1):
        n="p%s%s-%d"%(i,x,j)
        a+=[w.LAUNCH(n+"-open",settle=2.5)]+w.newmenu(w.OPENP(i,n+"-in",shot=False))+[w.FILM("home-"+n)]+([w.HOST("busy","apps")] if how=="busy" else [])+[FLICK(n+"-f%d"%m,settle=.35) for m in range(1,k)]+[FLICK(n+"-last")]+([w.WAIT(d)] if d else [])
        if how=="home": a+=[{"do":"home","name":n+"-home","settle":1,"shot":False}]
        a+=[dict(w.QUIT(n+"-quit"),settle=.6,shot=False),w.CUT,w.LAUNCH(n+"-back",settle=4),w.S(n+"-kept",settle=0),PG("list",n+"-l",settle=0)]
    return a+[w.ROOT]
CAM=[(6,0,""),(6,.3,""),(3,1,""),(9,0,""),(6,2,""),(4,.5,"home"),(12,.2,""),(6,3,"")]
FEW=[(6,0,""),(9,.5,""),(4,2,"")]
P["place"]=[{k:PAD(k,A_+places("10",CAM)) for k in D4},{"se":places("4",FEW)+places("8",FEW),"max":places("2b",FEW)+places("5",FEW),"duo":places("3",FEW)+places("7",FEW),"mini":PAD("mini",places("9",FEW)+places("6a",FEW))},
 {k:PAD(k,places(i,FEW)+places("10",[(6,0,""),(8,.4,"")],"z")) for k,i in(("se","2b"),("max","4"),("duo","8"),("mini","4"))}]
# ---- job 2 ----
QK=lambda n,lab,**k: y.V("quick",n,label=lab,**dict(dict(settle=0),**k))
def brisk(p):   # the five as fast as somebody goes who knows them: a press as soon as the next button is there
    a=XP(1,p+"1")+conv([y.FILM("film-"+p),QK("s","Start")]+[QK(p+"1-%d"%i,x) for i,x in enumerate(y.A1,1)]+[QK(p+"1-k","Keep it to myself",settle=1.2,shot=True,list=True)])
    a+=XP(2,p+"2")+conv([QK("s","Start")]+[z for i in range(1,9) for z in (QK(p+"2-g%d"%i,"Human" if i%2 else "Machine"),QK(p+"2-n%d"%i,"Next" if i<8 else "See results"))]+[y.S(p+"2-end",settle=1.2),y.V("read",p+"2-score",texts=["You got"])])
    a+=XP(3,p+"3")+conv([QK(p+"3-w%d"%i,x) for i,x in enumerate(y.WORDS,1)]+[QK(p+"3-m",y.MEAN,settle=1.2,shot=True)])
    a+=XP(4,p+"4")+conv([QK("s","Start")]+[z for i in range(1,4) for z in (QK(p+"4-s%d"%i,"Show me"),QK(p+"4-n%d"%i,"Next picture" if i<3 else y.GAPS))]+[QK(p+"4-g","Close all the gaps"),QK(p+"4-m",y.MEAN,settle=1.2,shot=True)])
    a+=XP(5,p+"5")+conv([y.LQ(p+"5-b","black",4),y.LQ(p+"5-r","red",7),QK(p+"5-m",y.MEAN,settle=1.2,shot=True),y.CUT])
    return a+[w.ROOT]
def share(n="sh"):   # "Share this article" and its neighbours, filmed: is the press seen before it acts?
    return w.newmenu(w.OPENP("10",n+"-in",shot=False))+[w.END("ff",45,shot=False,settle=1.5),w.FILM("home-"+n)]+[x for j in (1,2,3) for x in [w.WAIT(.5),PG("quick",n+"%d"%j,has="Share this article",settle=1.4,shot=True)]+q.SHUTP]+[w.CUT,w.ROOT]
P["five"]=[{k:PAD(k,A_+conv(y.all5("u",(3,3,3,3,3)))) for k in("se","mini")},{k:PAD(k,brisk("v")+conv(y.filmed("f"))+share()) for k in("se","mini")}]
# ---- what the first run left open ----
def sidefour(n="sf"):   # four lines, the phone on its side: line 4 has the cursor; is it in sight, and after a letter?
    a=box(n,FOUR)
    for j in (1,2,3): a+=[w.ROT("left",n+"%d-side"%j,settle=2.2),w.S(n+"%d-side"%j,settle=0)]+conv([y.V("type",n+"%d-letter"%j,text=" b",settle=1.5,shot=True)],side=True)+[BOX(n+"%d-box"%j),w.ROT("portrait",n+"%d-up"%j,settle=.3,burst=14,gap=.05)]
    return a+[w.ROOT]
def scrolls(p="sc"):   # Load more, then a finger that scrolls the cards after t seconds; the same finger with no Load more before it
    D=dict(dy=-230,secs=.25); a=[]
    for t in (.25,.5,.7,1.2,.25,.5,1.2): n="%s%03d-%d"%(p,round(t*100),len(a)); a+=opened()+[AP("seq",n,taps=[SP("more",0),SP("more",t,**D)],settle=1.4,shot=True)]
    for j in (1,2): a+=opened()+[AP("seq",p+"none-%d"%j,taps=[SP("more",0,**D)],settle=1.4,shot=True)]
    return a+[w.ROOT]
P["place"].append({"se":scrolls(),"max":scrolls(),"duo":scrolls(),"mini":PAD("mini",scrolls())})
P["five"].append({"se":PAD("se",sidefour()),"mini":PAD("mini",sidefour())}); P["five"][2]={k:PAD(k,loadvo())+P["five"][2][k] for k in P["five"][2]}
P["place"].append({"se":[],"max":sidefour(),"duo":sidefour(),"mini":[]})
_p=P["place"]; P["place"]=[_p[0],{k:_p[3][k]+_p[4][k] for k in D4},_p[1],_p[2]]
_f=P["five"]; P["rest"]=[dict(_f[0],ipad=P["pane"][0]["ipad"]),dict(_f[1],ipad=[]),dict(_f[2],ipad=PAD("ipad",loadvo()+scrolls())),{"se":[],"mini":P["pane"][0]["mini"][2:],"ipad":[]}]
# ---- point 3 as a person quits: the app leaves the screen first (it writes its state then), and is ended after that ----
def leaves(i,tries,x="",duo=False):
    a=[]
    for j,(k,d) in enumerate(tries,1):
        n="q%s%s-%d"%(i,x,j)
        a+=[w.LAUNCH(n+"-open",settle=2.5)]+w.newmenu(w.OPENP(i,n+"-in",shot=False))+[w.FILM("home-"+n)]+[FLICK(n+"-f%d"%m,settle=.35) for m in range(1,k)]+[FLICK(n+"-last")]+([w.WAIT(d)] if d else [])+([w.S(n+"-before",settle=0)] if duo else [])
        a+=[dict(q.SETAPP,name=n+"-away",settle=1.2) if duo else {"do":"home","name":n+"-home","settle":1.2,"shot":False}]
        a+=[dict(w.QUIT(n+"-quit"),settle=.6,shot=False),w.CUT,w.LAUNCH(n+"-back",settle=4),w.S(n+"-kept",settle=0),PG("list",n+"-l",settle=0)]
    return a+[w.ROOT]
LV=[(6,0),(4,.3),(7,.8),(5,1.5),(3,0),(8,.3),(5,.8)]; LF=[(6,0),(4,.6)]
P["leave"]=[{"se":[],"max":[],"duo":[],"mini":PAD("mini",A_+leaves("10",LV))},
 {"se":A_+leaves("10",LV),"max":A_+leaves("10",LV),"duo":A_+leaves("10",LV,duo=True),"mini":PAD("mini",leaves("4",LF)+leaves("8",LF)+leaves("9",LF))},
 {"se":leaves("4",LF)+leaves("2b",LF),"max":leaves("5",LF)+leaves("8",LF),"duo":leaves("3",LF,duo=True)+leaves("7",LF,duo=True),"mini":PAD("mini",leaves("10",LV[:4],"z"))}]
# ---- the iPad's window, again: the six answers in the full window, then a smaller window, then the box ----
def panes2(n,text):
    a=[dict(w.FULL,shot=False)]+XP(1,n)+conv([y.T("s","Start",settle=1)]+y.steps1(6))+[w.RSZ(n+"-small",620,760,settle=2)]+conv([y.T(n+"-field",type="field",settle=1.8)]+([y.V("type",n+"-t",text=text,settle=1)] if text else []))
    a+=[BOX(n+"-box"),PG("keyboard",n+"-kb",settle=0),w.S(n+"-rest",settle=.3),w.FILM("home-"+n)]
    for k,(ww,hh) in enumerate(((380,480),(640,480),(380,480),(520,400),(640,640)),1): a+=[w.RSZ(n+"-%d"%k,ww,hh,settle=2.4),BOX(n+"-%d-box"%k),PG("keyboard",n+"-%d-kb"%k,settle=0)]
    a+=[w.CUT,w.ARR(n+"-left","Left",settle=2.5),BOX(n+"-left-box"),PG("keyboard",n+"-left-kb",settle=0),dict(w.FULL,name=n+"-full",settle=2.4),BOX(n+"-full-box"),PG("keyboard",n+"-full-kb",settle=0)]
    return a+conv([y.V("type",n+"-more",text=" x",settle=1,shot=True)])+[BOX(n+"-more-box")]
P["pane2"]=[{k:PAD(k,A_+panes2("p","")+panes2("q",ONE)+panes2("r",FOUR)+[dict(w.FULL,shot=False)]) for k in("mini","ipad")},{"mini":PAD("mini",loadvo()),"ipad":PAD("ipad",loadvo()),"se":loadvo()}]
P["pane2"][0]["se"]=[]
# ---- point 3 from the App Switcher: a slow finger up from the lower edge, then the card is thrown up ----
def switch(i,tries,x=""):
    a=[]
    for j,(k,d) in enumerate(tries,1):
        n="s%s%s-%d"%(i,x,j)
        a+=[w.LAUNCH(n+"-open",settle=2.5)]+w.newmenu(w.OPENP(i,n+"-in",shot=False))+[w.FILM("home-"+n)]+[FLICK(n+"-f%d"%m,settle=.35) for m in range(1,k)]+[FLICK(n+"-last")]+([w.WAIT(d)] if d else [])
        a+=[PG("drag",n+"-away",x1=.5,x2=.5,y1=.997,y2=.6,secs=.45,rest=0,hold=.8,settle=.4),w.S(n+"-cards",settle=0),PG("drag",n+"-throw",aslast=True,x1=.5,x2=.5,y1=.5,y2=.03,secs=.15,rest=0,hold=0,settle=1.5),w.S(n+"-gone",settle=.3),w.CUT,w.LAUNCH(n+"-back",settle=4),w.S(n+"-kept",settle=0),PG("list",n+"-l",settle=0)]
    return a+[w.ROOT]
SW=[(4,0),(5,.3),(3,0),(4,.8)]
P["switch"]=[{"max":A_+switch("10",SW)+switch("4",SW[:2]),"mini":PAD("mini",A_+switch("10",SW)+switch("4",SW[:2]))}]
if __name__=="__main__": q.write(sys.argv[1],sys.argv[2],"live" in sys.argv)
