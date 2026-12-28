"""Jobs 3, 4 and 5 of brief 11. python3 walk11c.py PLAN OUTDIR"""
import json,sys,os; sys.path.insert(0,__file__.rpartition('/')[0] or '.')
import walk11b; from walk11b import *
P={}
def tour(x,i="2b"):   # every kind of screen once
    g="q"+x
    a=[LAUNCH("t-open"+x,settle=4),ROOT,tab("Home","t-home"+x,settle=2),{"do":"until","id":"band-4","name":"b","max":7,"from":0.7,"to":0.45,"shot":False},T("t-card"+x,id="band-4",wait=2,settle=1.8),ROOT,tab("Latest","t-latest"+x,settle=1.5),tab("Gallery","t-gal"+x,settle=2.5),tab("Experiments","t-exp"+x,settle=1.5),ROOT,tab("Home","h",shot=False)]
    a+=[B("Menu","t-menu"+x,settle=1.6),ROOT,B("Search","s",shot=False,settle=1.4),FIELD,TYPE("memory","t-typed"+x,settle=1.8),ROOT]+SETT("t-set"+x)+[LIST("t-set-l"+x),DOWN("t-set-low"+x),ROOT,B("Share","t-share"+x,settle=1.6,wait=2),ROOT]
    a+=newmenu(OPENP(i,g))+IN(g,[DOWN(g+"-d1"),DOWN(g+"-d2"),NUDGE(g+"-n"),B("Contents",g+"-contents",wait=2,settle=1.6),ROOT])
    a+=EXP("Where the Light Begins",g+"x")+[ROOT,tab("Gallery","g",shot=False),T("t-pic"+x,id="gallery-today",wait=3,settle=2.5,scroll=True),T("t-note"+x,id="viewer-about",wait=1.5,settle=1.4),B("More","t-more"+x,settle=1.4),ROOT]
    return a
def both(f): return {"pro":f(),"mini":allcards(loose(f()))}
LANG=lambda l,x: [QUIT("q"),HOST("lang",l)]+tour(x)
def tongues(): return LANG("ar_SA","-ar")+LANG("hi_IN","-hi")+LANG("de_DE","-de")+LANG("ja_JP","-ja")+[QUIT("q"),HOST("lang","en_US")]
SW=lambda n,has: [AC(has,n,type="switch")]
def seti(names,x):   # the switches in the system's own Settings
    a=[{"do":"home","name":"h","settle":1.5,"shot":False},SET({"do":"openapp","name":"set"+x,"settle":2}),AC("Accessibility","set-acc"+x),AC("Display & Text Size","set-dts"+x)]
    for k,n in enumerate(names): a+=[SET({"do":"until","label":n,"type":"switch","name":"set-u%d"%k+x,"max":5,"from":0.7,"to":0.45,"shot":False}),SET(T("set-%d"%k+x,label=n,type="switch",wait=2,settle=1.6,ox=142,element=False))]
    return a+[SET({"do":"home","name":"h","settle":1,"shot":False})]
def looks():
    a=[QUIT("q"),HOST("clock","24")]+seti(["Bold Text","Reduce Transparency"],"-bold")+tour("-bold")
    a+=seti(["Bold Text","Reduce Transparency"],"-plain")+[HOST("contrast","enabled")]+tour("-contrast")+[HOST("contrast","disabled"),HOST("motion","reduced")]+tour("-still","6b")+[HOST("motion","full"),HOST("appearance","dark")]+tour("-dark","4")+[HOST("appearance","light")]
    return a
def large(): return AX5+tour("-ax5")+[ROOT]+NORMAL
def full():   # the disk fills while the gallery is being kept
    a=[SWAP("this",True),LAUNCH("d-open",settle=4),ROOT,QUIT("q"),HOST("disk","full"),LAUNCH("d-open2",settle=4)]+SETT("d-set")+[T("d-keep",id="keep-gallery",settle=2),WAIT(15),S("d-later"),LIST("d-later-l"),WAIT(10),S("d-later2"),ROOT,tab("Gallery","d-gal",settle=2),DOWN("d-gal1"),DOWN("d-gal2"),ROOT]+newmenu(OPENP("5","d-essay"))+[DOWN("d-e1"),ROOT]
    return a+[QUIT("q"),HOST("disk","free"),LAUNCH("d-free",settle=4)]+SETT("d-free-set")+[LIST("d-free-l"),T("d-free-keep",id="keep-gallery",settle=2),WAIT(15),S("d-free-later"),LIST("d-free-later-l"),ROOT]
P["set2"]=[both(looks),both(lambda: large()+full())]
def firstdark():   # the very first start with no connection
    a=[NET("none"),SITE("site"),SWAP("this",True),FILM("home-first-none"),START("fn"),WAIT(6),CUT,S("n1-open",settle=1),LIST("n1-l")]
    a+=[ROOT,tab("Latest","n1-latest",settle=2),tab("Experiments","n1-exp",settle=1.5),tab("Gallery","n1-gal",settle=3)]+[DOWN("n1-gal%d"%k,settle=1.6) for k in range(1,7)]+[tab("Gallery","g",shot=False,settle=1.5),T("n1-pic",id="gallery-today",wait=3,settle=3)]+[{"do":"drag","x1":0.85,"y1":0.4,"x2":0.15,"y2":0.4,"hold":0,"seconds":0.2,"name":"n1-next%d"%j,"settle":2.5} for j in range(1,4)]+[ROOT]
    a+=newmenu(OPENP("5","n1-essay"))+[W("n1-essay",max=9),ROOT]+EXP("The Stitched Movie","n1-x4")+[ROOT]+H()+[B("Search","s",shot=False,settle=1.4),FIELD,TYPE("thermostat","n1-typed",settle=1.8),T("n1-found",id="search-row",settle=3),ROOT]+SETT("n1-set")+[T("n1-keep",id="keep-gallery",settle=3),WAIT(4),S("n1-keep2"),T("n1-about-row",has="Privacy policy",settle=3),ROOT]
    a+=[NET("fast"),WAIT(12),S("n1-back"),ROOT,tab("Gallery","n1-gal-back",settle=3),DOWN("n1-gal-b1",settle=2),DOWN("n1-gal-b2",settle=2)]+SETT("n1-set2")+[ROOT]
    return a
def slow():
    a=[NET("slow"),SWAP("this",True),FILM("home-first-slow"),START("fs"),WAIT(6),CUT,S("s1-open",settle=1),ROOT,tab("Gallery","s1-gal",settle=0.6),S("s1-gal-b",settle=3)]+[DOWN("s1-gal%d"%k,settle=0.5) for k in range(1,6)]+[S("s1-gal-c",settle=4),T("s1-pic",id="gallery-today",wait=2,settle=0.5,scroll=True),S("s1-pic2",settle=3)]+[{"do":"drag","x1":0.85,"y1":0.4,"x2":0.15,"y2":0.4,"hold":0,"seconds":0.2,"name":"s1-next%d"%j,"settle":0.6} for j in range(1,4)]+[S("s1-next-later",settle=3),ROOT]
    return a+newmenu(OPENP("5","s1-essay"))+[W("s1-essay",max=6),ROOT,NET("fast")]
def photos():   # Photos refused, then asked for again
    a=[LAUNCH("ph-open",settle=3),ROOT,tab("Gallery","g",shot=False),T("ph-pic",id="gallery-today",wait=3,settle=2.5),B("More","m",settle=1.2,shot=False),B("Save to Photos","ph-ask",settle=2.5),SB(LIST("ph-ask-l")),SB(T("ph-refused",id="kTCCServicePhotosAdd-deny-button",type="button",wait=3,settle=1)),S("ph-after",settle=0.6),LIST("ph-after-l"),S("ph-after2",settle=3)]
    a+=[B("More","m",settle=1.2,shot=False),B("Save to Photos","ph-again",settle=1.2),LIST("ph-again-l"),S("ph-again2",settle=2),T("ph-settings",has="Settings",type="button",wait=1,settle=4),SET(LIST("ph-settings-l")),{"do":"front","name":"ph-front","settle":2},ROOT]
    return a
def idle(essay,state,mins=13):   # left alone inside an essay, longer than the ten minutes after which the app asks the site again; the site changes meanwhile
    a=[SITE("site"),LAUNCH("id-open",settle=3)]+newmenu(OPENP(essay,"id-essay"))+[DOWN("d%d"%j,shot=False,settle=2.5) for j in range(8)]+[NUDGE("id-place"),ASK("id-a"),SITE(state),{"do":"home","name":"id-home","settle":2},WAIT(60*mins)]
    a+=[dict({"do":"front","name":"id-front","settle":0.2},burst=5,gap=0.4),S("id-later",settle=2),ASK("id-b"),DOWN("id-down"),NUDGE("id-nudge"),B("Contents","id-contents",wait=2,settle=1.6),SHUTS,ROOT,S("id-tabs")]+H()+[HAS("id-strip",id="continue-reading"),T("id-strip-open",id="continue-reading",wait=2,settle=3.5),ROOT]
    return a
def shop():   # a book of the Canon, and the line under the page
    return newmenu(OPENP("7","cn"))+IN("cn",[RE("cn-r",has="Open details for Exhalation",web=True),T("cn-book",has="Open details for Exhalation",web=True,wait=3,settle=3),LIST("cn-book-l")])+[ROOT]+newmenu(OPENP("7","cn2",shot=False))+IN("cn2",[END("cn2-foot",45,settle=2),LIST("cn2-l")])+[ROOT]
def photos2():   # Photos refused, Cancel, and asked for again
    a=[LAUNCH("pi-open",settle=3),ROOT,tab("Gallery","g",shot=False),T("pi-pic",id="gallery-today",wait=3,settle=2.5),B("More","m",settle=1.2,shot=False),B("Save to Photos","pi-ask",settle=2.5),SB(T("pi-refused",id="kTCCServicePhotosAdd-deny-button",type="button",wait=3,settle=1.5)),B("Cancel","pi-cancel",settle=1)]
    return a+[B("More","m",settle=1.2,shot=False),B("Save to Photos","pi-again",settle=2),B("Cancel","pi-cancel2",settle=1),ROOT]
def setlinks():   # every row of Settings that leads somewhere
    a=[]
    for k,w in enumerate(("About Artificial Minds","Privacy policy")): a+=SETT("sl-set%d"%k)+[T("sl-row%d"%k,has=w,wait=2,settle=3.5),DOWN("sl-row%d-d"%k),ROOT]
    return a+SETT("sl-set2")+[T("sl-send",has="Send a message",wait=2,settle=6),{"do":"front","name":"sl-front","settle":2},S("sl-after"),ROOT]
OLDL=[{"do":"openurl","url":"https://artificial-minds.org/feeding-an-ai-agent-the-facts/your-order-is-on-the-truck.html","name":"id-link","settle":4},{"do":"front","name":"id-link-front","settle":2},ROOT]
P["set1"]=[both(tongues)]
P["open"]=[{"se":idle("8","gone",11)+photos2()+setlinks(),"ipad":allcards(loose(idle("8","off",11)+OLDL))}]
def sw2(x,pts):   # Bold Text and Reduce Transparency by their places on the screen
    a=[{"do":"home","name":"h","settle":1.5,"shot":False},SET({"do":"openapp","name":"set"+x,"settle":2}),AC("Accessibility","set-acc"+x),AC("Display & Text Size","set-dts"+x)]
    return a+[SET({"do":"tapxy","x":p,"y":q,"name":"set-%d"%k+x,"settle":3}) for k,(p,q) in enumerate(pts)]+[SET({"do":"home","name":"h","settle":1,"shot":False})]
_PP=((.848,.183),(.848,.4657)); _MM=((.912,.1147),(.912,.3327))
P["bold"]=[{"pro":[QUIT("q")]+sw2("-bold",_PP)+tour("-bold"),"mini":allcards(loose([QUIT("q")]+sw2("-bold",_MM)+tour("-bold")))}]
P["review"]=[{"pro":firstdark()+slow()+photos()+shop(),"mini":allcards(loose(firstdark()+slow()+photos())),"se":idle("10","word"),"ipad":allcards(loose(idle("8","gone")))}]
WEB=["can-artificial-minds-feel/can-artificial-minds-feel","artificial-minds-and-the-law/artificial-minds-and-the-law","why-so-much-data/who-learns-faster-a-toddler-or-a-chatbot","did-ai-write-this/a-likely-story","artificial-mind-of-your-own/a-talking-machine-of-your-own","A-Salon-of-Witnesses/who-killed-aldous-finch","A-Salon-of-Witnesses/how-attention-works-in-a-transformer","AI-future-canon/ai-future-canon","feeding-an-ai-agent-the-facts/your-order-is-on-the-truck","folding-a-protein-folding-a-shirt/folding-a-protein-folding-a-shirt","lora-fine-tuning/same-camera-new-lens"]
EXPS=["c01-mirror-search","c03-two-reports","c05-grammar-trap","c09-stitched-movie","c08-where-light-begins"]
SW_=lambda n,m=150,f=0.86: ST(LONG(n,max=m,**{"from":f}))
def pageweb(k,f=0.86): p=WEB[k]; n="w%d"%k; return [HOST("browse",p+".html"),S(n+"-first",settle=4),SW_(n,150,f)]
def searchweb():
    n="ws"; a=[HOST("browse","index.html"),S(n+"-home",settle=4),ST(LIST(n+"-l"))]
    for j,w in enumerate(("Search","Site map")): pass
    a+=[ST(T(n+"-open",label="Search the site",wait=3,settle=2)),ST(LIST(n+"-open-l")),FILM("home-web-search"),ST(TYPE("thermostat",n+"-typed",settle=2.5)),CUT,ST(LIST(n+"-typed-l")),S(n+"-later",settle=2),ST(DOWN(n+"-down")),ST(DOWN(n+"-down2")),HOST("browse","site-map/site-map.html"),S(n+"-map",settle=4),ST(LIST(n+"-map-l")),ST(T(n+"-map-field",label="Search the site",wait=3,settle=2)),FILM("home-web-map"),ST(TYPE("thermostat",n+"-map-typed",settle=2.5)),CUT,S(n+"-map-later",settle=2)]
    a+=[HOST("browse","index.html"),S(n+"-h2",settle=3),ST(T(n+"-menu",label="Menu",wait=3,settle=2)),ST(LIST(n+"-menu-l")),ST(DOWN(n+"-menu-d"))]
    return a
def appx(k,n,rows):   # the folded appendix in Safari
    return [HOST("browse",WEB[k]+".html"),S(n+"-first",settle=4),ST(END(n+"-foot",45,settle=2))]+sum([[ST(RE(n+"-r%d"%j,has=r,type="button")),ST(T(n+"-o%d"%j,has=r,type="button",wait=2,settle=1.5)),ST(DOWN(n+"-d%d"%j)),ST(DOWN(n+"-e%d"%j)),ST(T(n+"-x%d"%j,label="Close",type="button",wait=2,settle=1.5))] for j,r in enumerate(rows)],[])
P["web1"]=[{"sea":searchweb()+appx(10,"a10",ROWS["10"]),"proa":searchweb()+appx(8,"a8",ROWS["8"]),"seb":sum([pageweb(k) for k in (0,1)],[]),"prob":sum([pageweb(k) for k in (2,3)],[])},{"sea":sum([pageweb(k) for k in (4,)],[]),"proa":sum([pageweb(k) for k in (5,6)],[]),"seb":sum([pageweb(k) for k in (7,)],[]),"prob":sum([pageweb(k) for k in (8,9)],[])}]
P["web2"]=[{"sea":pageweb(4,.7)+pageweb(8,.7),"proa":sum([[HOST("browse","can-artificial-minds-feel/"+e+".html"),S("x-"+e[:3],settle=3),SW_("x-"+e[:3]+"w",30)] for e in EXPS],[]),"seb":pageweb(5,.7)+pageweb(1,.7),"prob":pageweb(10)+pageweb(0)}]
P["web3"]=[{"sea":searchweb()+pageweb(3,.7),"proa":searchweb()+pageweb(1),"seb":pageweb(7,.7)+pageweb(0,.7),"prob":pageweb(4)+pageweb(7)}]
P["websearch"]=[{"sea":searchweb(),"proa":searchweb()}]
def searchweb2(n="wt"):   # the address that the magnifying glass on Home leads to (a link in Safari is never tapped here), the word typed, the field tapped again, Clear; then the same from the site map's own button
    L=lambda nm: ST(LIST(nm))
    a=[HOST("browse","index.html"),S(n+"-home",settle=4),FILM("home-web-search"),HOST("browse","site-map/site-map.html#search"),S(n+"-open",settle=4),L(n+"-open-l"),ST(T(n+"-field",type="field",web=True,wait=3,settle=2)),ST(TYPE("thermostat",n+"-typed",settle=0.6)),S(n+"-later",settle=2.5),L(n+"-later-l"),ST(T(n+"-again",type="field",web=True,wait=2,settle=2)),L(n+"-again-l"),CUT]
    a+=[ST(DOWN(n+"-down")),ST(DOWN(n+"-down2")),HOST("browse","site-map/site-map.html"),S(n+"-map",settle=4),FILM("home-web-map"),ST(T(n+"-map-open",label="search",type="button",web=True,wait=3,settle=2.5)),ST(TYPE("thermostat",n+"-map-typed",settle=0.6)),S(n+"-map-later",settle=2.5),L(n+"-map-later-l"),CUT]
    return a
P["web4"]=[dict(P["web2"][0],sea=searchweb2()+pageweb(8,.7),proa=searchweb2()+P["web2"][0]["proa"])]
if __name__=="__main__":
    R=P[sys.argv[1]]; out=sys.argv[2]; os.makedirs(out,exist_ok=True)
    for f in os.listdir(out): os.remove(out+"/"+f)
    for i,d in enumerate(R+([] if "live" in sys.argv else [{"end":[]}]),1): json.dump(d,open(f"{out}/{i}.json","w"),indent=0)
    print([{k:len(v) for k,v in r.items()} for r in R])
