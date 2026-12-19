<p align="center"><img src="assets/logo/caxolos-source.png" width="120" alt="CaxolOS logo" style="background:#0f172a"></p>

# CaxolOS

CaxolOS is a lightweight, fast, clean operating system engineered to run smoothly on 4 GB of RAM.
It is an Arch Linux ISO (archiso) with KDE Plasma 6 on Wayland, the linux-zen kernel, zram swap,
a flat dark theme, and a Calamares installer (UEFI/GPT, ext4, GRUB).

## Build

    scripts/build-iso.sh          # or scripts/build-in-container.sh on a non-Arch host

`scripts/prepare-profile.sh` derives the archiso profile from releng + `packages.d/` + `overlay/` + `live/`.
Every explicit package needs a one-line reason in `packages.d/*.txt`.

## FAQ

**What hardware is it for?** Machines with 4 GB of RAM or more, including older Intel integrated graphics and hard disks.
**Which session?** Plasma 6 on Wayland only.
**Where is the logo?** `assets/logo/` (source `caxolos-source.png`, traced by `scripts/make-logo.py`).
# CaxolOS
# CaxolOS
