#!/usr/bin/env python3
"""Synthesise the theme's sound effects.

Nothing here is sampled: every file in sounds/ comes out of this script, so the
binaries in the repository can be regenerated and checked.

    python3 tools/make-sounds.py sounds/
"""

import math
import os
import random
import struct
import sys
import wave

RATE = 44100
random.seed(1987)  # the model number, and a reproducible result


def write(path, samples, peak=0.85):
    top = max(abs(s) for s in samples) or 1.0
    scale = peak / top
    frames = b"".join(
        struct.pack("<h", int(max(-1.0, min(1.0, s * scale)) * 32767)) for s in samples
    )
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(frames)
    print("%-28s %5.0f ms  %6d bytes" % (path, 1000 * len(samples) / RATE, len(frames)))


def n(seconds):
    return int(seconds * RATE)


def decay(i, length, power=4.0):
    x = i / max(1, length)
    return math.exp(-power * x)


def lowpass(buf, cutoff):
    """One pole, for taking the fizz off white noise."""
    a = math.exp(-2 * math.pi * cutoff / RATE)
    out, prev = [], 0.0
    for s in buf:
        prev = (1 - a) * s + a * prev
        out.append(prev)
    return out


def noise(length):
    return [random.uniform(-1, 1) for _ in range(length)]


def square(i, freq, duty=0.5):
    phase = (i * freq / RATE) % 1.0
    return 1.0 if phase < duty else -1.0


# --- the effects ---------------------------------------------------------

def beep():
    """The one beep a healthy machine gives you."""
    length = n(0.17)
    out = []
    for i in range(length):
        a = min(1.0, i / n(0.004)) * min(1.0, (length - i) / n(0.012))
        out.append(square(i, 1046.5) * 0.55 * a)
    return out


def clack():
    """A key bottoming out: a click, and the plate ringing under it."""
    length = n(0.055)
    hit = lowpass(noise(length), 5200)
    out = []
    for i in range(length):
        d = decay(i, length, 22.0)
        ring = math.sin(2 * math.pi * 2100 * i / RATE) * decay(i, length, 30.0) * 0.3
        body = math.sin(2 * math.pi * 320 * i / RATE) * decay(i, length, 16.0) * 0.25
        out.append((hit[i] * d + ring + body) * 0.8)
    return out


def buzz():
    """Wrong. A dry, mains-coloured rasp with the gate stuttering over it."""
    length = n(0.52)
    out = []
    for i in range(length):
        gate = 1.0 if (i // n(0.028)) % 2 == 0 else 0.35
        tone = square(i, 98, 0.35) * 0.5 + square(i, 147, 0.5) * 0.3
        grit = random.uniform(-1, 1) * 0.12
        env = min(1.0, i / n(0.003)) * decay(i, length, 2.2)
        out.append((tone + grit) * gate * env)
    return lowpass(out, 3200)


def degauss():
    """Power on: the coil thumps, then the flyback finds its note."""
    length = n(0.8)
    thump_len = n(0.26)
    out = [0.0] * length
    for i in range(thump_len):
        f = 62 - 22 * (i / thump_len)
        out[i] += math.sin(2 * math.pi * f * i / RATE) * decay(i, thump_len, 5.0) * 0.9
    ring = lowpass(noise(n(0.35)), 900)
    for i, s in enumerate(ring):
        out[i] += s * decay(i, len(ring), 6.0) * 0.5
    # the whine coming up to pitch and settling
    for i in range(length):
        t = i / length
        f = 4200 + 1900 * min(1.0, t * 3.0)
        a = min(1.0, max(0.0, (t - 0.18) * 4)) * (1 - t * 0.5) * 0.07
        out[i] += math.sin(2 * math.pi * f * i / RATE) * a
    return out


def snap():
    """Power off: the picture falls in, the glass holds the static."""
    length = n(0.75)
    out = [0.0] * length
    # the whine sliding down and stopping dead
    stop = n(0.3)
    for i in range(stop):
        t = i / stop
        f = 6300 * (1 - 0.72 * t * t)
        out[i] += math.sin(2 * math.pi * f * i / RATE) * (1 - t) * 0.22
    # the crack as the raster folds
    crack = lowpass(noise(n(0.09)), 7000)
    at = n(0.26)
    for i, s in enumerate(crack):
        out[at + i] += s * decay(i, len(crack), 14.0) * 0.95
    # dust finding the charged glass
    for i in range(at, length):
        t = (i - at) / (length - at)
        if random.random() < 0.035 * (1 - t):
            for j in range(min(n(0.002), length - i)):
                out[i + j] += random.uniform(-1, 1) * 0.35 * (1 - t)
    return out


def decrypt():
    """The cascade: blocks of data going past, then the lock letting go."""
    length = n(1.3)
    out = [0.0] * length
    i = 0
    while i < n(0.95):
        block = n(random.uniform(0.012, 0.045))
        freq = random.choice([220, 294, 330, 392, 440, 587, 659])
        for j in range(min(block, length - i)):
            env = min(1.0, j / n(0.001)) * decay(j, block, 3.0)
            out[i + j] += square(j, freq, random.choice([0.2, 0.5])) * 0.18 * env
            out[i + j] += random.uniform(-1, 1) * 0.05 * env
        i += block + n(random.uniform(0.0, 0.02))
    # the sweep up and out
    sweep_at = n(0.85)
    for k in range(length - sweep_at):
        t = k / (length - sweep_at)
        f = 180 * math.pow(14.0, t)
        out[sweep_at + k] += math.sin(2 * math.pi * f * k / RATE) * (1 - t) * 0.5
    return lowpass(out, 9000)


def main():
    out_dir = sys.argv[1] if len(sys.argv) > 1 else "sounds"
    os.makedirs(out_dir, exist_ok=True)
    for name, fn in [
        ("beep", beep),
        ("clack", clack),
        ("buzz", buzz),
        ("degauss", degauss),
        ("snap", snap),
        ("decrypt", decrypt),
    ]:
        write(os.path.join(out_dir, name + ".wav"), fn())


if __name__ == "__main__":
    main()
