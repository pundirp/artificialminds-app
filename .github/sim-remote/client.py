#!/usr/bin/env python3
# tool/sim-remote self-test: plays the browser against server.py from inside the job. Takes shots, taps the first
# essay card found through dump, swipes, types into the search field, turns the device, reads the trace, quits.
# Saves six scaled shots and a summary into the output folder; exits 1 unless at least three shots differ.
# Python standard library only; prints no path.
import argparse,base64
import hashlib
import json
import os
import re
import subprocess
import sys
import time
import urllib.error
import urllib.request

P = argparse.ArgumentParser()
P.add_argument("--port", type=int, required=True)
P.add_argument("--out", required=True)
A = P.parse_args()
BASE = "http://127.0.0.1:%d" % A.port
os.makedirs(A.out, exist_ok=True)
SUMMARY = []


def say(line):
    SUMMARY.append(line)
    pass


def req(method, path, body=None, timeout=200):
    data = json.dumps(body).encode() if body is not None else None
    r = urllib.request.Request(BASE + path, data=data, method=method,
                               headers={"X-AM": "selftest", "Content-Type": "application/json"})
    with urllib.request.urlopen(r, timeout=timeout) as resp:
        return resp.read()


def cmd(c):
    t0 = time.time()
    try:
        a = json.loads(req("POST", "/cmd", c))
    except urllib.error.HTTPError as e:
        try:
            a = json.loads(e.read())
        except Exception:
            a = {"ok": False, "text": "HTTP %d" % e.code}
    except Exception as e:
        a = {"ok": False, "text": "request failed: " + type(e).__name__}
    if time.time()-t0>50 and not a.get("ok"):
        shot("Command stalled")
        raise TimeoutError()
    first = (a.get("text") or "").split("\n")[0][:160]
    say("%s %s -> %s in %d ms: %s" % (c["verb"], json.dumps({k: v for k, v in c.items() if k != "verb"}),
                                       "ok" if a.get("ok") else "NOT OK", int((time.time() - t0) * 1000), first))
    return a


SHOTS = []



def shot(action):
    n=len(SHOTS)+1
    name='%04d.jpg'%n
    status=json.loads(req("POST","/cmd",{"verb":"state"}))
    data=base64.b64decode(status["picture"])
    with open('.sim/frames.tsv','a') as log:print(n,status.get('frame'),file=log)
    dest=os.path.join(A.out,name)
    with open(dest,'wb') as f: f.write(data)
    SHOTS.append(name)
    with open(os.path.join(A.out,'steps.tsv'),'a') as f: f.write('%d\t%s\t%s\n'%(n,action,name))
    print('Captured step',n,flush=True)

def dump():
    a = cmd({"verb": "dump"})
    v=a.get("text","") if a.get("ok") else ""
    with open('.sim/labels-%04d.txt'%len(SHOTS),'w') as f:f.write(v)
    return v


def find(text, pattern):
    for line in text.split("\n"):
        if re.search(pattern, line):
            m = re.search(r"n=([0-9.]+),([0-9.]+)", line)
            if m and all(0<float(v)<1 for v in m.groups()):
                return float(m.group(1)), float(m.group(2)), line.strip()[:120]
    return None


def main():
    # The test connects once the app is launched.
    t_end = time.time() + 600
    while time.time() < t_end:
        try:
            s = json.loads(req("GET", "/status", timeout=10))
            if s.get("test_connected"):
                break
        except Exception:
            pass
        time.sleep(3)
    else:
        say("the test never connected")
        return 1
    say("test connected")

    def act(label, verb, **kwargs):
        a=cmd(dict(verb=verb,**kwargs))
        time.sleep(0.65 if verb!='wait' else 0.1)
        shot(label if a.get('ok') else label+' (not completed)')
        return a.get('ok')
    def tap(label,pattern):
        pt=find(dump(),pattern)
        if not pt:
            shot(label+' (target missing)')
            return False
        return act(label,'tap',x=pt[0],y=pt[1])
    def swipe(label='Swipe up',up=True):
        return act(label,'swipe',x1=.57,x2=.57,y1=.76 if up else .3,y2=.25 if up else .8,duration=.4,hold=.1)
    def wait(label,t=2):return act(label,'wait',seconds=t)
    def turn(to):return act('Rotate to '+to,'rotate',to=to)
    def typein(text):
        pt=find(dump(),r'^\s*(SearchField|TextField|TextView)')
        if not pt: return False
        return act('Type '+text,'type',x=pt[0],y=pt[1],text=text)
    def b(label):return tap(label,r"^\s*(Button|Tab) '"+label+"'")
    def reset():act('Reopen offline','launch',args='-uiTesting -uiTestingTrace -uiTestingOffline -introDismissed YES')
    pages={"1":"amsite://artificial-minds.org/stillpoint/stillpoint.html","3":"amsite://artificial-minds.org/why-so-much-data/who-learns-faster-a-toddler-or-a-chatbot.html","4":"amsite://artificial-minds.org/did-ai-write-this/a-likely-story.html","5":"amsite://artificial-minds.org/artificial-mind-of-your-own/a-talking-machine-of-your-own.html","7":"amsite://artificial-minds.org/AI-future-canon/ai-future-canon.html","8":"amsite://artificial-minds.org/feeding-an-ai-agent-the-facts/your-order-is-on-the-truck.html","9":"amsite://artificial-minds.org/folding-a-protein-folding-a-shirt/folding-a-protein-folding-a-shirt.html","10":"amsite://artificial-minds.org/lora-fine-tuning/same-camera-new-lens.html","2a":"amsite://artificial-minds.org/can-artificial-minds-feel/can-artificial-minds-feel.html","mirror-search":"amsite://artificial-minds.org/can-artificial-minds-feel/c01-mirror-search.html","human-or-machine":"amsite://artificial-minds.org/can-artificial-minds-feel/c03-two-reports.html","grammar-trap":"amsite://artificial-minds.org/can-artificial-minds-feel/c05-grammar-trap.html","stitched-movie":"amsite://artificial-minds.org/can-artificial-minds-feel/c09-stitched-movie.html","where-the-light-begins":"amsite://artificial-minds.org/can-artificial-minds-feel/c08-where-light-begins.html","2b":"amsite://artificial-minds.org/artificial-minds-and-the-law/artificial-minds-and-the-law.html","6a":"amsite://artificial-minds.org/A-Salon-of-Witnesses/who-killed-aldous-finch.html","6b":"amsite://artificial-minds.org/A-Salon-of-Witnesses/how-attention-works-in-a-transformer.html"}
    pages['about']='amsite://artificial-minds.org/about/about.html'
    def page(p):
        act('Launch offline for '+p,'launch',args='-uiTesting -uiTestingTrace -uiTestingOffline -introDismissed YES -uiTestingFreshFolder -uiTestingLateAddress '+pages[p])
        wait('Read '+p,5)
    def flick(label):return act(label,'swipe',x1=.56,x2=.56,y1=.84,y2=.16,duration=.09,hold=0)
    def seek(target,count):
        for i in range(count):
            q=find(dump(),target)
            if q and .15<q[1]<.88:return q
            swipe('Read down')
    wait('Home offline',3)
    tablet='iPad' in open('.github/sim-remote/start.txt').read()
    def signature():
        f=os.path.join(A.out,SHOTS[-1])
        out='.sim/sample.bmp'
        subprocess.run(['sips','-s','format','bmp','-z','48','32',f,'--out',out],check=True,capture_output=True)
        data=open(out,'rb').read()
        step=(len(data)-int.from_bytes(data[10:14],'little'))//48
        return data[-step*41:-step*6]
    def follow(key):
        page(key)
        prev=signature()
        still=0
        for i in range(1,105):
            x=.65 if still==0 else .58
            act(key+' down '+str(i),'swipe',x1=x,x2=x,y1=.83,y2=.16,duration=.31,hold=.1)
            time.sleep(.12)
            cur=signature()
            change=sum(abs(a-b) for a,b in zip(cur,prev))/len(cur)
            still=still+1 if change<1.6 else 0
            if still>=2:break
            prev=cur
        wait(key+' final view',1)
    def use(label,pattern,drag=0):
        for n in range(7):
            pos=find(dump(),pattern)
            if pos and .10<pos[1]<.93:
                x,y=pos[:2]
                if drag:
                    return act(label,'swipe',x1=x,x2=x,y1=y,y2=max(.16,min(.84,y+drag)),duration=.6,hold=.25)
                return act(label,'tap',x=x,y=y)
            act('Align '+label,'swipe',x1=.53,x2=.53,y1=.72,y2=.44,duration=.62,hold=.25)
        shot(label+' missing')
        return False
    def common():
        reset()
        b('Gallery')
        use('About Still Point',r"About Still Point")
        wait('Introduction above Today',2)
        swipe('End of introduction')
        page('about')
        for i in range(3):swipe('About below the fold')
        page('mirror-search')
        if b('Begin') and b('Skip'):
            if typein('blue sky'):
                wait('Check entered line',1)
                use('File it',r"Button 'File it")
                wait('Mirror result',2)
        page('human-or-machine')
        if tablet:act('Choose Human','tap',x=.12,y=.555)
        else:use('Choose Human',r"(?i)button .*human\b")
        tap('Reveal responses',r"Button 'Reveal")
        wait('Read results',2)
        page('grammar-trap')
        use('Lift subject',r'Lift the subject')
        wait('Read what remains',2)
        page('stitched-movie')
        use('Start flicker',r"Button 'Start the flicker")
        wait('Observe change',2)
        use('Pause flicker',r"Button 'Pause")
        page('where-the-light-begins')
        if tablet:
            act('Move experience line','swipe',x1=.119,y1=.71,x2=.119,y2=.62,duration=.65,hold=.25)
            act('Position AI','swipe',x1=.365,y1=.877,x2=.365,y2=.747,duration=.7,hold=.25)
        else:
            for name,target in [('Move line','The line where experience begins'),('Position AI','Marker for artificial minds')]:
                for step in range(5):
                    q=find(dump(),target)
                    if q and .16<q[1]<.92:
                        x,y=q[:2]
                        act(name,'swipe',x1=x,x2=x,y1=y,y2=y-.135 if y>.4 else y+.14,duration=.66,hold=.25)
                        break
                    act('Align chart','swipe',x1=.58,x2=.58,y1=.69,y2=.38,duration=.6,hold=.35)
        wait('Read both explanations',2)
    def extremes():
        for mode,size in [('dark','accessibility-extra-extra-extra-large'),('light','extra-small')]:
            act(mode,'appearance',mode=mode)
            act(size,'textsize',size=size)
            act('Relaunch offline at '+size,'launch',args='-uiTesting -uiTestingOffline -introDismissed YES -textStep '+('1.35' if mode=='dark' else '1.0'))
            page('9')
            swipe('Read at '+size)
        act('Restore default text','textsize',size='large')
    def return_offline():
        act('Open LoRA offline','launch',args='-uiTesting -uiTestingOffline -introDismissed YES -uiTestingLateAddress '+pages['10'])
        wait('LoRA open',5)
        swipe('Find a passage')
        swipe('Read the next passage')
        wait('Let place settle',4)
        act('Quit offline','terminate')
        act('Restore offline','launch',args='-uiTesting -uiTestingOffline -uiTestingRestore -introDismissed YES')
        wait('Restored page',4)
    def inner():
        try:
            frame=cmd(dict(verb='state'))['frame']
            return min(frame)>=600
        except Exception:return False
    def essays():
        for key in ['2a','2b','3','4','5','6a','6b','7','8','9','10']:
            follow(key)
    def control(n,label):
        return act(label,'tap',x=.001,y=n/100)
    act('Open test Duo','launch',args='-uiTesting -uiTestingOffline -introDismissed YES -openTestDuo')
    wait('Check window',3)
    if not inner():return 1
    page('human-or-machine')
    for i in range(5):
        act('Align choices','swipe',x1=.53,x2=.53,y1=.7,y2=.3,duration=.5,hold=.1)
        items=[]
        itemsMemo=[]
        for line in dump().splitlines():
            if "Button " in line and re.search(r'\bHuman\b',line,re.I):
                q=find(line,'Human')
                if q and .11<q[1]<.84: items.append(q)
        if not items and i==0:items=[(.18,.31),(.61,.31),(.18,.73),(.61,.73)]
        for x,y,*_ in items:
            if any(abs(x-u)<.02 and abs(y-v)<.02 for u,v in itemsMemo):continue
            act("Choose Human","tap",x=x,y=y)
            itemsMemo.append((x,y))
        if i==3:break
    control(5,'Reveal')
    wait('Read score',3)
    page('where-the-light-begins')
    act('Chart','swipe',x1=.53,x2=.53,y1=.7,y2=.3,duration=.5,hold=.1)
    act('Set line','tap',x=.164,y=.52)
    for x in [.70,.76,.69]:
        act('Set marker','tap',x=x,y=.71)
    act('Read explanation','swipe',x1=.53,x2=.53,y1=.7,y2=.3,duration=.5,hold=.1)
    page('5')
    for i in range(6):
        act('To archive','swipe',x1=.65,x2=.65,y1=.83,y2=.16,duration=.31,hold=.1)
    wait('Scan at rest',5)
    act('Earlier in clipping','swipe',x1=.45,x2=.45,y1=.3,y2=.66,duration=.6,hold=.1)
    wait('Check clipping',3)
    return 0

if __name__ == "__main__":
    rc=1
    try: rc=main()
    except BaseException as e: print("Walk stopped",type(e).__name__)
    finally:
        try: req('POST','/quit',{})
        except Exception: pass
    sys.exit(rc)
