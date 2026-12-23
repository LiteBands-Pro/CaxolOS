<p align="center"><img src="assets/logo/caxolos-banner.png" alt="CaxolOS: light, fast, clean, built for 4 GB of RAM" width="100%"></p>

<p align="center">
  <a href="https://discord.gg/9gxrK4vTgB"><img alt="Join the Discord" src="https://img.shields.io/badge/Discord-Join%20the%20server-5865F2?logo=discord&logoColor=white"></a>
  <img alt="Arch Linux" src="https://img.shields.io/badge/Arch%20Linux-archiso-1793D1?logo=arch-linux&logoColor=white">
  <img alt="KDE Plasma 6" src="https://img.shields.io/badge/KDE%20Plasma-6%20(Wayland)-1D99F3?logo=kde&logoColor=white">
  <img alt="Target: 4 GB RAM" src="https://img.shields.io/badge/target-4%20GB%20RAM-0f172a">
</p>

<h3 align="center">A lightweight, fast, clean desktop engineered to run smoothly on 4 GB of RAM.</h3>

<p align="center">
  <a href="#why-caxolos">Why</a> ·
  <a href="#built-for-4-gb">4 GB design</a> ·
  <a href="#whats-inside">What's inside</a> ·
  <a href="#build-it">Build</a> ·
  <a href="#test-it">Test</a> ·
  <a href="#roadmap">Roadmap</a> ·
  <a href="#community">Community</a>
</p>

---

**[Website and download](https://caxolos.github.io/)** · **[Docs](docs/README.md)**

## Why CaxolOS

Modern desktops quietly assume 8 GB of RAM and an SSD. Plenty of machines don't have that. CaxolOS starts from the opposite end:
**4 GB of RAM, older Intel integrated graphics and a hard disk** are the design target, and every choice is judged by what it costs there.

- **Light:** a short, justified package list: 44 explicit packages, each with a one-line reason
- **Fast:** compressed-RAM swap, tuned disk scheduling, no file indexer, minimal desktop effects
- **Clean:** one flat dark theme, one session (Plasma 6 on Wayland), no bloat to uninstall

> **Status:** alpha. ISOs are published under [Releases](https://github.com/LiteBands-Pro/CaxolOS/releases). There are no published RAM or boot-time numbers yet.

## Built for 4 GB

| Area | What CaxolOS does | Why it helps on 4 GB |
|---|---|---|
| Memory | zram swap at half of RAM (2 GiB on a 4 GB machine), zstd, `vm.swappiness=180`, zswap off so it can't sit in front of zram | Compressed RAM swap is far cheaper than paging to a hard disk |
| Disk | BFQ I/O scheduler only for spinning SATA/USB disks | Keeps the desktop responsive while the disk is busy |
| Background work | Baloo file indexing disabled | No indexer using RAM and disk after login |
| Desktop | Plasma 6 on Wayland only; blur and contrast effects off; animations at half duration; flat theme | Less GPU and CPU work on old integrated graphics |
| Packages | 44 explicit packages, no extras | Smaller image, fewer services running |
| Boot | Optional Plymouth splash (`CAXOLOS_SPLASH=0` builds without it); minimal initramfs hooks | Lets us measure what the splash really costs |
| Kernel | `linux-zen` (an A/B against `linux` is planned) | Desktop-tuned scheduler |

Every performance tweak is meant to be **benchmarked, and reverted if it shows no gain**.

## What's inside

| | |
|---|---|
| **Base** | Arch Linux built with [archiso](https://wiki.archlinux.org/title/Archiso) (releng profile), UEFI only |
| **Desktop** | KDE Plasma 6, Wayland session only; SDDM with sddm-astronaut-theme (hyprland_kath preset) |
| **Look** | Dark flat theme, Papirus-based icons with sky-blue folders, JetBrains Mono, a ring-style boot and login splash |
| **Apps** | Dolphin, Konsole, Kate, Spectacle, Brave |
| **Installer** | Calamares (ext4, GRUB). The installed system has no live user, no autologin and no live-only rules, and root is locked |

## Build it

You need an Arch Linux host or container.

    scripts/build-local-repo.sh      # builds the local repo (brave-bin, calamares)
    scripts/build-iso.sh             # derives the profile and runs mkarchiso
    scripts/build-in-container.sh    # the same, from a non-Arch host (Docker or Podman)

`scripts/prepare-profile.sh` assembles the profile from the stock releng profile, `packages.d/`, `overlay/` (files in both the live and
installed system) and `live/` (live-session-only files). A package without a reason comment fails the build.
A GitHub Actions workflow lints the scripts and builds the ISO.

## Test it

    scripts/test-qemu.sh iso caxolos.iso disk.qcow2    # UEFI VM, 4 GB RAM, needs KVM
    scripts/measure-guest.sh                            # run inside the VM, 2 minutes after login
    scripts/test-install-sim.sh <profile-dir>           # file-level installer simulation, runs anywhere

## Roadmap

| Item | State |
|---|---|
| Profile build, package list, theme, splash, installer config | written; file-level parts tested in a sandbox |
| Full ISO build, boot, install, RAM and boot-time numbers | **next**: needs a real build and a KVM host |
| `linux` vs `linux-zen` on 4 GB | planned |
| Benchmarks for zram, swappiness, BFQ, Baloo, animation and blur | planned: tweaks with no measurable gain get reverted |

## FAQ

**Will it really run on 4 GB?** That is the target, not yet a measured fact. Numbers will be published here after the first full test.

**Why Wayland only?** One session means less to load and maintain.

**Why zram and no disk swap?** On a hard disk swapping is slow; compressed RAM swap is not.

**Can I dual-boot?** The installer is set up for erase-disk or manual partitioning on UEFI/GPT. Dual-boot hasn't been tested.

**Where do I report bugs or ask questions?** In the Discord server below.

## Community

<p align="center">
  <a href="https://discord.gg/9gxrK4vTgB"><img alt="Join the CaxolOS Discord" src="https://img.shields.io/badge/Join%20the%20CaxolOS%20Discord-5865F2?style=for-the-badge&logo=discord&logoColor=white"></a>
</p>

Questions, bug reports, test results from your hardware and ideas are all welcome there: <https://discord.gg/9gxrK4vTgB>

## Repository layout

    assets/logo/     logo source, traced SVGs, README banner
    packages.d/      package lists (name  # reason)
    overlay/         files shipped in the live and installed systems
    live/            live-session-only files: installer, branding, autologin
    scripts/         build, test and asset-generation scripts
    .github/         CI: lint and build workflow

---

<p align="center">CaxolOS · built on Arch Linux and KDE Plasma · <a href="https://discord.gg/9gxrK4vTgB">Discord</a></p>
