"""bounce15.py: the two movements in this Mac's own web engine, in four sizes: how often each one starts, how long, how evenly, and what is left when it is cut short."""
import sys,time,json,subprocess
sys.path.insert(0,".github/duet")
from mac14 import E,say
WATCH="""var W=window.__w={b:0,f:0,t:0,log:[]};new MutationObserver(function(l){l.forEach(function(m){[].forEach.call(m.addedNodes,function(n){if(n.nodeType!=1)return;var c=String(n.className);
if(n.tagName=='CANVAS'&&n.parentNode&&n.parentNode.className=='am-count'){W.b++;W.log.push('bounce '+n.parentNode.parentNode.textContent)}if(c=='film')W.f++;if(c=='ticket'){W.t++;W.log.push('flight '+n.textContent)}})})}).observe(document.body,{childList:true,subtree:true});return 1"""
STATE="""var q=function(s){return document.querySelectorAll(s).length},h=[].filter.call(document.querySelectorAll('.step.on h2,.step.on .big'),function(e){return !e.closest('.film')})[0],w=document.getElementById('where'),s=[].filter.call(document.querySelectorAll('.board .step.on'),function(e){return !e.closest('.film')});
return {where:w?w.textContent:'',shown:w?w.getClientRects().length:0,q:h?h.textContent.slice(0,40):'',on:s.length,ticks:q('#list .done svg'),done:q('#list .done'),just:q('#list .just'),now:q('#list .now'),left:q('.film')+q('.ticket')+q('.wasnumber')+q('.am-count canvas')+q('.am-count'),styles:[].map.call(document.querySelectorAll('#list [style]'),function(e){return e.getAttribute('style')}).filter(Boolean),color:w?getComputedStyle(w).color:'',b:window.__w&&__w.b,f:window.__w&&__w.f,t:window.__w&&__w.t}"""
# every picture of one movement: when it was drawn, where the ticket is
TRACE="""var A0=arguments[0],R=window.__r=[],t0=performance.now(),el=[].filter.call(document.querySelectorAll('button'),function(b){return b.textContent.replace(/\\s+/g,' ').trim()==A0&&b.getClientRects().length&&getComputedStyle(b).visibility!='hidden'&&!b.closest('.film')})[0];if(!el)return 'no button';
(function f(n){var k=document.querySelector('.ticket'),c=document.querySelector('.am-count canvas'),r=k&&k.getBoundingClientRect();R.push([Math.round((n-t0)*10)/10,k?1:0,c?1:0,r?Math.round(r.left+r.width/2):0,r?Math.round(r.top+r.height/2):0,document.querySelector('.film')?1:0]);if(n-t0<2000)requestAnimationFrame(f)})(performance.now());el.click();return 'pressed'"""
READ="""var R=window.__r,o={};[['flight',1],['bounce',2],['film',5]].forEach(function(k){var x=R.filter(function(r){return r[k[1]]});if(!x.length){o[k[0]]=null;return}var g=x.slice(1).map(function(r,i){return r[0]-x[i][0]}),s=g.slice().sort(function(a,b){return a-b});o[k[0]]={from:x[0][0],to:x[x.length-1][0],pictures:x.length,usual:s[s.length>>1],longest:s[s.length-1],over25:g.filter(function(v){return v>25}).length}});
var t=R.filter(function(r){return r[1]});if(t.length){var l=document.querySelectorAll('#list .just .n')[0],q=l&&l.getBoundingClientRect(),z=t[t.length-1];o.path=[t[0].slice(3,5),t[t.length>>1].slice(3,5),z.slice(3,5)];o.goal=q&&[Math.round(q.left+q.width/2),Math.round(q.top+q.height/2)];o.jump=Math.max.apply(0,t.slice(1).map(function(r,i){return Math.round(Math.hypot(r[3]-t[i][3],r[4]-t[i][4]))}))}return o"""
A=["Found it","Can’t find it","I’m not sure","Behind my eyes","Can’t find it","A thought"]
PRESS="""var a=arguments;function b(n){return [].filter.call(document.querySelectorAll('button,a'),function(e){return e.textContent.replace(/\\s+/g,' ').trim()==n&&e.getClientRects().length&&getComputedStyle(e).visibility!='hidden'&&!e.closest('.film')})[0]}var e=b(a[0]);if(!e)return 'no '+a[0];e.click();
setTimeout(function(){window.__mid=[document.querySelectorAll('.ticket').length,document.querySelectorAll('.am-count canvas').length];var k=a[2];if(k=='back')history.back();else if(k=='scroll')scrollBy(0,40);else if(k=='resize')dispatchEvent(new Event('resize'));else if(k=='key')document.dispatchEvent(new KeyboardEvent('keydown',{key:'a',bubbles:true}));else if(k=='hide')dispatchEvent(new Event('pagehide'));else{var x=b(k);window.__hit=x?1:0;if(x)x.click()}},a[1]);return 'ok'"""
w=E(); J=w.js
def to(k):   # The Mirror Search with k answers
    w.go(1); J(WATCH); J("[].filter.call(document.querySelectorAll('button'),function(b){return b.textContent.trim()=='Start'&&b.getClientRects().length})[0].click()"); time.sleep(.5)
    for a in A[:k]: J(PRESS,a,9999999,"none"); time.sleep(1.25)
def st(): return J(STATE)
def short(s): return f"{s['where'] or '-'} | {s['q']!r} | ticks {s['ticks']} done {s['done']} now {s['now']} on {s['on']} | left {s['left']} styles {s['styles']} | bounces {s['b']} flights {s['t']}"
SIZES=[("se",375,667),("max",440,956),("mini",744,1133),("ipad",1024,1366),("side",956,440)]
ME=sys.argv[1] if len(sys.argv)>1 else ""      # no word: the measured walk, one size after another; then one process for each size cuts short
def cuts():
        for what in ("Back","back","scroll","resize","key","Can’t find it"):
            out=[]
            for d in (500,640,780,900,1040):
                to(2); J(PRESS,A[2],d,what); time.sleep(1.9); s=st(); m=J("return window.__mid"); out.append(f"{d}ms mid {m} -> {s['where']}/{s['q'][:14]!r} ticks {s['ticks']} now {s['now']} on {s['on']} left {s['left']} styles {len(s['styles'])}")
            say("  cut by",what); [say("     ",o) for o in out]
        # presses one after another as fast as a hand can
        for gap in (120,200,330,520,700):
            to(0); 
            for a in A[:4]: J(PRESS,a,9999999,"none"); time.sleep(gap/1000)
            time.sleep(1.6); say("  four answers, one each",gap,"ms:",short(st()))
if ME:
    name,W,H=next(x for x in SIZES if x[0]==ME); w.do("POST","/window/rect",{"x":0,"y":0,"width":W,"height":H}); time.sleep(.4); say("CUT SHORT",name,W,H)
    try: cuts()
    except Exception as e: say("  STOPPED",type(e).__name__,str(e)[:200])
    w.p.kill(); sys.exit(0)
for name,W,H in SIZES[:4]:
    w.do("POST","/window/rect",{"x":0,"y":0,"width":W,"height":H}); time.sleep(.4); say("WINDOW",name,W,H)
    try:
        to(0); w.shot(name+"-s1")
        for i,a in enumerate(A,1):
            p=J(TRACE,a); time.sleep(2.2); say("  step",i,p,json.dumps(J(READ))); say("     ",short(st())); (i in(1,6)) and w.shot(f"{name}-after{i}")
        w.keys("I found only words"); say("  field holds",repr(J("return document.querySelector('#line').value")),"focus",J("return document.activeElement.id"))
        J(PRESS,"See both lines",9999999,"none"); time.sleep(.8); say("  end",short(st()))
        # what must stay quiet: an answer changed from the last screen, a look back, Back, a new start
        n=st(); J("document.querySelector('#rows button').click()"); time.sleep(1); say("  from the last screen to a step",short(st())); J(PRESS,A[1],9999999,"none"); time.sleep(1.3); say("  changed there",short(st()))
        to(4); n=st(); J("document.querySelectorAll('#list .done button')[1].click()"); time.sleep(1); say("  an earlier step by the list",short(st()))
        J(PRESS,A[0],9999999,"none"); time.sleep(1.3); say("  changed there, and on",short(st()))
        J(PRESS,"Back",9999999,"none"); time.sleep(1); say("  Back",short(st())); J("history.back()"); time.sleep(1); say("  the browser's Back",short(st())); J("history.forward()"); time.sleep(1); say("  forward",short(st()))
    except Exception as e: say("  STOPPED",type(e).__name__,str(e)[:200])
CARD="""var r=[],w=document.getElementById('where');return w.textContent+' | bounces '+__w.b+' | left '+document.querySelectorAll('.am-count,.am-count canvas').length"""
def press(t,wait=1.2): r=J(PRESS,t,9999999,"none"); time.sleep(wait); return r
for name,W,H in SIZES[:3:2]:
    w.do("POST","/window/rect",{"x":0,"y":0,"width":W,"height":H}); time.sleep(.4); say("WINDOW",name,W,H)
    try:
        w.go(2); J(WATCH); press("Start"); say("  Start:",J(CARD))
        for i in range(1,8):
            press("Human"); a=J(CARD); p=J(TRACE,"Next"); time.sleep(2.1); say("  guess:",a,"| Next:",J(CARD),json.dumps(J(READ)["bounce"]))
            if i==3:
                J("document.querySelector('#guesses button').click()"); time.sleep(1.2); say("  an earlier card:",J(CARD)); press("Machine"); say("  guessed anew there:",J(CARD)); r=[x for x in J("return [].map.call(document.querySelectorAll('button'),function(b){return b.getClientRects().length?b.textContent.replace(/\\s+/g,' ').trim():''})") if x.startswith("Back to")]; say("  the way back is called",r); press(r[0] if r else "Next"); say("  back to the card:",J(CARD))
        press("Human"); press("See results"); press("Take the experiment again"); say("  a new start:",J(CARD)); press("Start"); say("  Start again:",J(CARD))
        for d in (60,150,250,350,420): 
            press("Human"); J(PRESS,"Next",d,"Machine"); time.sleep(1.6); say(f"  Next, then Machine after {d} ms: mid {J('return window.__mid')}",J(CARD)); press("Human"); press("Next")if d!=420 else 0
        w.go(4); J(WATCH); press("Start",2); say("  Movie:",J(CARD)); press("Give me a hint"); press("Pause the blinking",.6); press("Go on",.6); say("  hint, pause, go on:",J(CARD))
        for i in range(3):
            press("Show me"); a=J(CARD); p=J(TRACE,"Next picture" if i<2 else "Go to part 2"); time.sleep(2.1); say("  Show me:",a,"| on:",J(CARD),J("return document.getElementById('what').textContent"),json.dumps(J(READ)["bounce"])); (i==2) and w.shot(name+"-part2")
            if i==0: press("Back",1.6); say("  Back:",J(CARD)); press("Next picture",1.6); say("  on again:",J(CARD))
        press("Back",1.6); say("  Back from part 2:",J(CARD),J("return document.getElementById('what').textContent")); press("Go to part 2",1.4); say("  part 2 again:",J(CARD))
        for d in (60,150,250,350):
            w.go(4); J(WATCH); press("Start",2); press("Show me"); J(PRESS,"Next picture",d,"Back"); time.sleep(2); say(f"  Next picture, Back after {d} ms: mid {J('return window.__mid')}",J(CARD))
            w.go(4); J(WATCH); press("Start",2); press("Show me"); J(PRESS,"Next picture",d,"Give me a hint"); time.sleep(2); say(f"  Next picture, a hint after {d} ms: mid {J('return window.__mid')}",J(CARD))
    except Exception as e: say("  STOPPED",type(e).__name__,str(e)[:200])
w.p.kill()
q=[] if 1 else [subprocess.Popen([sys.executable,"-u",__file__,x[0]],stdout=subprocess.PIPE,stderr=subprocess.STDOUT,text=True) for x in SIZES]
[say(x.communicate()[0]) for x in q]
say("END")
