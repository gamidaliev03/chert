"""Render six Russian station lines. Usage: python voice.py denis.onnx existing-output-dir"""
import json
import subprocess
import sys
import tempfile
import wave
from pathlib import Path

from piper_tts import PiperVoice, SynthesisConfig


manifest = json.loads((Path(__file__).resolve().parents[1] / 'manifest.json').read_text())
voice = PiperVoice.load(Path(sys.argv[1]))
out = Path(sys.argv[2])
with tempfile.TemporaryDirectory() as scratch:
    for key, clip in manifest['clips'].items():
        if clip['kind'] not in ('presenter', 'caller'):
            continue
        is_caller = clip['kind'] == 'caller'
        wav = Path(scratch) / (key + '.wav')
        config = SynthesisConfig(length_scale=.99 if is_caller else .96, noise_scale=.50,
                                 noise_w_scale=.333, sentence_silence=.13)
        with wave.open(str(wav), 'wb') as f:
            voice.synthesize_wav(clip['caption'], f, syn_config=config)
        band = 'highpass=f=360,lowpass=f=3300' if is_caller else 'highpass=f=90,lowpass=f=8300'
        subprocess.run(['ffmpeg','-loglevel','error','-y','-i',str(wav),'-af',
                        band+',loudnorm=I=-17:TP=-2:LRA=7','-ar','24000','-ac','1',
                        '-c:a','libvorbis','-q:a','3','-metadata','title=Радио КУНИС — '+key,
                        str(out/(key+'.ogg'))],check=True)
