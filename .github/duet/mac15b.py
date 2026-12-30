"""mac15b.py: on which thing does the second of two quick taps land, and may that thing zoom? In this Mac's own web engine, in a phone's size."""
import sys,time
sys.path.insert(0,".github/duet")
from mac14 import E,say
UNDER="var x=arguments[0],y=arguments[1],l=document.elementsFromPoint(x,y);var o=[];for(var e=l[0];e;e=e.parentElement)o.push(e.tagName.toLowerCase()+(e.id?'#'+e.id:'')+(typeof e.className=='string'&&e.className?'.'+e.className.trim().split(/\\s+/).join('.'):'')+' '+getComputedStyle(e).touchAction);return o"
w=E()
for size in ((375,667),(440,956)):
    w.do("POST","/window/rect",{"x":0,"y":0,"width":size[0],"height":size[1]}); say("WINDOW",size)
    for page,steps in ((4,["Start","Show me"]),(4,["Start","Give me a hint","Another hint"]),(4,["Start","Show me","Take the blinks out","Next picture"]),(1,["Start","Found it","Can’t find it","I’m not sure","Behind my eyes","Can’t find it","A thought","Keep it to myself"]),(2,["Start","Human","Next"]),(3,["Lift out “It”","Put them back"]),(5,[])):
        w.go(page); w.js("scrollTo(0,0)")
        for s in steps:
            p=w.click(s,wait=.35)
            if p: say(page,s,[round(p["x"]),round(p["y"])],"then there:"," < ".join(w.js(UNDER,p["x"],p["y"])[:7]))
        w.click("What does this mean?") if page==5 else None
say(w.js("return document.querySelector('meta[name=viewport]').content")); w.p.kill(); say("END")
