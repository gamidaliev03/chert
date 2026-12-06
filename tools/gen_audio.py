# Генерация звука по audio/manifest.json через mcode-tools.
# python3 tools/gen_audio.py [tts|music|amb|sfx ...]   (без аргументов — всё)
import json, os, subprocess, sys, time, urllib.request
from concurrent.futures import ThreadPoolExecutor, as_completed

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RAW = os.path.join(ROOT, 'audio', 'raw')
TMP = os.path.join(ROOT, 'audio', 'tmp')
os.makedirs(RAW, exist_ok=True); os.makedirs(TMP, exist_ok=True)
MAN = json.load(open(os.path.join(ROOT, 'audio', 'manifest.json'), encoding='utf-8'))
WANT = set(sys.argv[1:]) or {'tts', 'music', 'amb', 'sfx'}
WORKERS = 3


def run(cmd, timeout=1500):
    try:
        p = subprocess.run(cmd, capture_output=True, text=True, timeout=timeout)
        return p.returncode, p.stdout, p.stderr
    except subprocess.TimeoutExpired:
        return 124, '', 'timeout'


def download(node, name):
    out = os.path.join(RAW, name + '.mp3')
    if os.path.exists(out) and os.path.getsize(out) > 1000:
        return 'skip ' + name
    last = ''
    for attempt in range(3):
        code, so, se = run(['mcode-tools', 'get_asset_url', node], 60)
        if code != 0:
            last = 'url ' + (se or so)[:200]
        else:
            try:
                url = json.loads(so).get('download_url')
            except Exception:
                url = None; last = 'json ' + so[:200]
            if url:
                try:
                    req = urllib.request.Request(url, headers={'User-Agent': 'Mozilla/5.0'})
                    with urllib.request.urlopen(req, timeout=90) as r, open(out + '.part', 'wb') as f:
                        f.write(r.read())
                    os.replace(out + '.part', out)
                    return 'ok ' + name + ' ' + str(os.path.getsize(out))
                except Exception as e:
                    last = 'http ' + str(e)[:200]
        time.sleep(3 + attempt * 5)
    return 'ERR dl ' + name + ' ' + last


def batches(items, n):
    return [items[i:i + n] for i in range(0, len(items), n)]


def call_tool(tool, args, tag, tries=3):
    f = os.path.join(TMP, tag + '.json')
    json.dump(args, open(f, 'w', encoding='utf-8'), ensure_ascii=False)
    last = ''
    for attempt in range(tries):
        code, so, se = run(['mcode-tools', 'connector', 'call', tool, '--args-file', f])
        if code == 0:
            try:
                return json.loads(so), ''
            except Exception:
                last = 'json ' + so[:300]
        else:
            last = (se or so)[:400]
        time.sleep(15 + attempt * 20)
    return None, last


def tts_batch(bi, batch):
    reqs = []
    for it in batch:
        r = {'text': it['t'], 'voice_id': it['v'], 'output_file': it['n']}
        if it.get('e'): r['emotion'] = it['e']
        if it.get('s'): r['speed'] = it['s']
        if it.get('p'): r['pitch'] = it['p']
        reqs.append(r)
    d, err = call_tool('connector__matrix__batch_text_to_audio', {'requests': reqs}, 'tts_%d' % bi)
    if d is None:
        return ['ERR call tts#%d %s' % (bi, err)]
    res = []
    if d.get('failed_items'):
        res.append('FAIL tts#%d %s' % (bi, json.dumps(d['failed_items'], ensure_ascii=False)[:400]))
    for k, s in enumerate(d.get('success_items', [])):
        name = batch[k]['n'] if k < len(batch) else s.get('file_name', 'x').rsplit('.', 1)[0]
        res.append(download(s['node_id'], name))
    return res


def music_batch(bi, batch, tag):
    reqs = [{'prompt': it['p'], 'output_file': it['n'], 'format': 'mp3', 'bitrate': 64000, 'sample_rate': 32000} for it in batch]
    d, err = call_tool('connector__matrix__batch_text_to_music', {'requests': reqs}, '%s_%d' % (tag, bi))
    if d is None:
        return ['ERR call %s#%d %s' % (tag, bi, err)]
    res = []
    items = d.get('success_items') or []
    if not items:
        return ['FAIL %s#%d %s' % (tag, bi, json.dumps(d, ensure_ascii=False)[:600])]
    for k, s in enumerate(items):
        if not isinstance(s, dict) or 'node_id' not in s:
            res.append('FAIL item %s' % json.dumps(s, ensure_ascii=False)[:300]); continue
        name = batch[k]['n'] if k < len(batch) else s.get('file_name', 'x').rsplit('.', 1)[0]
        res.append(download(s['node_id'], name))
    return res


def main():
    jobs = []
    if 'tts' in WANT:
        todo = [it for it in MAN['tts'] if not os.path.exists(os.path.join(RAW, it['n'] + '.mp3'))]
        print('tts todo', len(todo), flush=True)
        for bi, b in enumerate(batches(todo, 10)):
            jobs.append(('tts', bi, b))
    for key in ('music', 'amb', 'sfx'):
        if key in WANT:
            todo = [it for it in MAN[key] if not os.path.exists(os.path.join(RAW, it['n'] + '.mp3'))]
            print(key, 'todo', len(todo), flush=True)
            for bi, b in enumerate(batches(todo, 5)):
                jobs.append((key, bi, b))
    t0 = time.time()
    with ThreadPoolExecutor(max_workers=WORKERS) as ex:
        futs = {}
        for kind, bi, b in jobs:
            if kind == 'tts':
                futs[ex.submit(tts_batch, bi, b)] = 'tts#%d' % bi
            else:
                futs[ex.submit(music_batch, bi, b, kind)] = '%s#%d' % (kind, bi)
        for fu in as_completed(futs):
            try:
                for line in fu.result():
                    print(futs[fu], line, flush=True)
            except Exception as e:
                print(futs[fu], 'ERR future', str(e)[:300], flush=True)
    print('done in %.0fs' % (time.time() - t0), flush=True)


main()
