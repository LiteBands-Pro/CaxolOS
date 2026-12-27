# Install CaxolOS
CaxolOS is in alpha. Back up your data first.

**Needs:** x86_64 PC (UEFI or legacy BIOS), Secure Boot off (the image is not set up for it), 10 GB disk or more, USB stick of 8 GB or more.
The design target is 4 GB RAM and Intel graphics.

## 1. Download
Use the [website](https://caxolos.github.io/), or take both `.part` files and the `.sha256` file from
[Releases](https://github.com/LiteBands-Pro/CaxolOS/releases).

Linux (on macOS use `shasum -a 256 -c`):

    cat caxolos-*.iso.*.part > "$(awk '{print $2}' caxolos-*.iso.sha256)"
    sha256sum -c caxolos-*.iso.sha256

Windows (cmd), using the real file names:

    copy /b NAME.iso.00.part+NAME.iso.01.part NAME.iso
    certutil -hashfile NAME.iso SHA256

## 2. Write the USB stick
balenaEtcher, or Rufus in DD mode. This erases the stick.

## 3. Install
Boot the stick, then open the installer on the live desktop. You can erase a whole disk or partition manually.
The filesystem is ext4, the bootloader Limine, and there is no disk swap. The FAT32 boot partition is mounted at `/boot`. BIOS installs support "Erase disk", or manual partitioning with a FAT32 `/boot`. A Windows boot loader found on the machine is added to the boot menu (UEFI). Dual-boot is untested.

The live user has passwordless sudo. The installed system has no live user or autologin, and root is locked.

## Virtual machines

Guest tools for QEMU/KVM, VirtualBox and VMware are included. Turn on 3D acceleration (virtio-gpu with GL, or "Enable 3D acceleration"), otherwise the desktop renders in software and the panel blur is slow or missing. Test with `scripts/test-qemu.sh`; add `FIRMWARE=bios` for legacy BIOS.
