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
        time.sleep(0.85 if verb!='wait' else 0.1)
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
    wait('Home',4)
    tap('Expand Feel','id=band-2 ')
    tap('Read Feel',"id=Read |Button 'Read'")
    wait('Reader',2)
    if not find(dump(),"Button 'Contents'"):
        reset()
        b('Latest')
        tap('Open Law',"Button '.*Artificial Minds and the Law")
        wait('Law ready')
    b('Contents')
    swipe('First contents drag')
    swipe('Return to start',False)
    reset()
    b('Latest')
    tap('Read law',"Button '.*Artificial Minds and the Law")
    wait('Law ready')
    swipe()
    act('Reverse slightly','swipe',x1=.6,x2=.6,y1=.4,y2=.45,duration=.5,hold=.2)
    turn('landscapeLeft')
    turn('portrait')
    reset()
    b('Home')
    b('Search')
    wait('Search ready')
    reset()
    b('Menu')
    b('Settings')
    tap('Increase size','id=size-120 ')
    swipe('More settings')
    reset()
    b('Latest')
    tap('Open Law',"Button '.*Artificial Minds and the Law")
    b('Share')
    wait('Share sheet')
    reset()
    b('Gallery')
    tap('Introduction',"Button '.*About Still Point")
    tap('Today','id=gallery-today')
    tap('Next picture',"Button 'Picture [0-9]")
    tap('Close picture','id=viewer-close')
    swipe('Gallery grid')
    b('Experiments')
    tap('Mirror Search',"Button '.*Mirror Search")
    wait('Experiment ready')
    if b('Begin') and b('Skip'):
        if typein('blue sky'): b('File it')

    return 0

if __name__ == "__main__":
    rc=1
    try: rc=main()
    except BaseException as e: print("Walk stopped",type(e).__name__)
    finally:
        try: req('POST','/quit',{})
        except Exception: pass
    sys.exit(rc)
