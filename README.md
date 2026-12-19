<p align="center"><img src="assets/logo/caxolos-banner.png" alt="CaxolOS: light, fast, clean, built for 4 GB of RAM" width="100%"></p>

<p align="center">
  <b>A lightweight, fast, clean Arch Linux desktop, engineered to run smoothly on 4 GB of RAM.</b><br>
  KDE Plasma 6 · Wayland · linux-zen · zram · Calamares installer
</p>

---

## The goal: smooth on 4 GB

Most modern desktops assume 8 GB or more. CaxolOS starts from the opposite end: **4 GB of RAM, an older Intel iGPU and a hard disk**
are the design target, and every choice is judged by what it costs there.

> Status: the design is in place, but **no ISO has been built or booted yet**, so there are no measured RAM or boot numbers.
> Nothing below is a benchmark result. Task 20 (below) is where the numbers will come from.

| Area | What CaxolOS does | Why it helps on 4 GB |
|---|---|---|
| Memory | zram swap sized at half of RAM (2 GiB on a 4 GB machine), zstd, `vm.swappiness=180`, zswap switched off so it can't sit in front of zram | Compressed RAM swap is far cheaper than paging to a hard disk |
| Disk | BFQ I/O scheduler only for spinning SATA/USB disks | Keeps the desktop responsive while the disk is busy |
| Background work | Baloo file indexing disabled | No indexer chewing RAM and disk after login |
| Desktop | Plasma 6, Wayland only; blur and contrast effects off; animations at half duration; flat theme with no gradients | Less GPU and CPU work on old integrated graphics |
| Package set | 41 explicit packages, each with a one-line reason; no recommended extras | Smaller image, fewer services running |
| Boot | Plymouth splash is optional (`CAXOLOS_SPLASH=0` builds without it); minimal initramfs hooks | Lets us measure what the splash really costs |
| Kernel | `linux-zen` | Desktop-tuned scheduler; see the A/B plan below |

## What's inside

- **Base:** Arch Linux via [archiso](https://wiki.archlinux.org/title/Archiso) (releng profile), UEFI only
- **Desktop:** KDE Plasma 6 on Wayland, SDDM with the stock Breeze login screen
- **Look:** dark flat theme, Papirus-based icons with sky-blue folders, JetBrains Mono Nerd Font, a ring-style boot and login splash
- **Apps:** Dolphin, Konsole, Kate, Spectacle, Brave
- **Installer:** Calamares (ext4, GRUB). The installed system carries no live user, no autologin and no live-only rules, and root is locked

## Build it

You need an Arch Linux host or container.

    scripts/build-local-repo.sh   # builds the local repo (brave-bin, calamares)
    scripts/build-iso.sh          # derives the profile and runs mkarchiso
    scripts/build-in-container.sh # same, from a non-Arch host

`scripts/prepare-profile.sh` assembles the profile from the stock releng profile, `packages.d/`, `overlay/` (files in both the
live and installed system) and `live/` (live-session-only files). A package without a reason comment fails the build.

## Test it

    scripts/test-qemu.sh iso caxolos.iso disk.qcow2   # UEFI VM, 4 GB RAM, needs KVM
    scripts/measure-guest.sh                           # run inside the VM, 2 min after login
    scripts/test-install-sim.sh <profile-dir>          # file-level installer simulation (runs anywhere)

## Roadmap and honest status

| Item | State |
|---|---|
| Profile build, package list, theme, splash, installer config | written; file-level parts tested in a sandbox |
| Full ISO build, boot, install, RAM and boot-time numbers | **not done yet** (Task 20) |
| `linux` vs `linux-zen` A/B on 4 GB | planned |
| Benchmarks for zram, swappiness, BFQ, Baloo, animation and blur settings | planned: any tweak with no measurable gain gets reverted |

## FAQ

**Will it really run on 4 GB?** That is the target, not yet a measured fact. The numbers will be published here after the first full test.

**Why Wayland only?** One session, less to load and maintain.

**Why zram and no disk swap?** On a hard disk, swapping is slow; compressed RAM swap is not.

**Can I install it alongside another OS?** The installer config is set up for automatic erase-disk or manual partitioning on UEFI/GPT; dual-boot has not been tested.

## Layout

    assets/logo/     logo source, traced SVGs, README banner
    packages.d/      package lists (name  # reason)
    overlay/         files shipped in live and installed systems
    live/            live-session-only files: installer, branding, autologin
    scripts/         build, test and asset-generation scripts
    .github/         CI: lint and build workflow

---

<p align="center">CaxolOS · built on Arch Linux and KDE Plasma</p>
