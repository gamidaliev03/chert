"""Bake original sound effects and optionally the dialogue into Ogg Vorbis."""
import argparse
import csv
import math
from pathlib import Path
import random
import subprocess
import tempfile
import wave
from array import array

ROOT = Path(__file__).resolve().parents[2] / "game" / "audio"
RATE = 24000
TAU = math.tau


def encode(samples, output):
    with tempfile.TemporaryDirectory() as directory:
        pcm = Path(directory) / "clip.wav"
        with wave.open(str(pcm), "wb") as wav:
            wav.setparams((1, 2, RATE, 0, "NONE", "not compressed"))
            wav.writeframes(array("h", [round(max(-1, min(1, s)) * 30000) for s in samples]).tobytes())
        subprocess.run(
            ["ffmpeg", "-v", "error", "-y", "-i", pcm, "-c:a", "libvorbis", "-q:a", "4", output],
            check=True,
        )


def effects(folder):
    length = {
        "street": 12, "room": 10, "engine": 8, "bus": 2.25, "terminal": 0.43,
        "phone_ring": 0.75, "door": 0.38, "plate": 0.36, "step_in": 0.21, "step_out": 0.19, "rain": 9,
    }
    for name, duration in length.items():
        rng = random.Random(name)
        stream = []
        bass = 0.0
        for frame in range(round(duration * RATE)):
            t = frame / RATE
            noise = rng.uniform(-1.0, 1.0)
            bass = bass * 0.982 + noise * 0.018
            envelope = min(1.0, t * 110, (duration - t) * 60)
            if name == "street":
                bird = max(0, math.sin(t * 1.36) - 0.8) * max(0, math.sin(t * 52))
                value = bass * (1 + 0.15 * math.sin(t * 1.34)) + 0.11 * bird * math.sin(TAU * (1910 + 900 * t % 400) * t)
            elif name == "rain":
                value = bass * 1.2 + noise * (0.16 + 0.035 * math.sin(t * 2.7))
            elif name == "room":
                value = 0.70 * bass + 0.022 * math.sin(TAU * 98 * t) * math.sin(t * 0.82)
            elif name == "engine":
                value = 0.19 * math.sin(TAU * 56 * t + math.sin(t * 2)) + bass * 0.56
            elif name == "bus":
                rumble = 0.22 * math.sin(TAU * (54 * t + 4.1 * t * t))
                vent = 0.64 * noise * (math.exp(-7.1 * (t - 0.41)) if t > 0.41 else 0.0)
                value = vent + rumble * math.exp(-1.05 * t) + bass * 0.95
            elif name in ("terminal", "phone_ring"):
                value = 0.36 * math.sin(TAU * (886 * t if t < 0.115 else 1080 * t)) * math.exp(-6.0 * t)
            elif name == "door":
                value = (bass * 1.1 + 0.18 * math.sin(TAU * (116 + t * 74) * t)) * math.exp(-9 * t)
            elif name == "plate":
                value = (0.21 * math.sin(TAU * 583 * t) + 0.16 * math.sin(TAU * 1717 * t)) * math.exp(-17 * t)
            else:
                body = 0.20 * math.sin(TAU * (90 - 28 * t) * t)
                value = (body + (0.05 if name == "step_in" else 0.15) * noise) * math.exp(-24 * t)
            stream.append(value * envelope)
        encode(stream, folder / f"{name}.ogg")


def music(folder):
    beat = 0.50
    motif = (64, 0, 67, 71, 70, 67, 0, 64, 62, 0, 65, 69, 67, 65, 0, 57,
             60, 64, 67, 64, 62, 0, 60, 55, 59, 62, 65, 0, 64, 60, 59, 0)
    chords = ((45, 57, 60, 64), (41, 53, 57, 60), (48, 55, 60, 64), (43, 55, 59, 62))
    duration = len(motif) * beat
    samples = []
    for frame in range(round(duration * RATE)):
        t = frame / RATE
        index = min(len(motif) - 1, int(t / beat))
        pulse = t % beat
        note = motif[index]
        chord = chords[index // 8]
        out = 0.0
        if note:
            frequency = 440 * 2 ** ((note - 69) / 12)
            wavelet = math.sin(TAU * frequency * pulse) + 0.19 * math.sin(TAU * frequency * pulse * 2.002)
            out += 0.24 * wavelet * (1 - math.exp(-85 * pulse)) * math.exp(-5.8 * pulse)
        for part in chord:
            frequency = 440 * 2 ** ((part - 69) / 12)
            out += 0.023 * math.sin(TAU * frequency * t) * (0.60 + 0.39 * math.sin(t * 2))
        samples.append(out * min(1.0, t * 14, (duration - t) * 9))
    encode(samples, folder / "radio_song.ogg")


def voices(folder, model_file):
    import torch

    torch.set_num_threads(4)
    torch.manual_seed(8)
    model = torch.package.PackageImporter(str(model_file)).load_pickle("tts_models", "model")
    with (ROOT / "voice.tsv").open(encoding="utf-8") as manifest:
        for line in csv.DictReader(manifest, delimiter="\t"):
            output = folder / f"{line['id']}.ogg"
            pcm = model.apply_tts(text=line["text"], speaker=line["voice"], sample_rate=RATE)
            encode(pcm.tolist(), output)
            print(output.name, flush=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--silero", type=Path, help="Local v5_ru.pt from the Silero model catalogue.")
    args = parser.parse_args()
    clips = ROOT / "clips"
    clips.mkdir(exist_ok=True)
    effects(clips)
    music(clips)
    if args.silero:
        voices(clips, args.silero)
