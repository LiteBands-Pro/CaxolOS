#!/usr/bin/env python3
"""Task 17: build the thin CaxolOS-Dark icon theme (folders recoloured to #38bdf8).

Usage: make-icons.py [PAPIRUS_SRC] [OUT]
  PAPIRUS_SRC  dir holding Papirus-Dark/ and Papirus/ (default /usr/share/icons)
  OUT          theme dir to write (default overlay/usr/share/icons/CaxolOS-Dark)

Only icons in places/ whose SVG uses Papirus' folder blue are written (every alias name
that resolves to such a file gets its own real file, because an inheriting theme cannot
re-point a symlink that lives in the parent). Everything else is inherited from Papirus-Dark.
Papirus is GPL-3.0; the recoloured files stay GPL-3.0 (LICENSE note is written to the theme).
"""
import os, re, shutil, sys

src = sys.argv[1] if len(sys.argv) > 1 else "/usr/share/icons"
here = os.path.dirname(os.path.abspath(__file__))
out = sys.argv[2] if len(sys.argv) > 2 else os.path.join(here, "..", "overlay/usr/share/icons/CaxolOS-Dark")
SIZES = ["16x16", "22x22", "24x24", "32x32", "48x48", "64x64", "128x128"]
# Papirus blue -> CaxolOS sky. Back-of-folder shade = main * ~0.80 (same ratio Papirus uses).
MAP = {"#5294e2": "#38bdf8", "#4877b1": "#2b94c4"}
pat = re.compile("|".join(MAP), re.I)

shutil.rmtree(out, ignore_errors=True)
n = 0
for s in SIZES:
    # Papirus-Dark overrides some sizes; fall back to Papirus
    for base in ("Papirus-Dark", "Papirus"):
        d = os.path.join(src, base, s, "places")
        if os.path.isdir(d):
            break
    else:
        sys.exit(f"no places dir for {s} under {src}")
    dst = os.path.join(out, s, "places"); os.makedirs(dst)
    for name in sorted(os.listdir(d)):
        if not name.endswith(".svg"):
            continue
        p = os.path.realpath(os.path.join(d, name))
        if not os.path.isfile(p):
            continue
        txt = open(p, encoding="utf-8").read()
        if not pat.search(txt):
            continue
        open(os.path.join(dst, name), "w", encoding="utf-8").write(
            pat.sub(lambda m: MAP[m.group(0).lower()], txt))
        n += 1

with open(os.path.join(out, "index.theme"), "w") as f:
    dirs = [f"{s}/places" for s in SIZES]
    f.write("[Icon Theme]\nName=CaxolOS-Dark\nComment=Papirus-Dark with CaxolOS sky-blue (#38bdf8) folders\n"
            "Inherits=Papirus-Dark,breeze-dark,hicolor\nExample=folder\nFollowsColorScheme=true\n"
            "Directories=" + ",".join(dirs) + "\n")
    for s in SIZES:
        px = int(s.split("x")[0])
        f.write(f"\n[{s}/places]\nContext=Places\nSize={px}\nType=Fixed\n")
with open(os.path.join(out, "LICENSE-NOTE"), "w") as f:
    f.write("Folder icons are recoloured copies of Papirus (https://github.com/PapirusDevelopmentTeam/papirus-icon-theme), GPL-3.0.\n")
print(f"{n} icons written to {out}")
