import os, re, pathlib, subprocess, base64
from pathlib import Path
source=Path('sim-out')
repo=Path('screens')
repo.mkdir(exist_ok=True)
def git(*args,ok=True):
    p=subprocess.run(['git','-C',str(repo),*args],capture_output=True,check=ok)
    return p.returncode
def run():
    if not (source/'steps.tsv').is_file(): print('No captures');return
    url='https://github.com/pundirp/artificialminds-app.git'
    git('init','-q')
    git('config','user.name','Astra')
    git('config','user.email','astra@example.invalid')
    ref='refs/heads/astra/shots'
    if git('ls-remote','--exit-code',url,ref,ok=False)==0:
        git('fetch','-q','--depth=1',url,ref)
        git('checkout','-q','--detach','FETCH_HEAD')
    folder=os.environ['GITHUB_RUN_ID']+'-'+os.environ['GITHUB_RUN_ATTEMPT']
    dest=repo/folder
    dest.mkdir()
    lines=['# '+folder,'',os.environ['DEVICE']+' | '+os.environ['REV'],'','Step | Action | Picture','--- | --- | ---']
    for r in (source/'steps.tsv').read_text().splitlines():
        num,action,name=r.split('\t')
        assert re.fullmatch(r'\d+\.jpg',name) and len(action)<180 and '/' not in action
        target=dest/name
        subprocess.run(['sips','-s','format','jpeg','-s','formatOptions','80','-Z','900',str(source/name),'--out',str(target)],check=True,capture_output=True)
        dims=subprocess.check_output(['sips','-g','pixelWidth','-g','pixelHeight',str(target)],stderr=subprocess.DEVNULL)
        sizes=re.findall(rb'pixel(?:Width|Height): (\d+)',dims)
        assert len(sizes)==2 and max(map(int,sizes))<=900
        assert b'/Users/' not in target.read_bytes()
        lines.append(f'{num} | {action} | [{name}]({name})')
    (dest/'index.md').write_text('\n'.join(lines)+'\n')
    if (source/'checks.md').exists():
        (dest/'checks.md').write_text((source/'checks.md').read_text())
    git('add','--',folder)
    git('commit','-qm','[Astra] Simulator screenshots '+folder)
    token=os.environ.pop('JOB_TOKEN')
    os.environ.update(GIT_CONFIG_COUNT='1',GIT_CONFIG_KEY_0='http.https://github.com/.extraheader',GIT_CONFIG_VALUE_0='AUTHORIZATION: basic '+base64.b64encode(('x-access-token:'+token).encode()).decode())
    git('push','-q',url,'HEAD:'+ref)
    print('Published',len(lines)-6,'images')
try:run()
except Exception as e:print('Publication failed',type(e).__name__);raise SystemExit(1)
