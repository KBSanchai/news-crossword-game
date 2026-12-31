"""Makes every sound in sounds/. Run: python tools/make_sounds.py   (needs numpy)
All are built from sine waves and noise, so nothing is borrowed from anyone."""
import wave
from pathlib import Path
import numpy as np

OUT = Path(__file__).resolve().parent.parent / "sounds"
RATE = 32000
rng = np.random.default_rng(7)


def t(seconds): return np.arange(int(seconds * RATE)) / RATE


def knock(freq, seconds=.07, noise=.25):
    """Wood being tapped: a short falling tone with a little rattle."""
    x = t(seconds)
    tone = np.sin(2 * np.pi * freq * (x - x ** 2 * 2)) + .4 * np.sin(2 * np.pi * freq * 2.7 * x)
    return tone * np.exp(-x * 60) + noise * rng.normal(size=x.size) * np.exp(-x * 220)


def marimba(freq, seconds=.35):
    x = t(seconds)
    return np.sin(2 * np.pi * freq * x) * np.exp(-x * 11) + .3 * np.sin(2 * np.pi * freq * 4 * x) * np.exp(-x * 30)


def sequence(parts):
    """parts: (start in seconds, sound)."""
    out = np.zeros(max(int(s * RATE) + p.size for s, p in parts))
    for start, part in parts:
        i = int(start * RATE)
        out[i:i + part.size] += part
    return out


def rustle(seconds=.22):
    x = t(seconds)
    noise = rng.normal(size=x.size)
    bright = noise - np.convolve(noise, np.ones(9) / 9, "same")
    return bright * np.sin(np.pi * x / seconds) ** 2 * (.6 + .4 * np.sin(2 * np.pi * 23 * x))


def save(name, sound, loud):
    # Tiny fades: a sound that starts or stops suddenly makes a click.
    fade = int(.002 * RATE)
    sound[:fade] *= np.linspace(0, 1, fade)
    sound[-fade * 4:] *= np.linspace(1, 0, fade * 4)
    data = (sound / np.abs(sound).max() * loud * 32767).astype("<i2")
    with wave.open(str(OUT / f"{name}.wav"), "wb") as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(RATE)
        f.writeframes(data.tobytes())


C, E, G, HIGH_C, HIGH_E = 523.25, 659.25, 783.99, 1046.5, 1318.5
save("tap", knock(520, .05, .1), .22)
save("letter", knock(760), .38)
save("delete", knock(430), .34)
save("button", knock(300, .09, .15), .42)
save("wrong", sequence([(0, knock(210, .12, .05)), (.11, knock(170, .14, .05))]), .42)
save("solved", sequence([(0, marimba(C)), (.07, marimba(E)), (.14, marimba(G)), (.21, marimba(HIGH_C, .4))]), .5)
save("hint", sequence([(0, marimba(HIGH_C, .3)), (.08, marimba(HIGH_E, .4))]), .4)
save("rustle", rustle(), .25)
save("finish", sequence([(0, marimba(C)), (.1, marimba(E)), (.2, marimba(G)), (.3, marimba(HIGH_C)),
                         (.48, marimba(G)), (.6, marimba(HIGH_C, .7)), (.6, marimba(HIGH_E, .7)), (.6, marimba(C, .7))]), .55)
