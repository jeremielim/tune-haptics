#!/usr/bin/env python3
"""Measures each hit in a sound file: when it starts, how loud it is, and its pitch.

    python3 measure-sound.py <sound file>

Needs only Python. A file that is not a 16-bit WAV goes through afconvert (on each Mac)
or ffmpeg first. Prints one line for each hit:

    start     seconds from the start of the file
    level     its peak, next to the loudest hit (1.00)
    pitch     half of its energy is below this frequency
    hardness  the sharpness range for that pitch, as in materials.md
    attack    the time from the start to the peak. 80 ms or more is a swell: a hold, not a tap
"""
import array
import cmath
import math
import os
import shutil
import subprocess
import sys
import tempfile
import wave

HOP = 0.002         # seconds between two points of the envelope
WINDOW = 0.014      # longer than one wave of an 80 Hz sound, so a bass note has a smooth envelope
QUIET = 0.04        # a hit has at least this part of the loudest peak
RISE = 1.6          # a hit is this many times louder than the sound 10 ms before it
MIN_GAP = 0.05      # two starts closer than this are one hit
SWELL = 0.08


def convert(path, folder):
    out = os.path.join(folder, "sound.wav")
    for tool, command in (("afconvert", ["afconvert", "-f", "WAVE", "-d", "LEI16", path, out]),
                          ("ffmpeg", ["ffmpeg", "-nostdin", "-v", "error", "-y", "-i", path, "-c:a", "pcm_s16le", out])):
        if shutil.which(tool) and subprocess.run(command, capture_output=True).returncode == 0:
            return out
    sys.exit(f"Cannot read {path}. Convert it to a 16-bit WAV file first.")


def samples(path):
    with tempfile.TemporaryDirectory() as folder:
        try:
            with wave.open(path) as f:
                plain = f.getsampwidth() == 2
        except (wave.Error, EOFError):
            plain = False
        with wave.open(path if plain else convert(path, folder)) as f:
            rate, channels = f.getframerate(), f.getnchannels()
            data = array.array("h", f.readframes(f.getnframes()))
    if sys.byteorder == "big":
        data.byteswap()
    if channels > 1:
        data = [sum(data[i:i + channels]) / channels for i in range(0, len(data) - channels + 1, channels)]
    return rate, [v / 32768 for v in data]


def fft(x):
    n = len(x)
    if n == 1:
        return x
    even, odd = fft(x[0::2]), fft(x[1::2])
    turned = [cmath.exp(-2j * math.pi * k / n) * odd[k] for k in range(n // 2)]
    return [even[k] + turned[k] for k in range(n // 2)] + [even[k] - turned[k] for k in range(n // 2)]


def power(x, size):
    n = min(len(x), size)
    if n < 8:
        return [0.0] * (size // 2)
    faded = [x[i] * (0.5 - 0.5 * math.cos(2 * math.pi * i / (n - 1))) for i in range(n)]
    return [abs(v) ** 2 / n for v in fft(faded + [0.0] * (size - n))[:size // 2]]


def pitch(x, rate, start, end):
    """The frequency with half of the hit's energy below it. Takes away what rang before the hit."""
    size = 1
    while size < rate * 0.1:
        size *= 2
    after = power(x[start:min(end, start + int(rate * 0.1))], size)
    before = power(x[max(0, start - int(rate * 0.03)):start], size)
    own = [max(0.0, a - b) for a, b in zip(after, before)]
    own[0] = 0.0
    half, total = sum(own) / 2, 0.0
    for i, value in enumerate(own):
        total += value
        if total >= half > 0:
            return i * rate / size
    return 0.0


def find_hits(x, rate):
    hop, window = max(1, int(rate * HOP)), max(1, int(rate * WINDOW))
    level = [max(map(abs, x[i:i + hop])) for i in range(0, len(x), hop)]
    span = max(1, window // hop)
    # The loudest point of the last `span` steps: flat for a steady tone, and it jumps at a hit.
    envelope = [max(level[max(0, i - span + 1):i + 1]) for i in range(len(level))]
    loudest = max(envelope, default=0)
    if loudest < 0.001:
        return []
    back, gap = max(1, round(0.01 / HOP)), round(MIN_GAP / HOP)
    starts, last = [], -gap - 1
    for i, value in enumerate(envelope):
        before = envelope[i - back] if i >= back else 0.0
        if value >= QUIET * loudest and value > RISE * before:
            if i - last > gap:
                starts.append(i)
            last = i            # still the same rise
    hits = []
    for n, i in enumerate(starts):
        stop = starts[n + 1] if n + 1 < len(starts) else len(level)
        peak = max(level[i:stop])
        top = next(k for k in range(i, stop) if level[k] >= 0.9 * peak)
        hits.append({"start": i * hop, "end": stop * hop, "peak": peak, "attack": (top - i) * HOP})
    return hits


def hardness(frequency):
    if frequency < 250:
        return "soft, 0.1 to 0.3"
    if frequency < 1500:
        return "medium, 0.4 to 0.6"
    return "hard, 0.7 to 0.9"


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    rate, x = samples(sys.argv[1])
    hits = find_hits(x, rate)
    print(f"{len(x) / rate:.3f} s, {len(hits)} hits")
    loudest = max((h["peak"] for h in hits), default=1)
    for h in hits:
        f = pitch(x, rate, h["start"], h["end"])
        kind = f"{h['attack'] * 1000:.0f} ms" + (" (swell)" if h["attack"] >= SWELL else "")
        print(f"start {h['start'] / rate:.3f}  level {h['peak'] / loudest:.2f}  pitch {f:.0f} Hz  "
              f"hardness {hardness(f)}  attack {kind}")


if __name__ == "__main__":
    main()
