#!/usr/bin/env python3
"""Tasks 14-16: generate the colour scheme, Konsole scheme and wallpapers from one palette.
Needs rsvg-convert. Outputs are committed; re-run only when the palette changes."""
import pathlib, subprocess

ROOT = pathlib.Path(__file__).resolve().parent.parent
OV = ROOT / "overlay"

P = dict(win="#0f172a", view="#0b1120", btn="#1e293b", tip="#1e293b",
         text="#e2e8f0", dim="#94a3b8", accent="#38bdf8", hover="#7dd3fc",
         neg="#f87171", neu="#fbbf24", pos="#4ade80", vis="#c084fc")

def rgb(h):  return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))
def kde(h):  return "%d,%d,%d" % rgb(h)
def mix(a, b, t): return "#%02x%02x%02x" % tuple(round(x + (y - x) * t) for x, y in zip(rgb(a), rgb(b)))

def section(name, bg, alt, fg, **over):
    d = dict(BackgroundAlternate=alt, BackgroundNormal=bg, DecorationFocus=P["accent"],
             DecorationHover=P["hover"], ForegroundActive=P["accent"], ForegroundInactive=P["dim"],
             ForegroundLink=P["accent"], ForegroundNegative=P["neg"], ForegroundNeutral=P["neu"],
             ForegroundNormal=fg, ForegroundPositive=P["pos"], ForegroundVisited=P["vis"])
    d.update(over)
    return "[%s]\n" % name + "".join("%s=%s\n" % (k, kde(v)) for k, v in sorted(d.items())) + "\n"

SEL = dict(ForegroundActive=P["win"], ForegroundInactive="#1e293b", ForegroundLink=P["win"],
           ForegroundNegative="#7f1d1d", ForegroundNeutral="#78350f", ForegroundPositive="#14532d",
           ForegroundVisited="#3b0764", DecorationHover=P["hover"])
colors = (
    section("Colors:Window", P["win"], "#131c31", P["text"]) +
    section("Colors:View", P["view"], P["win"], P["text"]) +
    section("Colors:Button", P["btn"], "#273449", P["text"]) +
    section("Colors:Selection", P["accent"], "#2fa8e6", P["win"], **SEL) +
    section("Colors:Tooltip", P["tip"], P["win"], P["text"]) +
    section("Colors:Complementary", P["win"], "#131c31", P["text"]) +
    section("Colors:Header", P["win"], "#131c31", P["text"]) +
    section("Colors:Header][Inactive", P["win"], "#131c31", P["dim"]) +
    "[ColorEffects:Disabled]\nChangeSelectionColor=false\nColor=56,56,56\nColorAmount=0\nColorEffect=0\n"
    "ContrastAmount=0.65\nContrastEffect=1\nIntensityAmount=0.1\nIntensityEffect=2\n\n"
    "[ColorEffects:Inactive]\nChangeSelectionColor=true\nColor=112,111,110\nColorAmount=0.025\nColorEffect=2\n"
    "ContrastAmount=0.1\nContrastEffect=2\nEnable=false\nIntensityAmount=0\nIntensityEffect=0\n\n"
    "[General]\nColorScheme=CaxolOS\nName=CaxolOS\nshadeSortColumn=true\n\n[KDE]\ncontrast=4\n\n"
    "[WM]\nactiveBackground=%s\nactiveBlend=%s\nactiveForeground=%s\n"
    "inactiveBackground=%s\ninactiveBlend=%s\ninactiveForeground=%s\n" %
    (kde(P["win"]), kde(P["text"]), kde(P["text"]), kde(P["win"]), kde(P["dim"]), kde(P["dim"])))
out = OV / "usr/share/color-schemes"; out.mkdir(parents=True, exist_ok=True)
(out / "CaxolOS.colors").write_text(colors)

# ---- Konsole colour scheme (flat: opacity 1, no wallpaper) ----
norm = ["#1e293b", "#f87171", "#4ade80", "#fbbf24", "#38bdf8", "#c084fc", "#22d3ee", "#e2e8f0"]
bright = ["#475569", "#fca5a5", "#86efac", "#fde68a", "#7dd3fc", "#d8b4fe", "#67e8f9", "#f8fafc"]
k = "[Background]\nColor=%s\n\n[BackgroundFaint]\nColor=%s\n\n[BackgroundIntense]\nColor=%s\n\n" % (
    kde(P["win"]), kde(P["win"]), kde(P["win"]))
k += "[Foreground]\nColor=%s\n\n[ForegroundFaint]\nColor=%s\n\n[ForegroundIntense]\nColor=%s\n\n" % (
    kde(P["text"]), kde(mix(P["text"], P["win"], .4)), kde("#f8fafc"))
for i in range(8):
    k += "[Color%d]\nColor=%s\n\n[Color%dFaint]\nColor=%s\n\n[Color%dIntense]\nColor=%s\n\n" % (
        i, kde(norm[i]), i, kde(mix(norm[i], P["win"], .4)), i, kde(bright[i]))
k += "[General]\nAnchor=0.5,0.5\nBlur=false\nColorRandomization=false\nDescription=CaxolOS\nOpacity=1\nWallpaper=\n"
out = OV / "usr/share/konsole"; out.mkdir(parents=True, exist_ok=True)
(out / "CaxolOS.colorscheme").write_text(k)

# ---- wallpaper: flat #0f172a, logo in the raised surface colour #1e293b, no gradient ----
src = (ROOT / "assets/logo/caxolos-dark.svg").read_text().replace("#ffffff", P["btn"])
tmp = ROOT / "assets/logo/.wall.svg"; tmp.write_text(src)
wp = OV / "usr/share/wallpapers/CaxolOS/contents/images"; wp.mkdir(parents=True, exist_ok=True)
for w, h in ((1920, 1080), (2560, 1440), (3840, 2160)):
    logo = round(h * 0.24)
    subprocess.run(["rsvg-convert", "-w", str(logo), "-h", str(logo), "-o", "/tmp/_logo.png", str(tmp)], check=True)
    from PIL import Image
    im = Image.new("RGB", (w, h), rgb(P["win"])); lg = Image.open("/tmp/_logo.png").convert("RGBA")
    im.paste(lg, ((w - logo) // 2, (h - logo) // 2), lg)
    im.save(wp / f"{w}x{h}.png", optimize=True)
tmp.unlink()
(OV / "usr/share/wallpapers/CaxolOS/metadata.json").write_text(
    '{\n  "KPackageStructure": "Wallpaper/Images",\n  "KPlugin": {\n    "Authors": [{"Name": "CaxolOS"}],\n'
    '    "Id": "CaxolOS",\n    "Name": "CaxolOS"\n  }\n}\n')
