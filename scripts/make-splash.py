#!/usr/bin/env python3
"""Boot/login splash assets: wordmark + spinner dot (PNG, so no font is needed in the initramfs).
Needs pillow and the Inter font (any bold sans works: set FONT)."""
import os, pathlib
from PIL import Image, ImageDraw, ImageFont
ROOT = pathlib.Path(__file__).resolve().parent.parent
FONT = os.environ.get("FONT", "/usr/share/fonts/opentype/inter/Inter-SemiBold.otf")
TEXT = (226, 232, 240)   # #e2e8f0
out = ROOT / "overlay/usr/share/plymouth/themes/caxolos"

# wordmark, letter-spaced, rendered at 2x then downsampled for clean edges
f = ImageFont.truetype(FONT, 76)
word, track = "CaxolOS", 10
w = sum(f.getlength(c) for c in word) + track * (len(word) - 1)
img = Image.new("RGBA", (int(w) + 8, 110), (0, 0, 0, 0)); d = ImageDraw.Draw(img); x = 4
for c in word:
    d.text((x, 4), c, font=f, fill=TEXT + (255,)); x += f.getlength(c) + track
img = img.crop(img.getbbox()); img = img.resize((img.width // 2, img.height // 2), Image.LANCZOS)
img.save(out / "wordmark.png", optimize=True)
# Windows-11-style progress ring: one smooth arc that grows to ~270 deg and shrinks while the ring turns.
import math
N, SZ, SS, STROKE = 90, 48, 4, 4          # frames per loop (1.8 s at 50 Hz), px, supersampling, stroke px
def S(x): x = min(1.0, max(0.0, x)); return x * x * (3 - 2 * x)
def frame(k):
    u = k / N
    head = 360 * S(u / 0.6); tail = 360 * S((u - 0.4) / 0.6)
    head = max(head, tail + 24)                       # never vanish completely
    base = 360 * u - 90                               # start at 12 o'clock, clockwise
    a0, a1 = tail + base, head + base
    big = SZ * SS; c = big / 2; ro = c - SS; r = ro - STROKE * SS / 2   # ro: outer radius, r: stroke centre line
    im = Image.new("RGBA", (big, big), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.arc((c - ro, c - ro, c + ro, c + ro), a0, a1, fill=(255, 255, 255, 255), width=STROKE * SS)
    for a in (a0, a1):                                # round caps
        x, y = c + r * math.cos(math.radians(a)), c + r * math.sin(math.radians(a)); h = STROKE * SS / 2
        d.ellipse((x - h, y - h, x + h, y + h), fill=(255, 255, 255, 255))
    return im.resize((SZ, SZ), Image.LANCZOS)
import shutil
for f in out.glob("spin-*.png"): f.unlink()
frames = [frame(k) for k in range(N)]
for k, im in enumerate(frames): im.save(out / f"spin-{k}.png", optimize=True)
splash = ROOT / "overlay/usr/share/plasma/look-and-feel/org.caxolos.desktop/contents/splash/images"
sheet = Image.new("RGBA", (SZ * N, SZ))
for k, im in enumerate(frames): sheet.paste(im, (k * SZ, 0))
sheet.save(splash / "spinner-sheet.png", optimize=True)
shutil.copy(out / "wordmark.png", splash / "wordmark.png")
print("wordmark", img.size, "spinner frames", N)
