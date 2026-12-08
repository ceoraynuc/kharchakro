"""Draws the original Kharcha Kro icon + splash (coin with a K). Run: python3 tool/make_brand.py"""
import os
from PIL import Image, ImageDraw

OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'brand')
os.makedirs(OUT, exist_ok=True)
SS = 4  # supersample


def coin(size, bg=None, scale=1.0):
    S = size * SS
    im = Image.new('RGBA', (S, S), bg or (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    r = S / 2 * scale
    c = S / 2
    # soft metallic coin: concentric fills light -> darker
    steps = 60
    for i in range(steps):
        t = i / steps
        rr = r * (1 - t * 0.02)
        v = int(240 - 40 * t)
        d.ellipse([c - rr, c - rr, c + rr, c + rr], fill=(v, v - 2, v - 5, 255))
    d.ellipse([c - r, c - r, c + r, c + r], fill=(242, 241, 238, 255))
    ring = r * 0.84
    w = max(2, int(r * 0.05))
    d.ellipse([c - ring, c - ring, c + ring, c + ring], outline=(17, 17, 17, 255), width=w)
    k = int(r * 0.2)
    def P(x, y):
        return (c + (x - 0.5) * 2 * r, c + (y - 0.5) * 2 * r)
    d.line([P(0.38, 0.3), P(0.38, 0.7)], fill=(17, 17, 17, 255), width=k)
    d.line([P(0.64, 0.3), P(0.42, 0.5), P(0.65, 0.7)], fill=(17, 17, 17, 255), width=k, joint='curve')
    for pt in [P(0.38, 0.3), P(0.38, 0.7), P(0.64, 0.3), P(0.65, 0.7)]:
        d.ellipse([pt[0] - k / 2, pt[1] - k / 2, pt[0] + k / 2, pt[1] + k / 2], fill=(17, 17, 17, 255))
    return im.resize((size, size), Image.LANCZOS)

# App icon: black square with coin
icon = Image.new('RGBA', (1024, 1024), (0, 0, 0, 255))
icon.alpha_composite(coin(1024, scale=0.72))
icon.convert('RGB').save(os.path.join(OUT, 'icon.png'))
# Adaptive foreground (safe zone ~66%)
fg = coin(1024, scale=0.5)
fg.save(os.path.join(OUT, 'icon_foreground.png'))
# Splash images (transparent, centred logo)
coin(768, scale=0.5).save(os.path.join(OUT, 'splash.png'))
coin(960, scale=0.42).save(os.path.join(OUT, 'splash_android12.png'))
print('ok')
