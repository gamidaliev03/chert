# Спросить модель, что слышно в аудиофайлах: python3 tools/audio_qa.py "<вопрос>" file1 [file2 ...]
import json, os, subprocess, sys
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
prompt = sys.argv[1]; files = sys.argv[2:]
info = []
for f in files:
    p = subprocess.run(['mcode-tools', 'upload_temp_url', f], capture_output=True, text=True)
    if p.returncode != 0:
        print('ERR upload', f, p.stderr[:300]); continue
    try:
        d = json.loads(p.stdout)
    except Exception:
        print('ERR json', f, p.stdout[:300]); continue
    url = d.get('temp_url') or d.get('url')
    if not url:
        print('ERR nourl', f, p.stdout[:300]); continue
    info.append({'url': url, 'prompt': prompt, 'mime_type': 'audio/mpeg'})
if not info:
    sys.exit(1)
af = os.path.join(ROOT, 'audio', 'tmp', 'qa.json')
json.dump({'audio_info': info}, open(af, 'w', encoding='utf-8'), ensure_ascii=False)
p = subprocess.run(['mcode-tools', 'connector', 'call', 'connector__matrix__audios_understand', '--args-file', af], capture_output=True, text=True)
try:
    d = json.loads(p.stdout)
    for k, r in enumerate(d.get('results', [])):
        print((files[k] if k < len(files) else '?').split('/')[-1], '|', (r.get('description') or r.get('error') or '')[:260])
except Exception as ex:
    print('RAW', p.stdout[:3000])
if p.stderr.strip():
    print('STDERR', p.stderr[:600])
