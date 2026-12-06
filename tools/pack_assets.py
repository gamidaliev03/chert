# Сборка src/05_assets.js: звук (audio/pack) и картинки (img/pack) в base64.
# python3 tools/pack_assets.py
import base64, json, os, re

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PACK = os.path.join(ROOT, 'audio', 'pack')
IMGP = os.path.join(ROOT, 'img', 'pack')
OUT = os.path.join(ROOT, 'src', '05_assets.js')
MIME = {'.jpg': 'image/jpeg', '.jpeg': 'image/jpeg', '.png': 'image/png', '.webp': 'image/webp'}

man = json.load(open(os.path.join(PACK, 'manifest.json'), encoding='utf-8'))
a = {}
for kind in ('voices', 'music'):   # эмбиент и эффекты — синтез, генератор музыки для них не годится
    for name in man[kind]:
        p = os.path.join(PACK, name + '.mp3')
        if os.path.exists(p):
            a[name] = base64.b64encode(open(p, 'rb').read()).decode('ascii')
vox = {}
for name in man['voices']:
    m = re.match(r'^([a-z]+)_([a-z]+)_(\d+)$', name)
    if not m:
        continue
    v, it, _ = m.groups()
    vox.setdefault(v, {}).setdefault(it, []).append(name)
i = {}
if os.path.isdir(IMGP):
    for f in sorted(os.listdir(IMGP)):
        ext = os.path.splitext(f)[1].lower()
        if ext in MIME:
            i[os.path.splitext(f)[0]] = 'data:%s;base64,%s' % (MIME[ext], base64.b64encode(open(os.path.join(IMGP, f), 'rb').read()).decode('ascii'))
out = '// ===== Встроенные ресурсы: звук и картинки (генерируется tools/pack_assets.py) =====\n'
out += 'const ASSETS = { a: ' + json.dumps(a, separators=(',', ':')) + ', i: ' + json.dumps(i, separators=(',', ':')) + ' };\n'
out += 'const VOX = ' + json.dumps(vox, ensure_ascii=False, separators=(',', ':')) + ';\n'
open(OUT, 'w', encoding='utf-8').write(out)
print('assets: audio', len(a), sum(len(v) for v in a.values()), 'bytes; images', len(i), sum(len(v) for v in i.values()), 'bytes; voices', len(vox))
