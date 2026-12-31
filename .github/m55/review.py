"""Make silent comparison films at original speed from freshly installed simulators."""
from pathlib import Path
import subprocess, statistics, math
import imageio_ffmpeg
ff=imageio_ffmpeg.get_ffmpeg_exe()
out=Path('Coordination/astra/Films')
out.mkdir(parents=True,exist_ok=True)
def read(path):
    raw=subprocess.check_output([ff,'-loglevel','error','-i',str(path),'-an','-vf','fps=30,scale=36:64','-pix_fmt','rgb24','-f','rawvideo','-'])
    n=36*64*3
    return [raw[i:i+n] for i in range(0,len(raw),n)]
def measure(device,variant):
    path=Path('proof')/(device+'-'+variant+'.mp4')
    frames=read(path)
    stats=[]
    for fr in frames:
        red=white=0
        for r,g,b in zip(fr[::3],fr[1::3],fr[2::3]):
            if r>108 and max(g,b)<68:red+=1
            if min(r,g,b)>235:white+=1
        stats.append((red/2304,white/2304))
    # Ignore SpringBoard swipes in the first part of the recording.
    i=next(i for i in range(max(0,len(stats)-360),len(stats)-10) if all(max(r/.28,w/.82)>1 for r,w in stats[i:i+6]))
    still=frames[max(0,i-21)]
    def diff(fr):return sum(abs(x-y) for x,y in zip(fr,still))/len(fr)
    onset=next((k for k in range(max(0,i-16),i) if diff(frames[k])>9 and diff(frames[k+1])>9),i)
    start=max(0,onset-15)
    first_red=next((k for k in range(start,len(stats)) if stats[k][0]>.29),None)
    end_red=next((k for k in range(first_red or start,len(stats)) if stats[k][1]>.8),None)
    if variant=='tv' and first_red is None:raise ValueError('No TV in '+device)
    lead=stats[start:(end_red if variant=='tv' else onset+60)]
    print(device,variant,'first expansion',onset/30,'red',first_red,'paper',end_red,'near-white samples',sum(w>.90 for r,w in lead),'of',len(lead),flush=True)
    with (out/(device+'-'+variant+'.csv')).open('w') as f:
        print('seconds_from_expansion,red_fraction,white_fraction,top_red,bottom_red',file=f)
        for k in range(start,min(start+225,len(frames))):
            fr=frames[k];r,w=stats[k]
            def channel(y):return statistics.median(fr[y*108+24:y*108+84:3])
            print('%.3f,%.4f,%.4f,%d,%d'%((k-onset)/30,r,w,channel(7),channel(56)),file=f)
    return path,start/30
for d in ('se','ipad','max'):
 for v in ('tv','today'):
    p=Path('proof')/(d+'-'+v+'.mp4')
    frames=read(p)
    print(d,v,"length",len(frames)/30,"peak red / white",flush=True)
    print([(i//30,int(100*sum(1 for r,g,b in zip(x[::3],x[1::3],x[2::3]) if r>110 and max(g,b)<68)/2304),int(100*sum(1 for r,g,b in zip(x[::3],x[1::3],x[2::3]) if min(r,g,b)>235)/2304)) for i,x in enumerate(frames) if i%30==0][-25:],flush=True)
    subprocess.run([ff,'-loglevel','error','-y','-sseof','-13','-i',str(p),'-vf','fps=2,scale=-2:170,tile=6x5','-frames:v','1','-q:v','2',str(out/(d+'-'+v+'.jpg'))],check=True)
