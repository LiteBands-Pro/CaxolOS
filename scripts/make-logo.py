#!/usr/bin/env python3
"""Build the CaxolOS logo SVGs/PNGs from assets/logo/caxolos-source.png (white mark, transparent background).
Needs: pip install potracer pillow numpy; rsvg-convert (librsvg). Outputs are committed; re-run only if the logo changes.
  assets/logo/caxolos-logo.svg  full 1024 canvas      assets/logo/caxolos.svg / caxolos-dark.svg  tight crop
  hicolor app icons (white mark on a navy rounded tile, so it stays visible on any theme)
  plymouth logo.png (transparent white mark, 256 px)"""
import pathlib, subprocess
import numpy as np
from PIL import Image
import potrace

ROOT = pathlib.Path(__file__).resolve().parent.parent
WHITE, NAVY = "#ffffff", "#0f172a"
SIZES = (16, 22, 24, 32, 48, 64, 128, 256, 512)

src = Image.open(ROOT / "assets/logo/caxolos-source.png").convert("RGBA")
alpha = np.array(src)[..., 3] > 127
bm = potrace.Bitmap(~alpha)   # potracer traces the False (dark) pixels
plist = bm.trace(turdsize=20, turnpolicy=potrace.POTRACE_TURNPOLICY_MINORITY, alphamax=1.0, opticurve=True, opttolerance=0.2)

def path_d():
    parts = []
    for c in plist:
        s = c.start_point
        parts.append(f"M{s.x:.2f},{s.y:.2f}")
        for seg in c.segments:
            if seg.is_corner:
                parts.append(f"L{seg.c.x:.2f},{seg.c.y:.2f}L{seg.end_point.x:.2f},{seg.end_point.y:.2f}")
            else:
                parts.append(f"C{seg.c1.x:.2f},{seg.c1.y:.2f} {seg.c2.x:.2f},{seg.c2.y:.2f} {seg.end_point.x:.2f},{seg.end_point.y:.2f}")
        parts.append("Z")
    return "".join(parts)

D = path_d()
ys, xs = np.nonzero(alpha)
x0, x1, y0, y1 = xs.min(), xs.max(), ys.min(), ys.max()
side = max(x1 - x0, y1 - y0) * 1.12
cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
tight = f"{cx - side/2:.1f} {cy - side/2:.1f} {side:.1f} {side:.1f}"

def svg(viewbox, fill=WHITE, tile=False):
    bg = f'  <rect x="{cx-side/2:.1f}" y="{cy-side/2:.1f}" width="{side:.1f}" height="{side:.1f}" rx="{side*0.22:.1f}" fill="{NAVY}"/>\n' if tile else ""
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{viewbox}">\n  <title>CaxolOS</title>\n{bg}'
            f'  <path fill="{fill}" fill-rule="evenodd" d="{D}"/>\n</svg>\n')

logo = ROOT / "assets/logo"
(logo / "caxolos-logo.svg").write_text(svg("0 0 1024 1024"))
(logo / "caxolos.svg").write_text(svg(tight))
(logo / "caxolos-dark.svg").write_text(svg(tight))      # the mark is white: same file for dark surfaces
tile = svg(tight, tile=True)
tmp_tile = logo / ".tile.svg"; tmp_tile.write_text(tile)

hicolor = ROOT / "overlay/usr/share/icons/hicolor"
(hicolor / "scalable/apps").mkdir(parents=True, exist_ok=True)
(hicolor / "scalable/apps/caxolos.svg").write_text(tile)
for s in SIZES:
    out = hicolor / f"{s}x{s}/apps/caxolos.png"; out.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(["rsvg-convert", "-w", str(s), "-h", str(s), "-o", str(out), str(tmp_tile)], check=True)
tmp_tile.unlink()

theme = ROOT / "overlay/usr/share/plymouth/themes/caxolos"; theme.mkdir(parents=True, exist_ok=True)
subprocess.run(["rsvg-convert", "-w", "256", "-h", "256", "-o", str(theme / "logo.png"), str(logo / "caxolos-dark.svg")], check=True)

# Splash for Plasma look-and-feel + Calamares branding
shutil = __import__("shutil")
shutil.copy(logo / "caxolos-dark.svg", ROOT / "overlay/usr/share/plasma/look-and-feel/org.caxolos.desktop/contents/splash/images/caxolos.svg")
cal = ROOT / "live/usr/share/calamares/branding/caxolos"
for name, px in (("logo.png", 256), ("icon.png", 128)):
    subprocess.run(["rsvg-convert", "-w", str(px), "-h", str(px), "-o", str(cal / name), str(logo / "caxolos-dark.svg")], check=True)
print("logo outputs written;", len(plist), "traced curves")
