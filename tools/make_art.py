"""Draws every picture in art/. Run: python tools/make_art.py   (needs Pillow and numpy)
The art is made by code so that it is original, and easy to recolour later."""
import math, random
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

ART = Path(__file__).resolve().parent.parent / "art"
SS = 3  # drawn three times too big, then shrunk, which gives smooth edges
DARK = "#3b1f0f"


def rgb(h): return np.array([int(h[i:i + 2], 16) for i in (1, 3, 5)], float)


def mix(h, k, to="#000000"):
    return "#%02x%02x%02x" % tuple(int(q) for q in rgb(h) * (1 - k) + rgb(to) * k)


def wood(w, h, base, seed, vertical=True, amount=.2):
    rng, out = np.random.default_rng(seed), np.zeros((h, w))
    for fine, weight in ((7 * SS / 2, .6), (38 * SS / 2, .4)):
        long, short = 2, max(2, int((w if vertical else h) / fine))
        noise = rng.random((long, short) if vertical else (short, long)) * 255
        out += weight * np.asarray(Image.fromarray(noise.astype("uint8")).resize((w, h), Image.BICUBIC), float) / 255
    return Image.fromarray(np.clip(rgb(base) * (1 + (out - .5) * amount * 2)[..., None], 0, 255).astype("uint8"))


def fade(w, h, a, b):
    t = np.linspace(0, 1, h)[:, None, None]
    return Image.fromarray(np.broadcast_to(rgb(a) * (1 - t) + rgb(b) * t, (h, w, 3)).astype("uint8"))


class Pic:
    def __init__(self, w, h, fill=None):
        self.w, self.h = w, h
        self.im = Image.new("RGBA", (w * SS, h * SS), fill or (0, 0, 0, 0))
        self.d = ImageDraw.Draw(self.im)

    def box(self, x, y, w, h, fill, rad, line=None, width=0):
        self.d.rounded_rectangle((x * SS, y * SS, (x + w) * SS - 1, (y + h) * SS - 1), rad * SS, fill, line, int(width * SS))

    def paste(self, x, y, picture, rad):
        mask = Image.new("L", picture.size)
        ImageDraw.Draw(mask).rounded_rectangle((0, 0, picture.width - 1, picture.height - 1), rad * SS, fill=255)
        self.im.paste(picture, (int(x * SS), int(y * SS)), mask)

    def leaf(self, x, y, length, angle, colour):
        ca, sa, half = math.cos(angle), math.sin(angle), length * .27
        at = lambda u, v: ((x + u * ca - v * sa) * SS, (y + u * sa + v * ca) * SS)
        edge = [(length * i / 12, half * math.sin(math.pi * (i / 12) ** .8)) for i in range(13)]
        self.d.polygon([at(u, v) for u, v in edge] + [at(u, -v) for u, v in edge[::-1]], fill=colour)
        self.d.polygon([at(u, v) for u, v in edge], fill=mix(colour, .16))
        self.d.line([at(0, 0), at(length * .92, 0)], fill=mix(colour, .25, "#ffffff"), width=SS)

    def save(self, name):
        self.im.resize((self.w, self.h), Image.LANCZOS).save(ART / name)


def button(name, top, bottom, edge, rad=30, gap=0, size=120):
    """Two pictures: the pressed one has its face lower, so the button really sinks."""
    for suffix, sink in (("", 0), ("_down", 8)):
        p, g = Pic(size, size), gap
        p.box(g, g + sink, size - 2 * g, size - 2 * g - sink, DARK, rad)
        x, y, w = g + 4, g + 4 + sink, size - 2 * g - 8
        p.box(x, y, w, size - g - 4 - y, edge, rad - 4)
        face = size - g - 4 - y - (10 - sink)
        p.paste(x, y, fade(w * SS, face * SS, top, bottom), rad - 4)
        p.box(x + 4, y + 4, w - 8, face - 8, None, rad - 8, mix(top, .5, "#ffffff"), 2.5)
        p.save(f"{name}{suffix}.png")


def board(name, w, h, inner, frame, border, seed, amount):
    p = Pic(w, h)
    p.box(0, 0, w, h, DARK, 40)
    p.paste(3, 3, wood((w - 6) * SS, (h - 6) * SS, frame, seed, False, .3), 37)
    p.box(5, 5, w - 10, h - 10, None, 35, mix(frame, .3, "#ffffff"), 2.5)
    if inner:
        b = border
        p.box(b - 5, b - 5, w - 2 * b + 10, h - 2 * b + 10, "#4a2612", 28)
        p.paste(b, b, wood((w - 2 * b) * SS, (h - 2 * b) * SS, inner, seed + 1, True, amount), 24)
    p.save(name)


def tile(name, colour, size=162):
    p, k = Pic(size, size), size / 108
    p.box(0, 0, size, size, DARK, 18 * k)
    p.box(3 * k, 3 * k, size - 6 * k, size - 6 * k, mix(colour, .42), 15 * k)
    w = int(size - 6 * k)
    p.paste(3 * k, 3 * k, fade(w * SS, int(w - 10 * k) * SS, mix(colour, .35, "#ffffff"), colour), 15 * k)
    p.save(name)


def hole(name, rim, inside, size=162):
    p, k = Pic(size, size), size / 108
    p.box(3 * k, 3 * k, size - 6 * k, size - 6 * k, rim, 17 * k)
    p.box(6 * k, 14 * k, size - 12 * k, size - 20 * k, inside, 14 * k)
    p.save(name)


def tick():
    p = Pic(64, 64)
    p.box(2, 2, 60, 60, DARK, 30)
    p.box(7, 7, 50, 50, "#fff6dd", 25)
    p.d.line([(v[0] * SS, v[1] * SS) for v in ((18, 33), (28, 44), (46, 21))], fill=DARK, width=8 * SS, joint="curve")
    p.save("tick.png")


def speaker():
    for name, on in (("sound_on", True), ("sound_off", False)):
        p = Pic(80, 80)
        at = lambda *points: [(x * SS, y * SS) for x, y in points]
        p.d.polygon(at((10, 30), (24, 30), (42, 13), (42, 67), (24, 50), (10, 50)), fill=DARK)
        if on:
            for r in (14, 27):
                p.d.arc([v * SS for v in (42 - r, 40 - r, 42 + r, 40 + r)], -50, 50, fill=DARK, width=6 * SS)
        else:  # a cross, so on and off differ by shape
            for a, b in (((51, 29), (72, 51)), ((72, 29), (51, 51))):
                p.d.line(at(a, b), fill=DARK, width=7 * SS)
        p.save(name + ".png")


def leaves():
    rng = random.Random(6)
    p = Pic(150, 150)
    greens = ["#5fb53b", "#47a043", "#7cc944", "#2f8a45"]
    for i in range(10):
        p.leaf(75 + rng.randrange(-6, 7), 75 + rng.randrange(-6, 7), rng.randrange(52, 72), i * .628 + rng.random() * .3, greens[i % 4])
    p.save("leaves.png")
    p = Pic(56, 56)
    for i in range(5):  # white, so the game can tint each flower
        a, b = 28 + math.cos(i * 1.257 - 1.57) * 15, 28 + math.sin(i * 1.257 - 1.57) * 15
        p.d.ellipse([v * SS for v in (a - 12, b - 12, a + 12, b + 12)], fill="#ffffff")
    p.d.ellipse([v * SS for v in (20, 20, 36, 36)], fill="#ffcf3f")
    p.save("flower.png")


def jungle(w=1080, h=2400):
    global SS
    keep, SS = SS, 1
    p, rng = Pic(w, h), random.Random(5)
    p.im = fade(w, h, "#1f6b4e", "#0c3a33").convert("RGBA")
    p.d = ImageDraw.Draw(p.im)
    for c in ("#17573f", "#1a5e43", "#134a3a"):
        for _ in range(130):
            p.leaf(rng.randrange(w), rng.randrange(h), rng.randrange(90, 190), rng.random() * 6.3, mix(c, rng.random() * .15))
    # Slightly soft, so the background never competes with the grid.
    p.im.convert("RGB").filter(ImageFilter.GaussianBlur(1.6)).save(ART / "jungle.jpg", quality=88)
    SS = keep


if __name__ == "__main__":
    button("button_gold", "#ffd257", "#f39a1e", "#a8560f")
    button("button_red", "#f0885a", "#cf4f2c", "#7c2814", 24, 4)
    button("key", "#fbe7bf", "#e9c183", "#95602c", 24, 4)
    button("row", "#fffaf0", "#f6e3b8", "#a8743c")
    board("board.png", 700, 700, "#dca566", "#7a431f", 26, 3, .2)
    board("panel.png", 400, 400, "#fbe6b4", "#7a431f", 16, 21, .05)
    board("plank.png", 560, 144, None, "#7a431f", 0, 9, 0)
    tile("tile_wood.png", "#f3c778")
    # File names match the "topic" values in the puzzle files.
    for topic, colour in (("sports", "#8ede6f"), ("entertainment", "#ff9ac6"), ("current_affairs", "#8fcbff"), ("other", "#cfb0ff")):
        tile(f"tile_{topic}.png", colour)
    tick()
    speaker()
    hole("hole.png", "#4f2a14", "#6e4122")
    hole("hole_word.png", "#ffd257", "#c98128")
    leaves()
    jungle()
