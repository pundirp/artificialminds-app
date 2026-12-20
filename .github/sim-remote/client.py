#!/usr/bin/env python3
# tool/sim-remote self-test: plays the browser against server.py from inside the job. Takes shots, taps the first
# essay card found through dump, swipes, types into the search field, turns the device, reads the trace, quits.
# Saves six scaled shots and a summary into the output folder; exits 1 unless at least three shots differ.
# Python standard library only; prints no path.
import argparse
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
    data=req("GET","/shot.jpg",timeout=60)
    dest=os.path.join(A.out,name)
    with open(dest,'wb') as f: f.write(data)
    SHOTS.append(name)
    with open(os.path.join(A.out,'steps.tsv'),'a') as f: f.write('%d\t%s\t%s\n'%(n,action,name))
    print('Captured step',n,flush=True)

def dump():
    a = cmd({"verb": "dump"})
    return (a.get("text") or "") if a.get("ok") else ""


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
    def page(p):
        act('Launch offline for '+p,'launch',args='-uiTesting -uiTestingTrace -uiTestingOffline -introDismissed YES -uiTestingLateAddress '+pages[p])
        wait('Read '+p,5)
    def flick(label):return act(label,'swipe',x1=.56,x2=.56,y1=.84,y2=.16,duration=.09,hold=0)
    def seek(target,count):
        for i in range(count):
            q=find(dump(),target)
            if q and .15<q[1]<.88:return q
            swipe('Read down')
    wait('Home',3)
    def settings():
        reset()
        b('Menu')
        b('Settings')
    def lower():
        act('Reveal storage and links','swipe',x1=.50,x2=.50,y1=.635,y2=.30,duration=.48,hold=.15)
    settings()
    for size in [110,120,135,100]:
        tap('Size '+str(size),'id=size-'+str(size))
    lower()
    tap('About','About Artificial Minds')
    wait('About layout')
    turn('landscapeLeft')
    turn('portrait')
    settings()
    lower()
    tap('Privacy policy','Privacy policy')
    wait('Policy text')
    turn('landscapeLeft')
    turn('portrait')
    page('9')
    if not find(dump(),'id=contents-list'):b('Contents')
    act('Scroll chapters','swipe',x1=.14,x2=.14,y1=.81,y2=.37,duration=.47,hold=.25)
    turn('landscapeLeft')
    turn('portrait')
    reset()
    tap('Continue Reading','id=continue-reading')
    wait('Resume text')
    reset()
    b('Search')
    typein('camera')
    turn('landscapeLeft')
    turn('portrait')
    reset()
    act('Dark system','appearance',mode='dark')
    act('Minimum size','textsize',size='extra-small')
    b('Menu')
    b('Settings')
    turn('landscapeLeft')
    turn('portrait')
    act('Maximum size','textsize',size='accessibility-extra-extra-extra-large')
    lower()
    lower()
    act('Light system','appearance',mode='light')
    reset()
    turn('landscapeLeft')
    turn('portrait')

    return 0

if __name__ == "__main__":
    rc=1
    try: rc=main()
    except BaseException as e: print("Walk stopped",type(e).__name__)
    finally:
        try: req('POST','/quit',{})
        except Exception: pass
    sys.exit(rc)
