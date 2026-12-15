"""Draws the Kharcha Kro mark: an original hand-scribbled coin with two
arrows inside (money going out, money coming back). No letters.

Run: python3 tool/make_brand.py  -> assets/brand/*.png
"""
import math
import os
import random

from PIL import Image, ImageDraw

OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'brand')
os.makedirs(OUT, exist_ok=True)

INK = (243, 238, 226, 255)   # warm off-white "chalk"
BG = (10, 10, 11, 255)
SS = 4                        # supersampling


def wobble(points, amp, seed, freq=3.0):
    """Offsets a polyline with smooth, low-frequency noise (a hand's wobble)."""
    rnd = random.Random(seed)
    phases = [rnd.uniform(0, 2 * math.pi) for _ in range(4)]
    n = len(points)
    out = []
    for i, (x, y) in enumerate(points):
        t = i / max(1, n - 1)
        dx = amp * (math.sin(2 * math.pi * freq * t + phases[0]) * 0.6 + math.sin(2 * math.pi * freq * 2.3 * t + phases[1]) * 0.4)
        dy = amp * (math.sin(2 * math.pi * freq * t + phases[2]) * 0.6 + math.sin(2 * math.pi * freq * 1.7 * t + phases[3]) * 0.4)
        out.append((x + dx, y + dy))
    return out


def stroke(draw, pts, width, color=INK, taper=True):
    """Pen stroke with round joins; tapers at both ends like a real marker."""
    n = len(pts)
    for i in range(n - 1):
        t = i / max(1, n - 2)
        w = width * (0.55 + 0.45 * math.sin(math.pi * t)) if taper else width
        (x0, y0), (x1, y1) = pts[i], pts[i + 1]
        draw.line([(x0, y0), (x1, y1)], fill=color, width=max(1, int(w)))
        r = w / 2
        draw.ellipse([x1 - r, y1 - r, x1 + r, y1 + r], fill=color)


def line_pts(a, b, n=60):
    return [(a[0] + (b[0] - a[0]) * i / n, a[1] + (b[1] - a[1]) * i / n) for i in range(n + 1)]


def draw_mark(size, scale=1.0, bg=None):
    S = size * SS
    im = Image.new('RGBA', (S, S), bg or (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    c = S / 2
    R = S * 0.34 * scale
    W = S * 0.045 * scale

    # 1) the coin: a loose loop drawn twice, overshooting where it closes
    for k, (start, end, rf, seed, wf) in enumerate([
        (-0.35, 2 * math.pi + 0.55, 1.00, 11, 1.0),
        (0.4, 2 * math.pi + 0.15, 0.93, 23, 0.62),
    ]):
        pts = []
        steps = 260
        for i in range(steps + 1):
            a = start + (end - start) * i / steps
            r = R * rf * (1 + 0.035 * math.sin(3 * a + k) + 0.02 * math.sin(7 * a))
            pts.append((c + r * math.cos(a - math.pi / 2), c + r * math.sin(a - math.pi / 2)))
        stroke(d, wobble(pts, S * 0.006 * scale, seed), W * wf)

    # 2) two arrows: out (up-right) and back (down-left), slightly offset
    off = R * 0.2
    L = R * 0.52
    ux, uy = math.cos(-math.pi / 4), math.sin(-math.pi / 4)   # up-right
    nx, ny = -uy, ux                                           # normal

    def arrow(cx, cy, dirx, diry, seed):
        a = (cx - dirx * L, cy - diry * L)
        b = (cx + dirx * L, cy + diry * L)
        stroke(d, wobble(line_pts(a, b), S * 0.004 * scale, seed, 1.5), W * 1.15)
        head = L * 0.48
        for sgn, s2 in ((1, seed + 1), (-1, seed + 2)):
            ang = math.atan2(diry, dirx) + math.pi + sgn * 0.62
            tip = (b[0] + head * math.cos(ang), b[1] + head * math.sin(ang))
            stroke(d, wobble(line_pts(b, tip, 30), S * 0.003 * scale, s2, 1.0), W * 1.05)

    arrow(c + nx * off, c + ny * off, ux, uy, 41)        # money going out
    arrow(c - nx * off, c - ny * off, -ux, -uy, 57)      # money coming back

    # 3) a quick "shine": three short rays flicked off the coin's top-right
    for j, deg in enumerate([-62, -45, -28]):
        ang = math.radians(deg)
        p0 = (c + math.cos(ang) * R * 1.14, c + math.sin(ang) * R * 1.14)
        p1 = (c + math.cos(ang) * R * (1.36 if j == 1 else 1.29), c + math.sin(ang) * R * (1.36 if j == 1 else 1.29))
        stroke(d, line_pts(p0, p1, 14), W * 0.55, taper=False)

    return im.resize((size, size), Image.LANCZOS)


if __name__ == '__main__':
    # App icon (opaque, black)
    icon = Image.new('RGBA', (1024, 1024), BG)
    icon.alpha_composite(draw_mark(1024, scale=1.0))
    icon.convert('RGB').save(os.path.join(OUT, 'icon.png'))
    # Android adaptive foreground (inside the 66% safe zone)
    draw_mark(1024, scale=0.68).save(os.path.join(OUT, 'icon_foreground.png'))
    # In-app mark (transparent) + splash images
    draw_mark(512, scale=1.18).save(os.path.join(OUT, 'mark.png'))
    draw_mark(768, scale=0.72).save(os.path.join(OUT, 'splash.png'))
    draw_mark(960, scale=0.6).save(os.path.join(OUT, 'splash_android12.png'))
    print('ok')
