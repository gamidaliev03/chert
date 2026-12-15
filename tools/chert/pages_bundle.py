#!/usr/bin/env python3
"""Repackage an already verified single-threaded Godot export for /city/.

Unmodified binary files are sliced on content-defined boundaries. Inserting
one small asset doesn't invalidate the whole download on the next update.
"""
from __future__ import annotations
import argparse
import base64
import gzip
import hashlib
import json
import re
import shutil
import time
from pathlib import Path

TEMPLATES = Path(__file__).resolve().parent / "pages"
# A deterministic byte pattern, rather than offsets which shift with edits.
SEAM = re.compile(rb'\x93\xcd[\x00-\x35]')
MIN, MAX = 240 * 1024, 896 * 1024


def slices(data: bytes):
    begin = 0
    while begin < len(data):
        limit = min(len(data), begin + MAX)
        marker = SEAM.search(data, begin + MIN, limit)
        end = marker.end() if marker else limit
        if len(data) - end < MIN // 3:
            end = len(data)
        yield data[begin:end]
        begin = end


def pack(source: Path, target: Path, label: str, created: int = 0):
    if not re.fullmatch('[A-Za-z0-9][A-Za-z0-9._-]{0,47}', label):
        raise ValueError('Неверный номер сборки')
    page = (source / 'index.html').read_text('utf8')
    engine = (source / 'index.js').read_text('utf8')
    if '</script' in engine.lower() or page.count('<script src="index.js"></script>') != 1:
        raise ValueError('Нужен обычный однопоточный экспорт Godot')
    if 'chert-wasm-gzip" content=' in page or '<base ' in page:
        raise ValueError('Укажите каталог до добавления base и gzip')
    worklets = {}
    for path in sorted(source.glob("index.audio.*.js")):
        suffix = path.name[len("index"):]
        marker = 'return `${loadPath}' + suffix + '`;'
        if engine.count(marker) != 1:
            raise ValueError('Неизвестный загрузчик ' + path.name)
        worklets[suffix] = 'data:text/javascript;base64,' + base64.b64encode(path.read_bytes()).decode('ascii')
        engine = engine.replace(marker, 'return window.chertWorklets[' + json.dumps(suffix) + '];')
    if len(worklets) != 2:
        raise ValueError('В штатном экспорте должно быть два аудиомодуля')
    blocks = target / "blocks"
    blocks.mkdir(parents=True, exist_ok=True)
    files, total, added = {}, 0, 0
    for ext in ("wasm", "pck"):
        entries = []
        original = (source / ("index." + ext)).read_bytes()
        check = hashlib.sha256()
        for raw in slices(original):
            z = bytearray(gzip.compress(raw, compresslevel=6, mtime=0))
            z[9] = 255 # deterministic gzip across OSes
            compressed = len(z) + 256 < len(raw)
            wire = bytes(z) if compressed else raw
            sha = hashlib.sha256(wire).hexdigest()
            path = blocks / (sha + ".bin")
            if not path.exists():
                path.write_bytes(wire)
                added += len(wire)
            actual = path.read_bytes()
            if actual != wire:
                raise ValueError(f"Ошибка проверки {sha}")
            check.update(gzip.decompress(actual) if compressed else actual)
            entries.append([sha, len(wire), len(raw), int(compressed)])
            total += len(wire)
        if check.digest() != hashlib.sha256(original).digest():
            raise ValueError('Распакованный архив не совпал с проверенным экспортом')
        files[ext] = entries
        print(f"{ext}: {len(entries)} blocks,{len(original):,} B / {check.hexdigest()}")
    manifest = dict(name=label, created=created or int(time.time()), files=files, transfer=total)
    encoded = json.dumps(manifest, separators=(',', ':'))
    loader = (TEMPLATES / 'cache.js').read_text('utf8')
    shell = ('<script>window.chertRelease=' + encoded + ';window.chertWorklets=' +
             json.dumps(worklets) + ';</script>\n<script>\n' + loader + '\n</script>\n<script>\n' + engine + '\n</script>')
    page = page.replace('<script src="index.js"></script>', shell)
    page = page.replace('<head>', f'<head>\n<meta name="chert-release" content="{label}">', 1)
    page = page.replace('</style>', """
#transfer {font:600 clamp(11px,1.5vw,14px)/1.35 system-ui;color:#a7e6db;margin-top:.8em;max-width:86vw}
#fallback {margin-top:.65em;font-size:.95em;color:#f3e6bf;text-underline-offset:.18em}
#fallback[hidden] {display:none}
@media (max-height:460px) { #transfer {font-size:11px;margin-top:5px} #boot #tip{margin-top:.4em} }
</style>""", 1)
    page = page.replace('</progress>', '</progress>\n  <div id="transfer"></div>\n  <a id="fallback" hidden></a>', 1)
    page = page.replace('window.chertReady = () => {', 'window.chertKeepAlive = watchDownload;\nwindow.chertReady = () => {\n  window.chertCacheReady();', 1)
    page = page.replace('  retry.hidden = false;', '''  retry.hidden = false;
  const backup = document.getElementById('fallback');
  if (backup.dataset.available) backup.hidden = false;''', 1)
    page = page.replace('else if (Engine.getMissingFeatures', '''else if (!window.isSecureContext || !window.crypto?.subtle || !window.DecompressionStream)
  failed("Откройте игру по HTTPS в обновлённом Chrome, Safari, Firefox или Edge.");
else if (Engine.getMissingFeatures''', 1)
    if page.count('window.chertCacheReady();') < 2 or 'id="transfer"' not in page:
        raise ValueError('Не удалось привязать кэш к запуску')
    shutil.copyfile(TEMPLATES / 'offline.js', target / "offline.js")
    (target / "index.html").write_text(page, encoding='utf-8')
    print(f"CHERT {label}: {total:,} B, new {added:,} B, {len(page):,} launcher")


if __name__ == "__main__":
    arg = argparse.ArgumentParser(description=__doc__)
    arg.add_argument('source', type=Path)
    arg.add_argument('target', type=Path)
    arg.add_argument('label')
    arg.add_argument('--created', type=int, default=0)
    opts = arg.parse_args()
    pack(opts.source, opts.target, opts.label, opts.created)
