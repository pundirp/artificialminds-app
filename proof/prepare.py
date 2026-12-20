import json,shutil,subprocess as sp
from pathlib import Path
from urllib.parse import urlparse,unquote
import mimetypes
dest=Path('original')
for url,record in json.load(open('Pages/manifest.json'))['pages'].items():
 p=dest/unquote(urlparse(url).path).lstrip('/')
 assert dest.resolve() in p.resolve().parents
 p.parent.mkdir(exist_ok=True,parents=True)
 if p.name:shutil.copyfile(Path('Pages')/record['name'],p)
shutil.copytree(dest,'patched')
for patch in sorted(Path('proof').glob('*.patch')):
 for line in patch.read_text().splitlines():
  if line.startswith('diff --git '):file=line.split(' b/')[1]
  if line.startswith('index '):assert sp.check_output(['git','hash-object',dest/file]).decode().strip()==line.split()[1].split('..')[0]
 sp.run(['git','apply','--directory=patched',patch],check=True)
