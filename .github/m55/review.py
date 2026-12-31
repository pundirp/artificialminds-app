from pathlib import Path
import base64,subprocess, json, re, cairosvg, imageio_ffmpeg
ff=imageio_ffmpeg.get_ffmpeg_exe()
out=Path("Coordination/astra/Three")
def data(b):return "data:image/png;base64,"+base64.b64encode(b).decode()
def picture(src,x,y,w,h):return f'<image xlink:href="{src}" x="{x}" y="{y}" width="{w}" height="{h}" preserveAspectRatio="none"/>'
def rect(x,y,w,h,c):return f'<rect x="{x}" y="{y}" width="{w}" height="{h}" fill="{c}"/>'
def circle(x,y,r,s,c):return f'<ellipse cx="{x}" cy="{y}" rx="{r}" ry="{s}" fill="{c}"/>'
body=data(next(Path("App").rglob("GlossStart.png")).read_bytes())
eyes={n:data(next(Path("App").rglob(f"gloss-eyes-{n}.jpg")).read_bytes()).replace("image/png","image/jpeg") for n in range(1,17)}
home=data(subprocess.check_output([ff,"-loglevel","error","-ss","6","-i",str(out/"se.mp4"),"-vf","crop=(iw-6)/2:ih:(iw+6)/2:0","-frames:v","1","-f","image2pipe","-c:v","png","-"]))
letters=re.findall(r'<path transform="translate\((\d+) 0\)" d="([^"]+)"',Path(".github/m55/letters.svg").read_text())
assert len(letters)==15
proc=subprocess.Popen([ff,'-loglevel','error','-y','-f','image2pipe','-framerate','60','-c:v','png','-i','-','-an','-c:v','libx264','-crf','16','-pix_fmt','yuv420p','-movflags','+faststart',str(out/'motion.mp4')],stdin=subprocess.PIPE)
for j,a in enumerate(json.loads(Path('.github/m55/geo.json').read_text())):
    svg='<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" viewBox="0 0 375 667" width="750" height="1334">'
    if j<28:
        x,y,w=a["t"]
        x-=w/2
        y-=w/2
        u=w/1024
        svg+=rect(0,0,375,667,"#bb0000")+picture(body,x,y,w,w)
        if a['look']:svg+=picture(eyes[a['look']],x+166*u,y+255*u,692*u,338*u)
        svg+=circle(x+512*u,y+869*u,a['iris'],a['iris'],'white')
    elif a["veil"][2]==1 and a["veil"][0]>=667:svg+=rect(0,0,375,667,'white')
    else:
        top,fade,o=a['veil']
        svg+=picture(home,0,0,375,667)
        svg+=f'<defs><linearGradient id="v" x1="0" y1="0" x2="0" y2="1"><stop stop-color="white"/><stop offset="1" stop-color="white" stop-opacity="0"/></linearGradient></defs><g opacity="{o}">'+rect(0,0,375,top,"white")+rect(0,top,375,fade,"url(#v)")+'</g>'
        if a['clear']==1:svg+=rect(111,30,153,25,'white')
    x,y,w=a['name']
    svg+=f'<g opacity="{a["clear"]}"><g transform="translate({x-w/2} {y-w*138/2203}) scale({w/2203})" fill="#111" fill-rule="evenodd" opacity="{a["letters"]}">'
    for left,path in letters:
        d=dict(zip(['509','943','1626'],a["give"])).get(left,0)
        svg+=f'<path transform="translate({left} 260) translate(38 0) scale({1+0.002*d} {1-d/161}) translate(-38 -260)" d="{path}"/>'
    svg+=f'</g><g opacity="{a["ink"]}">'
    for x,y,r,s in a["dots"]:svg+=circle(x,y,r,s,'#111')
    svg+='</g></g></svg>'
    proc.stdin.write(cairosvg.svg2png(bytestring=svg.encode()))
proc.stdin.close()
assert proc.wait()==0
subprocess.run([ff,'-loglevel','error','-y','-i',str(out/'motion.mp4'),'-vf','fps=10,scale=-2:235,tile=5x5','-frames:v','1','-q:v','2',str(out/'motion.jpg')],check=True)
