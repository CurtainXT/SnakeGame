#!/usr/bin/env python3
"""Procedurally generate every sound in the game (no third-party assets).

Outputs 16-bit / 44.1 kHz / mono WAV files into assets/audio/:
  eat.wav    short two-note blip when eating
  die.wav    descending sweep when the snake dies
  click.wav  UI tick
  start.wav  rising arpeggio when a round starts
  bgm.wav    16 s chiptune loop (A minor, 120 BPM, length = whole bars)

Usage:  python tools/generate_audio.py
"""
import math
import os
import struct
import wave

SR = 44100
OUT_DIR = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "audio")


# ---------------------------------------------------------------- synthesis
def osc(kind, phase):
    phase %= 1.0
    if kind == "square":
        return 1.0 if phase < 0.5 else -1.0
    if kind == "pulse":
        return 1.0 if phase < 0.25 else -1.0
    if kind == "saw":
        return 2.0 * phase - 1.0
    if kind == "tri":
        return 4.0 * abs(phase - 0.5) - 1.0
    return math.sin(2.0 * math.pi * phase)


def tone(kind, freq, dur, amp=0.3, decay=6.0, attack=0.004, sweep=None):
    """One note. sweep=(f0,f1) makes the pitch glide exponentially."""
    n = max(1, int(SR * dur))
    out = []
    phase = 0.0
    for i in range(n):
        t = i / SR
        f = freq if sweep is None else sweep[0] * (sweep[1] / sweep[0]) ** (t / dur)
        phase += f / SR
        a = min(1.0, t / attack) if attack > 0 else 1.0
        e = math.exp(-decay * t) if decay > 0 else 1.0
        out.append(osc(kind, phase) * amp * e * a)
    return out


def noise(dur, amp=0.2, decay=60.0, seed=1):
    n = max(1, int(SR * dur))
    out = []
    x = seed
    for i in range(n):
        x = (1103515245 * x + 12345) & 0x7FFFFFFF
        r = (x / 0x3FFFFFFF) - 1.0
        out.append(r * amp * math.exp(-decay * (i / SR)))
    return out


def kick(dur=0.13, amp=0.45):
    n = max(1, int(SR * dur))
    out = []
    phase = 0.0
    for i in range(n):
        t = i / SR
        f = 45.0 + 115.0 * math.exp(-22.0 * t)
        phase += f / SR
        out.append(math.sin(2.0 * math.pi * phase) * amp * math.exp(-9.0 * t))
    return out


def mix(buf, samples, offset):
    need = offset + len(samples)
    if len(buf) < need:
        buf.extend([0.0] * (need - len(buf)))
    for i, v in enumerate(samples):
        buf[offset + i] += v


def write_wav(name, buf, peak=0.88):
    top = max(1e-9, max(abs(v) for v in buf))
    gain = peak / top if top > peak else 1.0
    frames = bytearray()
    for v in buf:
        s = int(max(-1.0, min(1.0, v * gain)) * 32767)
        frames += struct.pack("<h", s)
    path = os.path.join(OUT_DIR, name)
    with wave.open(path, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(bytes(frames))
    print("wrote %-10s %6.2f s  %8d bytes" % (name, len(buf) / SR, os.path.getsize(path)))


# ---------------------------------------------------------------- one-shots
def build_eat():
    buf = []
    mix(buf, tone("square", 880.0, 0.075, amp=0.30, decay=9.0), 0)
    mix(buf, tone("square", 1320.0, 0.085, amp=0.28, decay=9.0), int(SR * 0.065))
    return buf


def build_die():
    buf = []
    mix(buf, noise(0.06, amp=0.25, decay=45.0, seed=7), 0)
    mix(buf, tone("saw", 0.0, 0.55, amp=0.32, decay=2.6, sweep=(440.0, 65.0)), 0)
    mix(buf, tone("pulse", 0.0, 0.55, amp=0.12, decay=3.4, sweep=(220.0, 55.0)), int(SR * 0.02))
    return buf


def build_click():
    return tone("pulse", 1600.0, 0.045, amp=0.22, decay=55.0)


def build_start():
    buf = []
    for i, f in enumerate((440.0, 554.37, 659.25, 880.0)):
        mix(buf, tone("square", f, 0.11, amp=0.22, decay=7.0), int(SR * 0.085 * i))
    return buf


# ---------------------------------------------------------------- music
def build_bgm():
    bpm = 120.0
    beat = 60.0 / bpm          # 0.5 s
    bar = beat * 4             # 2.0 s
    bars = 8                   # 16 s loop
    total = int(SR * bar * bars)
    buf = [0.0] * total

    # Am - F - C - G, one bar each, twice
    chords = [
        (110.00, [220.00, 261.63, 329.63, 440.00]),   # Am  A2 | A3 C4 E4 A4
        (87.31, [174.61, 220.00, 261.63, 349.23]),    # F   F2 | F3 A3 C4 F4
        (130.81, [261.63, 329.63, 392.00, 523.25]),   # C   C3 | C4 E4 G4 C5
        (98.00, [196.00, 246.94, 293.66, 392.00]),    # G   G2 | G3 B3 D4 G4
    ]

    for b in range(bars):
        root, arp = chords[b % 4]
        base = int(SR * bar * b)
        # bass: quarter notes, pulse wave one octave down
        for k in range(4):
            off = base + int(SR * beat * k)
            mix(buf, tone("pulse", root, beat * 0.85, amp=0.16, decay=3.0), off)
        # lead arpeggio: eighth notes, triangle
        for k in range(8):
            f = arp[k % 4] * (2.0 if k >= 4 and k % 4 == 0 else 1.0)
            off = base + int(SR * beat * 0.5 * k)
            mix(buf, tone("tri", f, beat * 0.46, amp=0.115, decay=5.0), off)
        # drums
        for k in (0, 2):
            mix(buf, kick(), base + int(SR * beat * k))
        for k in range(8):
            mix(buf, noise(0.02, amp=0.055, decay=110.0, seed=3 + k), base + int(SR * beat * 0.5 * k))

    # 尾部 20 ms 交叉淡化，保证 loop 接缝无爆音
    fade = int(SR * 0.02)
    for i in range(fade):
        g = i / fade
        buf[i] *= g
        buf[-1 - i] *= g
    return buf


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    write_wav("eat.wav", build_eat())
    write_wav("die.wav", build_die())
    write_wav("click.wav", build_click())
    write_wav("start.wav", build_start())
    write_wav("bgm.wav", build_bgm(), peak=0.72)


if __name__ == "__main__":
    main()
