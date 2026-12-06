#!/usr/bin/env python3
# Веб-сборка для GitHub Pages: index.html (код игры, Three.js внутри) + assets.js (звуки и картинки в base64).
#   python3 tools/web_build.py index.html assets.js <файлы модулей в порядке сборки>
# assets.js подключается тегом <script src>, поэтому страница остаётся лёгкой, а звуки не попадают в историю коммитов при каждой правке кода.
import pathlib
import sys

out_html, out_assets = sys.argv[1], sys.argv[2]
files = sys.argv[3:]
root = pathlib.Path(__file__).resolve().parent.parent
head = (root / 'src' / '00_head.html').read_text(encoding='utf-8')
tag = '<script src="https://cdnjs.cloudflare.com/ajax/libs/three.js/r128/three.min.js"></script>'
if tag not in head:
    sys.exit('не найден тег Three.js в src/00_head.html')
three = (root / 'vendor' / 'three.min.js').read_text(encoding='utf-8')
assets = (root / 'src' / '05_assets.js').read_text(encoding='utf-8')
if '</script' in three or '</script' in assets:
    sys.exit('во встраиваемом коде есть </script')
shim = 'const ASSETS = window.__CHERT_ASSETS.ASSETS, VOX = window.__CHERT_ASSETS.VOX;\n'
parts = [head.replace(tag, '<script>\n' + three + '\n</script>\n<script src="assets.js"></script>')]
for f in files:
    if f.endswith('05_assets.js'):
        parts.append(shim)
    else:
        parts.append(pathlib.Path(f).read_text(encoding='utf-8'))
parts.append((root / 'src' / '99_tail.html').read_text(encoding='utf-8'))
pathlib.Path(out_html).write_text(''.join(parts), encoding='utf-8')
pathlib.Path(out_assets).write_text('window.__CHERT_ASSETS=(function(){\n' + assets + '\nreturn {ASSETS:ASSETS,VOX:VOX};\n})();\n', encoding='utf-8')
print('web: ' + out_html + ' + ' + out_assets)
