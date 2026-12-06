# Упаковка звука: audio/raw/*.mp3 -> audio/pack/*.mp3 + audio/pack/manifest.json
# python3 tools/pack_audio.py [voices|music|amb|sfx ...]
import json, os, re, subprocess, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RAW = os.path.join(ROOT, 'audio', 'raw')
PACK = os.path.join(ROOT, 'audio', 'pack')
os.makedirs(PACK, exist_ok=True)
WANT = set(sys.argv[1:]) or {'voices', 'music', 'amb', 'sfx'}
MAN = json.load(open(os.path.join(ROOT, 'audio', 'manifest.json'), encoding='utf-8'))
NAMES = {'voices': [it['n'] for it in MAN['tts']], 'music': [it['n'] for it in MAN['music']],
         'amb': [it['n'] for it in MAN['amb']], 'sfx': [it['n'] for it in MAN['sfx']]}


def run(args):
    p = subprocess.run(['ffmpeg', '-hide_banner', '-loglevel', 'error', '-y'] + args, capture_output=True, text=True)
    if p.returncode != 0:
        raise RuntimeError(p.stderr[:500])


def dur(path):
    p = subprocess.run(['ffprobe', '-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', path], capture_output=True, text=True)
    return float(p.stdout.strip() or 0)


def vol(path):
    p = subprocess.run(['ffmpeg', '-hide_banner', '-i', path, '-af', 'volumedetect', '-f', 'null', '-'], capture_output=True, text=True)
    m = re.search(r'mean_volume: (-?[\d.]+) dB', p.stderr); x = re.search(r'max_volume: (-?[\d.]+) dB', p.stderr)
    return (float(m.group(1)) if m else -30.0), (float(x.group(1)) if x else -3.0)


def pack_voice(name):
    src = os.path.join(RAW, name + '.mp3'); dst = os.path.join(PACK, name + '.mp3')
    tmp = os.path.join(PACK, '_t_' + name + '.wav')
    af = ('silenceremove=start_periods=1:start_threshold=-40dB:start_silence=0.02,areverse,'
          'silenceremove=start_periods=1:start_threshold=-40dB:start_silence=0.08,areverse')
    run(['-i', src, '-af', af, '-ac', '1', '-ar', '24000', tmp])
    mean, mx = vol(tmp)
    gain = min(-18.0 - mean, -1.0 - mx)
    run(['-i', tmp, '-af', 'volume=%.1fdB' % gain, '-ac', '1', '-ar', '24000', '-b:a', '32k', '-codec:a', 'libmp3lame', dst])
    os.remove(tmp)
    return dur(dst), os.path.getsize(dst)


def pack_loop(name, L, X, target_mean, br):
    src = os.path.join(RAW, name + '.mp3'); dst = os.path.join(PACK, name + '.mp3')
    D = dur(src)
    if D < L + X + 1:
        L = max(8.0, D - X - 0.5)
    if D < X * 2 + 1:
        run(['-i', src, '-ac', '2', '-ar', '32000', '-b:a', br, '-codec:a', 'libmp3lame', dst])
        return dur(dst), os.path.getsize(dst), D
    fc = ('[0:a]atrim=%f:%f,asetpts=PTS-STARTPTS[t];[0:a]atrim=0:%f,asetpts=PTS-STARTPTS[h];'
          '[t][h]acrossfade=d=%f:c1=tri:c2=tri[x];[0:a]atrim=%f:%f,asetpts=PTS-STARTPTS[b];'
          '[x][b]concat=n=2:v=0:a=1[o]') % (L, L + X, X, X, X, L)
    tmp = os.path.join(PACK, '_t_' + name + '.wav')
    run(['-i', src, '-filter_complex', fc, '-map', '[o]', '-ac', '2', '-ar', '32000', tmp])
    mean, mx = vol(tmp)
    gain = min(target_mean - mean, -1.0 - mx)
    run(['-i', tmp, '-af', 'volume=%.1fdB' % gain, '-ac', '2', '-ar', '32000', '-b:a', br, '-codec:a', 'libmp3lame', dst])
    os.remove(tmp)
    return dur(dst), os.path.getsize(dst), D


def pack_sfx(name):
    src = os.path.join(RAW, name + '.mp3'); dst = os.path.join(PACK, name + '.mp3')
    D = dur(src)
    L = min(D, 3.0)
    af = 'atrim=0:%f,asetpts=PTS-STARTPTS,afade=t=out:st=%f:d=0.25' % (L, max(0.0, L - 0.25))
    tmp = os.path.join(PACK, '_t_' + name + '.wav')
    run(['-i', src, '-af', af, '-ac', '1', '-ar', '24000', tmp])
    mean, mx = vol(tmp)
    gain = min(-14.0 - mean, -1.0 - mx)
    run(['-i', tmp, '-af', 'volume=%.1fdB' % gain, '-ac', '1', '-ar', '24000', '-b:a', '32k', '-codec:a', 'libmp3lame', dst])
    os.remove(tmp)
    return dur(dst), os.path.getsize(dst)


out = {'voices': {}, 'music': {}, 'amb': {}, 'sfx': {}, 'missing': []}
for kind in ('voices', 'music', 'amb', 'sfx'):
    for name in NAMES[kind]:
        src = os.path.join(RAW, name + '.mp3')
        if not os.path.exists(src):
            out['missing'].append(name); continue
        if kind not in WANT and os.path.exists(os.path.join(PACK, name + '.mp3')):
            d = dur(os.path.join(PACK, name + '.mp3'))
            out[kind][name] = {'d': round(d, 2), 'b': os.path.getsize(os.path.join(PACK, name + '.mp3'))}
            continue
        try:
            if kind == 'voices':
                d, b = pack_voice(name)
            elif kind == 'music':
                d, b, D = pack_loop(name, 60.0, 4.0, -21.0, '48k')
            elif kind == 'amb':
                d, b, D = pack_loop(name, 18.0, 2.0, -27.0, '48k')
            else:
                d, b = pack_sfx(name)
            out[kind][name] = {'d': round(d, 2), 'b': b}
            print(kind, name, '%.2fs' % d, b, flush=True)
        except Exception as e:
            print('ERR', kind, name, str(e)[:300], flush=True)
tot = sum(v['b'] for k in ('voices', 'music', 'amb', 'sfx') for v in out[k].values())
out['bytes'] = tot
json.dump(out, open(os.path.join(PACK, 'manifest.json'), 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
print('TOTAL bytes', tot, 'missing', len(out['missing']))
