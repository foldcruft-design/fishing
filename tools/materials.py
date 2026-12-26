"""Build the offline CC0 material pack. Only the build machine uses the network."""
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
import json, hashlib, subprocess
from PIL import Image
root=Path(__file__).resolve().parents[1]
folder=root/'assets/hd'
folder.mkdir(exist_ok=True,parents=True)
manifest=json.loads((root/'tools/materials.json').read_text())
def fetch(item):
    key, meta=item
    dest=folder/(key+'.bank')
    raw=folder/(key+'.download')
    if dest.exists() and not key.startswith('sky') and hashlib.md5(dest.read_bytes()).hexdigest()==meta['md5']:
        return
    if not meta['url'].startswith('https://dl.polyhaven.org/file/ph-assets/'):
        raise ValueError(key)
    subprocess.run(['curl','-fsSL','--retry','4','--retry-all-errors','--max-time','90',meta['url'],'-o',str(raw)],check=True)
    if hashlib.md5(raw.read_bytes()).hexdigest()!=meta['md5']:
        raise ValueError('Asset mismatch: '+key)
    if key.startswith('sky'):
        with Image.open(raw) as img:
            img.draft('RGB',(4096,2048))
            img.crop((0,0,img.width,img.height//2)).resize((4096,1024),Image.Resampling.LANCZOS).save(dest,'JPEG',quality=96)
        raw.unlink()
    else:
        raw.replace(dest)
    print(key,dest.stat().st_size,flush=True)
with ThreadPoolExecutor(4) as workers:
    list(workers.map(fetch,manifest.items()))
print('Offline materials:',sum(f.stat().st_size for f in folder.glob('*.bank')))
