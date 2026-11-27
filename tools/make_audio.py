#!/usr/bin/env python3
"""Synthesise ALL audio for Boba King from scratch (no samples, no loops from
elsewhere): start music loop + SFX. Output WAV into assets/audio/, converted
to OGG by the build step in this script via ffmpeg if present."""
import math, os, random, struct, subprocess, wave

SR = 44100
OUT = os.path.expanduser("~/workspace/boba-king/assets/audio")
os.makedirs(OUT, exist_ok=True)
random.seed(42)

def save(name, samples):
    path = os.path.join(OUT, name + ".wav")
    with wave.open(path, "w") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        frames = b"".join(struct.pack("<h", max(-32767, min(32767, int(s * 30000)))) for s in samples)
        w.writeframes(frames)
    ogg = os.path.join(OUT, name + ".ogg")
    try:
        subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", path, "-c:a", "libvorbis", "-q:a", "5", ogg], check=True)
        os.remove(path)
        print("ogg", name)
    except Exception as e:
        print("kept wav (ffmpeg failed):", name, e)

def env_decay(t, dur, curve=3.0):
    return math.exp(-curve * t / dur) if t < dur else 0.0

def tone(freq, dur, kind="sine", vol=0.5, slide=0.0):
    n = int(SR * dur); out = []
    for i in range(n):
        t = i / SR
        f = freq + slide * (t / dur)
        ph = 2 * math.pi * f * t
        if kind == "sine": v = math.sin(ph)
        elif kind == "square": v = 0.6 if math.sin(ph) >= 0 else -0.6
        elif kind == "tri": v = 2 * abs(2 * (f * t - math.floor(f * t + 0.5))) - 1
        elif kind == "saw": v = 2 * (f * t - math.floor(f * t + 0.5))
        else: v = math.sin(ph)
        out.append(v * vol * env_decay(t, dur))
    return out

def mix_into(buf, samples, start):
    s0 = int(start * SR)
    for i, v in enumerate(samples):
        if 0 <= s0 + i < len(buf):
            buf[s0 + i] += v

def noise(dur, vol=0.4, hp=False):
    n = int(SR * dur); out = []; prev = 0.0
    for i in range(n):
        t = i / SR; w = random.uniform(-1, 1)
        v = (w - prev) if hp else w
        prev = w
        out.append(v * vol * env_decay(t, dur, 2.0))
    return out

# ---------- MUSIC: 16s loop, 132 BPM ----------
BPM = 132; BEAT = 60.0 / BPM; BAR = BEAT * 4; LOOP = BAR * 4  # 4 bars
buf = [0.0] * int(SR * LOOP)
# chord roots: C, F, G, F (Hz)
roots = [130.81, 174.61, 196.00, 174.61]
penta = [523.25, 587.33, 659.25, 783.99, 880.00, 1046.50]  # C D E G A C
melody = [0, 2, 4, 2,  1, 3, 4, 3,  2, 4, 5, 4,  3, 2, 1, 0]
for bar in range(4):
    base = bar * BAR
    root = roots[bar]
    for b in range(4):  # bass on each beat (chiptune tri)
        mix_into(buf, tone(root / 2, BEAT * 0.9, "tri", 0.35), base + b * BEAT)
        # kick
        kick = [math.sin(2 * math.pi * (120 - 60 * (i / SR) / 0.12) * (i / SR)) * 0.7 * env_decay(i / SR, 0.12) for i in range(int(SR * 0.12))]
        mix_into(buf, kick, base + b * BEAT)
        # shaker on off-beats
        mix_into(buf, noise(0.06, 0.10, hp=True), base + b * BEAT + BEAT / 2)
    for s in range(8):  # marimba plucks, 8ths
        note = penta[melody[bar * 4 + s // 2] if s % 2 == 0 else melody[bar * 4 + (s // 2)]]
        pluck = tone(note, 0.22, "sine", 0.30)
        harm = tone(note * 2, 0.12, "sine", 0.10)
        mix_into(buf, pluck, base + s * BEAT / 2)
        mix_into(buf, harm, base + s * BEAT / 2)
# normalise gently
peak = max(abs(v) for v in buf) or 1.0
buf = [v / peak * 0.85 for v in buf]
save("music_start", buf)

# ---------- SFX ----------
save("sfx_jump", tone(300, 0.18, "square", 0.30, slide=500))
save("sfx_banana", [a + b for a, b in zip(tone(1318, 0.10, "sine", 0.35) + [0.0] * 2000, [0.0] * 2000 + tone(1760, 0.16, "sine", 0.35))])
save("sfx_smash", [a + b for a, b in zip(noise(0.25, 0.6), tone(90, 0.25, "sine", 0.6))])
save("sfx_hurt", tone(500, 0.30, "saw", 0.30, slide=-350))
save("sfx_blip", tone(880, 0.07, "square", 0.25))
save("sfx_stinger", [a + b for a, b in zip(tone(98, 0.5, "saw", 0.4), tone(147, 0.5, "saw", 0.3))])
roar = []
for i in range(int(SR * 0.7)):
    t = i / SR
    f = 75 + 18 * math.sin(2 * math.pi * 22 * t)
    roar.append((math.sin(2 * math.pi * f * t) * 0.6 + random.uniform(-0.15, 0.15)) * min(1.0, t * 8) * env_decay(t, 0.7, 1.2))
save("sfx_roar", roar)
jingle = [0.0] * int(SR * 0.9)
for i, f in enumerate([523.25, 659.25, 783.99, 1046.50, 1318.50]):
    mix_into(jingle, tone(f, 0.35, "tri", 0.35), i * 0.11)
save("sfx_clear", jingle)
# v0.6.0: chest-beat thump — a short low sine burst with a falling pitch,
# played on each procedural chest pound.
thump = []
for i in range(int(SR * 0.16)):
    t = i / SR
    f = 82.0 - 26.0 * (t / 0.16)
    thump.append(math.sin(2 * math.pi * f * t) * 0.75 * env_decay(t, 0.16, 2.2))
save("sfx_thump", thump)
print("audio done")
