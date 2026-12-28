"""Job 6 of brief 11: the logo juggles its dots, ten books of the Canon, the eleven steps. python3 walk11e.py PLAN OUTDIR"""
import json,sys,os; sys.path.insert(0,__file__.rpartition('/')[0] or '.')
import walk11d; from walk11d import *
P={"steps":walk11d.P["plain2"]}
LOGO=lambda n,**k: T(n,id="bar-title",wait=3,**dict(dict(settle=0,shot=False),**k))
RLOGO=lambda n,**k: T(n,id="reader-home",wait=3,**dict(dict(settle=0,shot=False),**k))
def film(n,steps,last=2.0): return [FILM("home-"+n),WAIT(0.4)]+steps+[WAIT(last),CUT,S(n+"-after",settle=0.3)]
def pages(x,pad=False):   # a tap on the logo from every kind of screen, each on a film of its own
    a=[ROOT]+H()+[S("j-rest"+x,settle=1)]+film("jh"+x,[LOGO("l")])
    a+=[DOWN("d",shot=False),DOWN("j-low"+x)]+film("jlow"+x,[LOGO("l")])
    a+=[BAND(1,"j-card"+x)]+film("jcard"+x,[LOGO("l")])
    for t in ("Latest","Experiments","Gallery"): a+=[tab(t,"t",shot=False,settle=1.5),DOWN("d",shot=False)]+film("j"+t[:3].lower()+x,[LOGO("l")])
    a+=newmenu(OPENP("8","j-essay"+x))+[DOWN("d",shot=False),DOWN("d",shot=False),NUDGE("nn",shot=False)]+film("jess"+x,[RLOGO("l")])
    a+=EXP("The Mirror Search","j-exp"+x)+film("jx"+x,[RLOGO("l")])
    a+=H()+[B("Search","s",shot=False,settle=1.4),FIELD,TYPE("octopus","ty",settle=2,shot=False),T("j-res"+x,id="search-row",settle=3)]+film("jse"+x,[RLOGO("l")])
    a+=SETT("j-set"+x)+[T("j-about"+x,has="Privacy policy",wait=2,settle=3)]+film("jset"+x,[RLOGO("l")])
    return a+[ROOT]
def breaks(x):
    a=[ROOT]+H()+film("jq"+x,[LOGO("q%d"%k) for k in range(7)])
    a+=film("jturn"+x,[LOGO("l"),dict(ROT("left","tt"),settle=0.5,shot=False)])+[dict(ROT("portrait","j-turn-up"+x),settle=2)]+H()
    a+=film("jband"+x,[LOGO("l"),T("j-band"+x,id="band-1",wait=1,settle=0.5,shot=False)])+[ROOT]+H()
    a+=film("jtab"+x,[LOGO("l"),tab("Latest","tl",shot=False,settle=0.2),tab("Home","th",shot=False,settle=0.2)])
    a+=film("jmenu"+x,[LOGO("l"),B("Menu","jm",shot=False,settle=0.4)])+[ROOT]+H()
    a+=film("jaway"+x,[LOGO("l"),AWAY("aw",1.5),RESUME("rr",shot=False)])+[ROOT]+H()
    a+=newmenu(OPENP("5","j-again"+x,shot=False))+[{"do":"back","name":"j-back"+x,"settle":2}]+film("jswipe"+x,[WAIT(0.2)],0.8)
    return a+[ROOT]
def held(x,ms="300",turn=True):   # the dots stand still in the air for fifteen seconds
    a=[LAUNCH("jj","-uiTestingJuggleAt",ms,settle=4),ROOT]+H()+[S("jz-rest"+x),LOGO("l"),S("jz-air"+x,settle=0.2),LOGO("l2"),S("jz-air2"+x,settle=0.2)]
    if turn: a+=[dict(ROT("left","jz-side"+x),settle=1.2),dict(ROT("portrait","jz-up"+x),settle=1.2)]
    return a+[WAIT(14),S("jz-end"+x)]
def looks_():
    a=held("")+held("-500","500",False)
    a+=[HOST("appearance","dark")]+held("-dark","420",False)+[HOST("appearance","light"),QUIT("q")]+AX5+held("-ax5")+[LAUNCH("ja",settle=4)]+film("jax",[LOGO("l")])+newmenu(OPENP("8","j-ax-essay"))+film("jaxe",[RLOGO("l")])+[ROOT]+NORMAL
    return a+[QUIT("q"),HOST("motion","reduced"),LAUNCH("jr",settle=4),ROOT]+H()+film("jstill",[LOGO("l")])+newmenu(OPENP("8","j-still-essay"))+film("jstille",[RLOGO("l")])+[HOST("motion","full"),QUIT("q"),LAUNCH("jr2",settle=4)]
TEN=("Exhalation","The Machine Stops","Player Piano","Klara and the Sun","Blindsight","The Alignment Problem","Empire of AI","Power and Progress","Blood in the Machine","The Ordinal Society")
def canon():   # ten books: the panel, the shop's button, and what Safari shows
    a=newmenu(OPENP("7","cb"))
    for k,t in enumerate(TEN):
        n="cb%d"%k; o=dict(has="Open details for "+t,web=True)
        a+=[RE(n+"-r",**o),T(n+"-open",wait=3,settle=2,**o),T(n+"-buy",has="Find on Amazon",web=True,wait=3,settle=6),dict(ST(T(n+"-addr",label="Address",wait=3,settle=1.5)),element=True),ST(LIST(n+"-addr-l")),{"do":"front","name":"fr","settle":1.5,"shot":False},T(n+"-shut",label="Close",wait=2,settle=1,web=True,shot=False)]
    return a+[ROOT]+newmenu(OPENP("7","cf",shot=False))+IN("cf",[END("cf-foot",45,settle=2),LIST("cf-l"),{"do":"drag","y1":0.3,"y2":0.72,"seconds":0.5,"hold":0.05,"name":"cf-up","settle":1}])+[ROOT]
def small(): return [LAUNCH("w-open",settle=4)]+BESIDE+[RSZ("w-small",380,500),ARR("w-half","Left")]+pages("-half")[:0]+[ROOT]+H()+film("jwh",[LOGO("l")])+[RSZ("w-tiny",380,500)]+film("jwt",[LOGO("l")])+newmenu(OPENP("8","w-essay"))+film("jwe",[RLOGO("l")])+[dict(FULL,name="w-full")]+film("jwf",[LOGO("l")])
A_=[FRESH,LAUNCH("j-open",settle=4)]
pad_=lambda s: allcards(loose(s))
P["jug"]=[{"pro":A_+pages("")+breaks(""),"se":A_+looks_()+breaks(""),"ipad":pad_(A_+pages("",True)+breaks("")),"duo":AP+pages("")[:0]+held("")+DO+[S("jo-open")]+held("-open",turn=False)+[LAUNCH("jo",settle=4)]+pages("-open")}]
P["jug2"]=[{"pro":canon()+looks_(),"ipad":pad_(small()+looks_())}]
def mid(x=""):   # the juggle held for fifteen seconds, and a finger that does something else in the meantime
    a=[]
    for k,st in enumerate(([tab("Latest","mj-latest"+x,settle=1.2),tab("Home","mj-latest-back"+x,settle=0.6)],[T("mj-band"+x,id="band-1",wait=1,settle=1.2),LOGO("l3"),S("mj-band-back"+x,settle=0.6)],[B("Menu","mj-menu"+x,settle=1.4),ROOT,S("mj-menu-back"+x,settle=0.4)],newmenu(OPENP("4","mj-essay"+x))+[RLOGO("l4"),S("mj-essay-back"+x,settle=0.6)])):
        a+=[LAUNCH("mj","-uiTestingJuggleAt","300",settle=4,shot=False),ROOT]+H()+[LOGO("l"),S("mj-air%d"%k+x,settle=0.2)]+st+[S("mj-later%d"%k+x,settle=1.5),WAIT(14),S("mj-end%d"%k+x)]
    return a
P["bold"]=[{"se":A_+canon(),"pro":mid()+walk11c.P["bold"][0]["pro"],"mini":pad_(mid())+walk11c.P["bold"][0]["mini"]}]
FG=lambda n,f,**k: dict({"do":"fingers","fingers":f,"name":n,"settle":1.6,"shot":False},**k)
F_=lambda up=2.0,down=0,id="bar-title",**k: dict(dict(id=id,down=down,up=up),**k)
def press(x=""):   # the logo under a finger
    a=[ROOT]+H()+[S("k-rest"+x,settle=1)]+film("ph"+x,[FG("k-hold"+x,[F_()],mid=1)])
    a+=[tab("Latest","t",shot=False,settle=1.5),S("k-latest"+x)]+film("pl"+x,[FG("k-off"+x,[F_(2.4,dy=170,slide=0.4)],mid=1)])+[S("k-latest2"+x,settle=0.5)]
    a+=newmenu(OPENP("8","k-essay"+x))+film("pe"+x,[FG("k-ess"+x,[F_(1.5,id="reader-home")],mid=0.8)])
    a+=[ROOT]+H()+film("pj"+x,[FG("k-jug"+x,[F_(0.06),F_(2.2,0.3)],mid=0.6)])+film("p2"+x,[FG("k-two"+x,[F_(0.06),F_(0.24,0.18)]),FG("k-three"+x,[F_(0.05),F_(0.17,0.12),F_(0.29,0.24)])])
    a+=film("ps"+x,[FG("k-scroll"+x,[F_(0.55,dy=260,slide=0.5)])])+film("pr"+x,[FG("k-scroll2"+x,[F_(1.2,dy=260,slide=0.5)],mid=0.6)])
    a+=[ROOT]+H()+film("pt"+x,[FG("k-turn"+x,[F_(3.2)],mid=0.6,turn="left",at=1.0)])+[dict(ROT("portrait","k-turn-up"+x),settle=2.5)]+[ROOT]+H()
    a+=film("pc"+x,[FG("k-card"+x,[F_(3.2),F_(1.06,1.0,id="band-1")],mid=2.4)])+[ROOT]+H()
    a+=film("pm"+x,[FG("k-menu"+x,[F_(3.2),dict(label="Menu",type="button",down=1.0,up=1.06)],mid=2.4)])+[ROOT]+H()+[S("k-rest2"+x,settle=1)]
    return a
def pressed():   # with Reduce Motion, and at the largest text
    a=[QUIT("q"),HOST("motion","reduced"),LAUNCH("ks",settle=4),ROOT]+H()+[S("k-still-rest")]+film("pq",[FG("k-still",[F_()],mid=1)])+[HOST("motion","full"),QUIT("q")]
    return a+AX5+[LAUNCH("kx",settle=4),ROOT]+H()+[S("k-ax5-rest")]+film("px",[FG("k-ax5",[F_()],mid=1)])+NORMAL+[QUIT("q"),LAUNCH("kn",settle=4),ROOT]
def photo(): return [ROOT,tab("Gallery","g",shot=False,settle=1.5),T("v-pic",id="gallery-today",wait=3,settle=2.5),{"do":"pinch","scale":2.6,"name":"v-zoom","settle":1.5},{"do":"pinch","scale":0.3,"name":"v-back","settle":1.5},{"do":"drag","x1":0.85,"y1":0.4,"x2":0.15,"y2":0.4,"hold":0,"seconds":0.2,"name":"v-next","settle":1.8},ROOT]
def duo64(): return AP+press("")[:0]+[ROOT]+H()+[S("k-rest"),LOGO("k-hold",settle=1.6,shot=True)]+held("")+DO+[S("jo-open")]+held("-open",turn=False)+[LAUNCH("jo",settle=4),ROOT]+H()+[dict(LOGO("k-press-open"),do="press",seconds=1.5,settle=1.6,shot=True)]+newmenu(OPENP("8","jo-essay"))+[dict(RLOGO("k-press-essay"),do="press",seconds=1.0,settle=2,shot=True),ROOT]
P["b64"]=[{"pro":A_+press()+pressed()+mid()+photo(),"se":A_+press()+canon(),"ipad":pad_(A_+press()+small()),"duo":duo64()}]
P["b64b"]=[{"pro":walk11d.P["plain2"][0]["pro"],"ipad":walk11d.P["plain2"][0]["ipad"],"mini":pad_(A_+pages(""))+walk11c.P["bold"][0]["mini"],"se":A_+pages("")+breaks("")}]
P["bold"]=[{"pro":walk11c.P["bold"][0]["pro"]}]
def ten(books):   # no picture of the shop: its page names the place it guesses for this machine. The sealed list has the address and the page's title
    a=A_+newmenu(OPENP("7","cb"))
    for t in books:
        n="cb%d"%TEN.index(t); o=dict(has="Open details for "+t,web=True)
        a+=[RE(n+"-r",**o),T(n+"-open",wait=3,settle=2,**o),T(n+"-buy",has="Find on Amazon",web=True,wait=3,settle=9,shot=False),dict(ST(T(n+"-addr",label="Address",wait=3,settle=1.5,shot=False)),element=True),ST(LIST(n+"-addr-l")),{"do":"front","name":"fr","settle":1.5,"shot":False},{"do":"back","name":n+"-back","settle":1.8}]
    return a+[ROOT]
P["bold"]=[{"pro":ten([TEN[5]])+walk11c.P["bold"][0]["pro"]}]
P["ten"]=[{"se":ten(TEN[1:6]),"pro":ten(TEN[6:]+TEN[:1])}]
W_=walk11.P["steps"]
P["nine"]=[{"pro":A_+W_[0]["pro"]+W_[1]["pro"],"ipad":pad_(A_)+W_[0]["ipad"]+W_[1]["ipad"],"se":ten(TEN[1:]+TEN[:1])},{"pro":W_[2]["pro"],"ipad":W_[2]["ipad"]}]
if __name__=="__main__":
    R=P[sys.argv[1]]; out=sys.argv[2]; os.makedirs(out,exist_ok=True)
    for f in os.listdir(out): os.remove(out+"/"+f)
    for i,d in enumerate(R+([] if "live" in sys.argv else [{"end":[]}]),1): json.dump(d,open(f"{out}/{i}.json","w"),indent=0)
    print([{k:len(v) for k,v in r.items()} for r in R])
