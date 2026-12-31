"""Make silent comparison films at original speed from freshly installed simulators."""
from pathlib import Path
import subprocess, statistics, math
import imageio_ffmpeg
ff=imageio_ffmpeg.get_ffmpeg_exe()
out=Path('Coordination/astra/Films')
out.mkdir(parents=True,exist_ok=True)
def read(path,fix):
    raw=subprocess.check_output([ff,'-loglevel','error','-i',str(path),'-an','-vf',fix+',fps=30,scale=36:64','-pix_fmt','rgb24','-f','rawvideo','-'])
    n=36*64*3
    return [raw[i:i+n] for i in range(0,len(raw),n)]
def measure(device,variant):
    path=Path('proof')/(device+'-'+variant+'.mp4')
    if variant=='today':path=Path('earlier')/path.name
    elif device!='ipad':path=Path('phones')/path.name
    diag=subprocess.run([ff,'-i',str(path),'-vf','showinfo','-f','null','-'],stderr=subprocess.PIPE).stderr.decode(errors='replace')
    times=[float(l.split('pts_time:')[1].split()[0]) for l in diag.splitlines() if 'pts_time:' in l and 'showinfo' in l]
    print(device,variant,'stalls',[(round(a,2),round(b,2)) for a,b in zip(times,times[1:]) if b-a>.099 and a>7][-15:],flush=True)
    jumps=[(k, times[k-1]+1/60-t) for k,t in enumerate(times) if k and t<times[k-1]-.05]
    print(device,variant,'backward',jumps,flush=True)
    fix='setpts=PTS-STARTPTS'
    if device=='se' and variant=='tv':
        assert len(jumps)==1 and jumps[0][0]==248
        fix+=r'+gte(N\,248)*1.693333/TB'
    frames=read(path,fix)
    stats=[]
    for fr in frames:
        red=white=0
        for r,g,b in zip(fr[::3],fr[1::3],fr[2::3]):
            if r>108 and max(g,b)<68:red+=1
            if min(r,g,b)>235:white+=1
        stats.append((red/2304,white/2304))
    # Ignore SpringBoard swipes in the first part of the recording.
    i=next(i for i in range(max(0,len(stats)-510),len(stats)-10) if all(max(r/.28,w/.82)>1 for r,w in stats[i:i+6]))
    still=frames[max(0,i-21)]
    def diff(fr):return sum(abs(x-y) for x,y in zip(fr,still))/len(fr)
    onset=next((k for k in range(max(0,i-16),i) if diff(frames[k])>9 and diff(frames[k+1])>9),i)
    start=max(0,onset-15)
    first_red=next((k for k in range(start,len(stats)) if stats[k][0]>.29),None)
    end_red=next((k for k in range(first_red or start,len(stats)) if stats[k][1]>.8),None)
    if variant=='tv' and first_red is None:print('No TV in '+device)
    lead=stats[start:(end_red if variant=='tv' else onset+60)]
    print(device,variant,'first expansion',onset/30,'red',first_red,'paper',end_red,'near-white samples',sum(w>.90 for r,w in lead),'of',len(lead),flush=True)
    with (out/(device+'-'+variant+'.csv')).open('w') as f:
        print('seconds_from_expansion,red_fraction,white_fraction,top_red,bottom_red',file=f)
        for k in range(start,min(start+225,len(frames))):
            fr=frames[k];r,w=stats[k]
            def channel(y):return statistics.median(fr[y*108+24:y*108+84:3])
            print('%.3f,%.4f,%.4f,%d,%d'%((k-onset)/30,r,w,channel(2),channel(61)),file=f)
    return path,start,fix
for d in ('se','ipad','max'):
    a,at,af=measure(d,'today')
    b,bt,bf=measure(d,'tv')
    dest=str(out/(d+'.mp4'))
    if d!='se':continue
    # No change of speed. Hold the last frame only if the recording ends early.
    subprocess.run([ff,'-loglevel','error','-y','-i',str(a),'-i',str(b),'-filter_complex',
        f'[0:v]setpts=PTS-STARTPTS,fps=30,trim=start_frame={at},setpts=PTS-STARTPTS,scale=-2:960,pad=iw+6:ih:0:0:black,tpad=stop_mode=clone:stop_duration=2[a];[1:v]{bf},fps=30,trim=start_frame={bt},setpts=PTS-STARTPTS,scale=-2:960,tpad=stop_mode=clone:stop_duration=2[b];[a][b]hstack=inputs=2,setsar=1[v]',
        '-map','[v]','-map_metadata','-1','-an','-t','7','-vcodec','libx264','-preset','fast','-crf','19','-pix_fmt','yuv420p','-movflags','+faststart',dest],check=True)
    subprocess.run([ff,'-loglevel','error','-y','-i',dest,'-vf','fps=5,scale=-2:150,tile=5x7','-frames:v','1','-q:v','3',str(out/(d+'.jpg'))],check=True)
