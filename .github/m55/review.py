"""Make silent comparison films at original speed from freshly installed simulators."""
from pathlib import Path
import subprocess, statistics, math
import imageio_ffmpeg
ff=imageio_ffmpeg.get_ffmpeg_exe()
out=Path('Coordination/astra/Films')
out.mkdir(parents=True,exist_ok=True)
def read(path):
    raw=subprocess.check_output([ff,'-loglevel','error','-i',str(path),'-an','-vf','setpts=PTS-STARTPTS,fps=30,scale=36:64','-pix_fmt','rgb24','-f','rawvideo','-'])
    n=36*64*3
    return [raw[i:i+n] for i in range(0,len(raw),n)]
def measure(device,variant):
    path=Path('proof')/(device+'-'+variant+'.mp4')
    if variant=='today':path=Path('earlier')/path.name
    elif device!='ipad':path=Path('phones')/path.name
    diag=subprocess.run([ff,'-i',str(path),'-vf','showinfo','-f','null','-'],stderr=subprocess.PIPE).stderr.decode(errors='replace')
    times=[float(l.split('pts_time:')[1].split()[0]) for l in diag.splitlines() if 'pts_time:' in l and 'showinfo' in l]
    print(device,variant,'stalls',[(round(a,2),round(b,2)) for a,b in zip(times,times[1:]) if b-a>.099 and a>7][-15:],flush=True)
    raw=subprocess.check_output([ff,'-loglevel','error','-i',str(path),'-an','-vf','scale=36:64','-fps_mode','passthrough','-pix_fmt','rgb24','-f','rawvideo','-'])
    frames=[raw[k:k+6912] for k in range(0,len(raw),6912)]
    stats=[]
    for fr in frames:
        red=white=0
        for r,g,b in zip(fr[::3],fr[1::3],fr[2::3]):
            if r>108 and max(g,b)<68:red+=1
            if min(r,g,b)>235:white+=1
        stats.append((red/2304,white/2304))
    print(device,'samples',len(times),len(frames))
    for k,(t,(r,w)) in enumerate(zip(times,stats)):
        if t>6 and t<16 and (r>.02 or w>.6 or abs(t-times[k-1])>.1):print('RAW',k,round(t,4),round(r,3),round(w,3))
measure('se','tv')
(out/'methods.md').write_text('The control comes from run 53044989004, the tablet from 53046592285 and both phones from 53047591959.\n')
