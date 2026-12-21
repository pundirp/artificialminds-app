#!/usr/bin/env python3
"""One board in the app repository. Run from the root of an isolated app clone."""
import argparse, datetime, json, os, re, subprocess, tempfile, unicodedata
from pathlib import Path

HUB = "astra/coordination"
BOARD = "Coordination/team/board.json"
LIVE = {"active", "blocked", "review"}
RESERVED = {HUB, "astra/reports", "astra/shots", "astra/gate", "astra/candidate", "astra/agent-start"}

def require(ok, why):
    if not ok:
        raise SystemExit(why)

def git(*args, env=None):
    r = subprocess.run(["git", *args], capture_output=True, env=env)
    require(r.returncode == 0, "Git operation failed: " + args[0] + ". Check access, conflicts or a concurrent update. Fetch and inspect. Never force.")
    return r.stdout.decode().rstrip("\n")

def clean(s):
    require(s and s.strip() and not any(ord(c)<32 or ord(c)==127 or ord(c)==8212 for c in s), "Invalid text")
    return s

def key(s):
    return unicodedata.normalize("NFC",s).casefold()

def overlaps(a,b):
    a,b=key(a)+"/",key(b)+"/"
    return a.startswith(b) or b.startswith(a)

def validate(board):
    require(board["version"]==1, "Unknown board format")
    ids,branches,held=set(),set(),[]
    for w in board["work"]:
        i=w["id"]
        require(re.fullmatch("[a-z0-9][a-z0-9-]{2,79}",i) and i not in ids,"Duplicate or invalid task")
        ids.add(i)
        for field in ("owner","branch","base","why","note"):
            clean(w[field])
        require(w["state"] in LIVE | {"merged","cancelled","closed"} and re.fullmatch("[0-9a-f]{40}",w["start"]), "Invalid state or base SHA")
        require(w["scope"] and isinstance(w["scope"],list),"List scopes")
        require(key(w["branch"]) not in branches,"Branch already registered")
        branches.add(key(w["branch"]))
        for path in w["scope"]:
            require(clean(path).split("/")[0] in ("app","site","shared") and "/" in path and not set(path.split("/")) & {"",".",".."} and not any(c in path for c in "\\*?[]"),"Use a literal scoped path")
            if w["state"] in LIVE:
                for other,b in held:
                    require(other==i or not overlaps(path,b), "Overlap with "+other+" on "+b)
                held.append((i,path))

def fetch(branch):
    git("check-ref-format","refs/heads/"+branch)
    ref="refs/remotes/origin/"+branch
    git("fetch","--quiet","--no-tags","origin","refs/heads/"+branch+":"+ref)
    return git("rev-parse",ref)

def remote(branch):
    row=git("ls-remote","--heads","origin","refs/heads/"+branch)
    return row.split()[0] if row else ""

def read():
    parent=fetch(HUB)
    board=json.loads(git("show",parent+":"+BOARD))
    validate(board)
    return parent,board

def change(parent,board,w,action):
    validate(board)
    w["updated"]=datetime.datetime.now(datetime.timezone.utc).isoformat(timespec="seconds")
    with tempfile.TemporaryDirectory() as d:
        env=dict(os.environ,GIT_INDEX_FILE=d+"/idx",GIT_AUTHOR_NAME="Astra",GIT_AUTHOR_EMAIL="astra@example.invalid",GIT_COMMITTER_NAME="Astra",GIT_COMMITTER_EMAIL="astra@example.invalid")
        git("read-tree",parent,env=env)
        f=Path(d)/"data"
        f.write_text(json.dumps(board,indent=2,ensure_ascii=False)+"\n",encoding="utf8")
        blob=git("hash-object","-w",str(f))
        git("update-index","--add","--cacheinfo","100644",blob,BOARD,env=env)
        tree=git("write-tree",env=env)
        msg="[Astra]["+w["id"]+"] "+action+" coordination record\n\nWhy: "+w["why"]+"\nStatus: "+w["state"]+". "+w["note"]+"\nTest: Board validation and scope check."
        rev=git("commit-tree",tree,"-p",parent,"-m",msg,env=env)
        require(remote(HUB)==parent,"Board changed. Read it again.")
        git("push","origin",rev+":refs/heads/"+HUB)
        print(w["id"],w["state"],rev)

def current(w, sync=False):
    branch=w["branch"]
    require(branch=="astra/"+w["id"] and branch not in RESERVED and w["state"]=="active","No active private task branch")
    require(git("symbolic-ref","--short","HEAD")==branch,"Wrong checkout")
    require(git("rev-parse","--is-shallow-repository")=="false","Use full history")
    base=fetch(w["base"])
    head=git("rev-parse","HEAD")
    require(git("merge-base",w["start"],base)==w["start"],"Base history changed. Coordinate first.")
    tip=remote(branch)
    if tip:
        require(tip==w.get("published"),"Unrecorded remote head. Inspect and reconcile first.")
        require(git("merge-base",tip,head)==tip,"Published history would be rewritten. Use a successor task.")
    else:
        require(not w.get("published"),"Remote branch was removed")
    require(not git("rev-list","--merges",base+"..HEAD"),"Rebase task history first")
    for name in ("MERGE_HEAD","CHERRY_PICK_HEAD","REVERT_HEAD","rebase-merge","rebase-apply","sequencer"):
        require(not Path(git("rev-parse","--git-path",name)).exists(),"Resolve the operation already in progress")
    if sync:
        require(not git("status","--porcelain"),"Save your edits separately before rebasing. Never discard them.")
        require(not tip or git("merge-base",tip,base)==tip or git("merge-base",base,head)==base,"Use a successor branch for a published series")
        git("rebase",base)
        head=git("rev-parse","HEAD")
    require(git("merge-base",base,head)==base,"Base advanced. Rebase, resolve and retest before committing.")
    for rev in git("rev-list",base+"..HEAD").splitlines():
        check_paths(w,git("diff-tree","--no-commit-id","--name-only","--no-renames","-r","-z",rev+"^",rev))
        message=git("show","-s","--format=%B",rev)
        require(message.startswith("[Astra]["+w["id"]+"] ") and "\nWhy: " in message and "\nTest: " in message,"Missing commit rationale or tests")
    return base,head

def check_paths(w,paths):
    for path in paths.split("\0"):
        if path:
            require(any("app/"+path==p or ("app/"+path).startswith(p+"/") for p in w["scope"]),"Outside claim: "+path)

def main():
    p=argparse.ArgumentParser()
    p.add_argument("action",choices=["status","claim","note","sync","commit","publish","finish"])
    p.add_argument("id",nargs="?")
    p.add_argument("--owner")
    p.add_argument("--base",default="main")
    p.add_argument("--scope",action="append")
    p.add_argument("--why")
    p.add_argument("--note")
    p.add_argument("--summary")
    p.add_argument("--test")
    p.add_argument("--state",choices=["active","blocked","review","cancelled","merged","closed"])
    a=p.parse_args()
    require(git("rev-parse","--show-prefix")=="" and git("rev-parse","--is-bare-repository")=="false","Use app repo root")
    for opt in [[],["--push"]]:
        require(git("remote","get-url",*opt,"--all","origin") in {"https://github.com/pundirp/artificialminds-app.git","https://github.com/pundirp/artificialminds-app","git@github.com:pundirp/artificialminds-app.git"},"Wrong app remote")
    parent,board=read()
    if a.action=="status":
        print(json.dumps(board,indent=2,ensure_ascii=False))
        return
    clean(a.owner)
    w=next((x for x in board["work"] if x["id"]==a.id),None)
    if a.action=="claim":
        require(not w and a.id and a.scope,"Need unused ID and scope")
        branch="astra/"+a.id
        require(branch not in RESERVED,"Reserved branch")
        w=dict(id=a.id,branch=branch,owner=a.owner,base=a.base,start=fetch(a.base),why=clean(a.why),state="active",note="Claimed",scope=a.scope)
        board["work"].append(w)
        validate(board)
        require(not remote(branch),"Branch exists")
        change(parent,board,w,"Claim")
        print("Start",branch,"at",w["start"])
        return
    require(w and w["owner"]==a.owner and w["state"] in LIVE,"Wrong owner or inactive task")
    if a.action in ("note","finish"):
        require(a.state in (LIVE if a.action=="note" else {"cancelled","merged","closed"}),"Specify state")
        w.update(state=a.state,note=clean(a.note))
        change(parent,board,w,a.action.capitalize())
        return
    base,head=current(w,a.action=="sync")
    if a.action=="sync":
        print("Synced",head,"onto",base)
        return
    require(not git("ls-files","-u") and not git("diff","--name-only") and not git("ls-files","--others","--exclude-standard"),"Resolve or isolate outstanding files")
    staged=git("diff","--cached","--name-only","--no-renames","-z")
    check_paths(w,staged)
    require(remote(HUB)==parent and remote(w["base"])==base,"Board or base moved. Recheck.")
    if a.action=="commit":
        require(staged,"Nothing staged")
        require(not Path(git("rev-parse","--git-path","BISECT_START")).exists(),"Finish the bisect first")
        git("diff","--cached","--check")
        msg="[Astra]["+a.id+"] "+clean(a.summary)+"\n\nWhy: "+clean(a.why)+"\nTest: "+clean(a.test)+"\nBase: "+base
        git("commit","-m",msg,env=dict(os.environ,GIT_AUTHOR_NAME="Astra",GIT_AUTHOR_EMAIL="astra@example.invalid",GIT_COMMITTER_NAME="Astra",GIT_COMMITTER_EMAIL="astra@example.invalid"))
        print(git("rev-parse","HEAD"))
    else:
        require(not staged and head!=base,"Commit all work first")
        note=clean(a.note)
        git("push","origin",head+":refs/heads/"+w["branch"])
        print("Published",head,"Verify the board checkpoint below.")
        w.update(published=head,tested_base=base,note=note,state="review")
        change(parent,board,w,"Checkpoint")

if __name__=="__main__":
    main()
