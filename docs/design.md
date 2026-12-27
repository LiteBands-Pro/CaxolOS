# What's configured
| Area | Setting |
|---|---|
| Base | Arch Linux via archiso (releng), UEFI and BIOS, `linux-zen` |
| Desktop | Plasma 6 on Wayland, SDDM |
| Memory | zram at half of RAM (zstd), swappiness 180, zswap off |
| Disk | BFQ for spinning disks |
| Background | Baloo indexing off |

## Layout
    packages.d/  package lists, one "name  # reason" per line
    overlay/     files for the live and installed systems
    live/        live-only files: installer, autologin
    scripts/     build and test
    website/     the website (not part of the ISO)
