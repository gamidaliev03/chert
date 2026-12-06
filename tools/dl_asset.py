# Скачать сгенерированный ассет по node_id: python3 tools/dl_asset.py <node_id> <out_path>
import json, subprocess, sys, urllib.request
node, out = sys.argv[1], sys.argv[2]
p = subprocess.run(['mcode-tools', 'get_asset_url', node], capture_output=True, text=True)
if p.returncode != 0:
    print('ERR get_asset_url', p.returncode, p.stdout[:300], p.stderr[:300]); sys.exit(2)
d = json.loads(p.stdout)
url = d.get('download_url') or d.get('url')
if not url:
    print('ERR no url', p.stdout[:300]); sys.exit(3)
req = urllib.request.Request(url, headers={'User-Agent': 'Mozilla/5.0'})
with urllib.request.urlopen(req, timeout=120) as r, open(out, 'wb') as f:
    f.write(r.read())
print('OK', out)
