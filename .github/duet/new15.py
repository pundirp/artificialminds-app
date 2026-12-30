"""new15.py DEST [first|second] [look]: copies the site's folder on this Mac to DEST (inside the job's own workspace) and puts the new pages over the old ones there.
Only reads the owner's folders. Prints counts, sizes and yes or no: no path, no line of a page. The copy stays on this Mac and goes with the job."""
import glob,hashlib,os,re,shutil,subprocess,sys
dest,which,look=sys.argv[1],sys.argv[2],"look" in sys.argv
H=os.path.expanduser("~"); P="exploration/Project 5 - consciousness/round-76-bounce-and-catch"
def say(*a): print("DUET",*a,flush=True)
def spots():
    try:
        for l in subprocess.run(["mdfind","-name","round-76-bounce-and-catch"],capture_output=True,text=True,timeout=40).stdout.splitlines(): yield "by Spotlight",l
    except Exception as e: say("Spotlight:",type(e).__name__)
    for pat in ("","*/","*/*/","Library/Mobile Documents/com~apple~CloudDocs/","Library/Mobile Documents/com~apple~CloudDocs/*/"):
        for d in glob.glob(H+"/"+pat+"Artificial Minds/"+P): yield "by its name",d
root=None
for how,d in spots():
    r=d[:-len("/"+P)] if d.endswith("/"+P) else None
    if r and os.path.isdir(r+"/Final website"): root=r; say("the folder is found",how); break
if not root: say("STOP: the folder round-76-bounce-and-catch is not found or this job may not read it"); sys.exit(1)
new=root+"/"+P+"/"+which
try: files=sorted(os.path.relpath(os.path.join(a,f),new) for a,_,fs in os.walk(new) for f in fs if f!=".DS_Store")
except OSError as e: files=[]
if not files: say(f"STOP: the folder '{which}' is empty, missing or closed to this job"); sys.exit(1)
say(f"'{which}' holds {len(files)} files; its neighbours:",", ".join(sorted(x for x in os.listdir(root+"/"+P) if not x.startswith("."))[:12]))
site=root+"/Final website"
if look: say("Final website has",len(os.listdir(site)),"things at its top")
r=subprocess.run(["rsync","-a","--exclude=.git","--exclude=.DS_Store","--exclude=_publish","--exclude=node_modules",site+"/",dest+"/"],capture_output=True,text=True)
say("copy of Final website: rsync",r.returncode,"files",sum(len(f) for _,_,f in os.walk(dest)))
sha=lambda b: hashlib.sha256(b).hexdigest()[:12]
def block(b):
    m=re.search(rb"<!-- print-view begin -->.*?<!-- print-view end -->",b,re.S); return sha(re.sub(rb"\d{4}-\d\d-\d\d","".encode(),m[0])) if m else "none"
# "live": a second copy, with the pages as Final website has them, stands beside the first; and are the two movements the same lines in both?
if "live" in sys.argv: subprocess.run(["cp","-Rc",dest,os.path.dirname(dest)+"/site2"]); say("the live copy stands beside it:",os.path.isdir(os.path.dirname(dest)+"/site2"))
def piece(b,a,z):
    m=re.search(re.escape(a)+rb".*?"+re.escape(z),b,re.S); return sha(m[0]) if m else "none"
MOVES=((b"/* One bounce, by Astra",b"return {set,stop,reset}"),(b"/* File the answer, by Astra",b"function line(){"),(b"/* files: this change",b"function answer("),(b"/* File the answer (30",b"@media print"),(b"amCount.set(",b";"))
for f in files:
    b=open(new+"/"+f,"rb").read(); n=os.path.basename(f)
    old=[p for p in glob.glob(glob.escape(dest)+"/**/"+glob.escape(n),recursive=True)]
    line=f"{f}: {len(b)} bytes, {sha(b)}"
    if len(old)==1:
        o=open(old[0],"rb").read(); A,B=set(o.splitlines()),set(b.splitlines())
        line+=f", in its place there was {sha(o)}, lines gone {len(A-B)}, lines new {len(B-A)}, print part the same: {block(o)==block(b)} ({block(b)})"; line+=" | movements now/live: "+" ".join(piece(b,*m)+"/"+piece(o,*m) for m in MOVES); shutil.copyfile(new+"/"+f,old[0])
    else: line+=f", {len(old)} old files of that name"; (len(old)==0 and n.endswith((".webp",".svg",".js",".css",".png",".jpg",".avif",".mp3",".m4a",".json"))) and shutil.copyfile(new+"/"+f,dest+"/can-artificial-minds-feel/"+n)
    say(line)
bad=[f for f in files if sha(open(new+"/"+f,"rb").read()) not in {sha(open(p,"rb").read()) for p in glob.glob(glob.escape(dest)+"/**/"+glob.escape(os.path.basename(f)),recursive=True)}]
say("in the copy now:",len(files)-len(bad),"of",len(files),"" if not bad else "missing: "+", ".join(bad))
