#!/usr/bin/env python3
"""Checks measure-sound.py on sounds with known hits.

    python3 skills/ios-haptics-evals/check_measure_sound.py
"""
import array
import math
import pathlib
import re
import shutil
import subprocess
import sys
import tempfile
import wave

here = pathlib.Path(__file__).resolve().parent
script = here.parent / "ios-haptics-shared" / "measure-sound.py"
RATE = 44100


def write(path, seconds, hits=(), swell=None):
    """`hits`: start, level, frequency and fade time. `swell`: start, level, frequency and length."""
    x = [0.0] * int(seconds * RATE)
    for start, level, frequency, fade in hits:
        for i in range(int(start * RATE), len(x)):
            t = i / RATE - start
            x[i] += level * math.exp(-t / fade) * math.sin(2 * math.pi * frequency * t)
    if swell:
        start, level, frequency, length = swell
        for i in range(int(start * RATE), int((start + length) * RATE)):
            t = i / RATE - start
            x[i] += level * t / length * math.sin(2 * math.pi * frequency * t)
    with wave.open(str(path), "w") as f:
        f.setnchannels(1), f.setsampwidth(2), f.setframerate(RATE)
        f.writeframes(array.array("h", [int(32000 * v) for v in x]).tobytes())


def check(name, path, expected):
    """`expected`: start, hardness and "swell" or not, for each hit."""
    out = subprocess.run([sys.executable, str(script), str(path)], capture_output=True, text=True)
    found = [(float(m[1]), m[2], "(swell)" in m[0])
             for m in re.finditer(r"start ([\d.]+) .*hardness (\w+).*", out.stdout)]
    right = out.returncode == 0 and len(found) == len(expected) and all(
        abs(f[0] - e[0]) <= (0.03 if e[2] else 0.005) and f[1:] == e[1:] for f, e in zip(found, expected))
    if not right:
        sys.exit(f"MEASURE SOUND FAILED: {name}\nwant {expected}\n{out.stdout}{out.stderr}")


with tempfile.TemporaryDirectory() as folder:
    work = pathlib.Path(folder)
    check("a thump, then a ping", here / "fixtures/sound/chime.wav", [(0, "soft", False), (0.3, "hard", False)])
    write(work / "knock.wav", 0.5, [(0.1, 0.5, 600, 0.03), (0.22, 0.5, 600, 0.03)])
    check("two knocks", work / "knock.wav", [(0.1, "medium", False), (0.22, "medium", False)])
    write(work / "ring.wav", 1, [(0, 0.6, 3000, 0.3), (0.4, 0.35, 120, 0.05)])
    check("a thump under a bell that still rings", work / "ring.wav", [(0, "hard", False), (0.4, "soft", False)])
    write(work / "swell.wav", 1, swell=(0.1, 0.6, 400, 0.5))
    check("a swell", work / "swell.wav", [(0.12, "medium", True)])
    write(work / "silent.wav", 0.3)
    check("silence", work / "silent.wav", [])
    if shutil.which("afconvert"):
        subprocess.run(["afconvert", "-f", "m4af", "-d", "aac", work / "knock.wav", work / "knock.m4a"], check=True)
        check("an m4a file", work / "knock.m4a", [(0.1, "medium", False), (0.22, "medium", False)])
print("Measure sound: right hits, pitch and swells")
