# Install CaxolOS
CaxolOS is in alpha. Back up your data first.

**Needs:** x86_64 PC with UEFI, Secure Boot off (the image is not set up for it), 10 GB disk or more, USB stick of 8 GB or more.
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
The filesystem is ext4, the bootloader GRUB, and there is no disk swap. Dual-boot is untested.

The live user has passwordless sudo. The installed system has no live user or autologin, and root is locked.
