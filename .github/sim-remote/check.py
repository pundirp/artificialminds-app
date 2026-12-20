import subprocess, re, json, pathlib
from pathlib import Path
dest=Path('sim-out')
result=Path('.sim/results/checks.xcresult')
target=Path('.sim/build9')
def export():
    summary=json.loads(subprocess.check_output(['xcrun','xcresulttool','get','test-results','summary','--path',str(result)],stderr=subprocess.DEVNULL))
    (dest/'checks.md').write_text('Build 9 focused tests\n\n'+'\n'.join('- '+k+' '+str(int(summary[k])) for k in ('totalTestCount','passedTests','failedTests','skippedTests'))+'\n')
    subprocess.run(['xcrun','xcresulttool','export','attachments','--path',str(result),'--output-path',str(target)],check=True,capture_output=True)
    rows=json.loads((target/'manifest.json').read_bytes())
    steps=dest/'steps.tsv'
    n=len(steps.read_text().splitlines())
    for group in rows:
        for item in group.get('attachments',[]):
            label=item.get('suggestedHumanReadableName','')
            name=item.get('exportedFileName','')
            if not re.fullmatch(r'[\w.-]+\.png',name,re.I):continue
            match=re.search(r'B9-([a-zA-Z0-9_-]+)',label)
            if not match:continue
            f=target/name
            if not f.is_file() or f.is_symlink():continue
            n+=1
            out='%04d.jpg'%n
            subprocess.run(['sips','-s','format','jpeg','-Z','900',str(f),'--out',str(dest/out)],check=True,capture_output=True)
            with steps.open('a') as fp:fp.write('%d\tBuild 9 %s\t%s\n'%(n,match.group(1)[:86],out))
    print('Combined count',n)
try:export()
except Exception:print('Check image export incomplete')
