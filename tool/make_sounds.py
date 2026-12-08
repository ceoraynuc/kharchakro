"""Generates Kharcha Kro's original UI sounds (synthesised, public domain / CC0).

Run: python3 tool/make_sounds.py  -> writes assets/sounds/*.wav
"""
import wave, struct, math, os
import numpy as np

SR = 44100
OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'sounds')


def env(n, attack=0.004, decay=8.0):
    t = np.arange(n) / SR
    a = np.clip(t / attack, 0, 1)
    return a * np.exp(-t * decay)


def tone(freq, dur, decay=8.0, harm=(1.0, 0.3, 0.1), vol=0.5):
    n = int(SR * dur)
    t = np.arange(n) / SR
    sig = sum(h * np.sin(2 * math.pi * freq * (i + 1) * t) for i, h in enumerate(harm))
    return vol * sig * env(n, decay=decay) / sum(harm)


def write(name, sig):
    sig = np.clip(sig, -1, 1)
    data = (sig * 32767).astype('<i2').tobytes()
    with wave.open(os.path.join(OUT, name), 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(data)


def seq(*parts):
    total = max(int(SR * off) + len(s) for off, s in parts)
    out = np.zeros(total)
    for off, s in parts:
        i = int(SR * off); out[i:i + len(s)] += s
    return out

os.makedirs(OUT, exist_ok=True)
# soft click: short filtered noise + high blip
n = int(SR * 0.04)
noise = np.random.default_rng(7).normal(0, 1, n) * env(n, 0.001, 120)
write('tap.wav', 0.25 * noise + tone(1800, 0.04, 90, (1,), 0.25))
write('key.wav', tone(1250, 0.06, 60, (1, 0.2), 0.35))
# success: rising major arpeggio
write('success.wav', seq((0, tone(659.25, 0.35, 7)), (0.08, tone(830.6, 0.35, 7)), (0.16, tone(987.8, 0.6, 5)), (0.16, tone(1318.5, 0.6, 6, (1,), 0.2))))
# reminder: two gentle bells
write('reminder.wav', seq((0, tone(880, 0.6, 5, (1, 0.5, 0.25))), (0.22, tone(1174.7, 0.8, 4, (1, 0.5, 0.25)))))
# error: low double bump
write('error.wav', seq((0, tone(220, 0.15, 25)), (0.12, tone(196, 0.2, 20))))
print('ok')
