#!/usr/bin/env bash
# Task 20 (host side): boot the ISO, or the installed disk, in QEMU (UEFI or BIOS) with the agreed flags.
# Usage: test-qemu.sh iso  <caxolos.iso> <disk.qcow2>   # live/installer session, creates a 20G disk if missing
#        test-qemu.sh disk <disk.qcow2>                 # boot the installed system
# A FRESH copy of OVMF_VARS is made for every run (the installed system must not inherit boot entries).
set -euo pipefail
mode=${1:?iso|disk}; shift
# FIRMWARE=bios boots with SeaBIOS (default: uefi). GL=0 turns off 3D (no blur speedup, for hosts without it).
FIRMWARE=${FIRMWARE:-uefi}; GL=${GL:-1}
[ -w /dev/kvm ] || { echo "no /dev/kvm: numbers without KVM are meaningless" >&2; exit 1; }
# virtio-vga (not virtio-gpu-pci): BIOS boot menus need VGA
if [ "$GL" = 1 ]; then video=(-device virtio-vga-gl -display gtk,gl=on); else video=(-device virtio-vga -display gtk,gl=off); fi
common=(-enable-kvm -machine q35 -cpu host -smp 2 -m 4G "${video[@]}"
        -device qemu-xhci -device usb-tablet -device usb-kbd -nic user,model=virtio-net-pci
        -device virtio-serial -chardev qemu-vdagent,id=vdagent,name=vdagent,clipboard=on
        -device virtserialport,chardev=vdagent,name=com.redhat.spice.0)
case $FIRMWARE in
  bios) ;;
  uefi) OVMF_CODE=${OVMF_CODE:-/usr/share/edk2/x64/OVMF_CODE.4m.fd}
        OVMF_VARS_SRC=${OVMF_VARS_SRC:-/usr/share/edk2/x64/OVMF_VARS.4m.fd}
        for f in "$OVMF_CODE" "$OVMF_VARS_SRC"; do [ -r "$f" ] || { echo "missing $f (install edk2-ovmf, or set OVMF_CODE/OVMF_VARS_SRC)" >&2; exit 1; }; done
        vars=$(mktemp /tmp/OVMF_VARS.XXXXXX.fd); cp "$OVMF_VARS_SRC" "$vars"
        common+=(-drive if=pflash,format=raw,readonly=on,file="$OVMF_CODE" -drive if=pflash,format=raw,file="$vars") ;;
  *) echo "FIRMWARE must be uefi or bios" >&2; exit 1 ;;
esac
case $mode in
  iso)  iso=${1:?iso}; disk=${2:?disk}
        [ -e "$disk" ] || qemu-img create -f qcow2 "$disk" 20G
        exec qemu-system-x86_64 "${common[@]}" -drive file="$disk",if=virtio,format=qcow2 -cdrom "$iso" -boot d ;;
  disk) disk=${1:?disk}
        exec qemu-system-x86_64 "${common[@]}" -drive file="$disk",if=virtio,format=qcow2 ;;
  *) echo "mode must be iso or disk" >&2; exit 1 ;;
esac
