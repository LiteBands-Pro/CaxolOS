#!/usr/bin/env bash
# Task 20 (host side): boot the ISO, or the installed disk, in QEMU/OVMF with the agreed flags.
# Usage: test-qemu.sh iso  <caxolos.iso> <disk.qcow2>   # live/installer session, creates a 20G disk if missing
#        test-qemu.sh disk <disk.qcow2>                 # boot the installed system
# A FRESH copy of OVMF_VARS is made for every run (the installed system must not inherit boot entries).
set -euo pipefail
mode=${1:?iso|disk}; shift
OVMF_CODE=${OVMF_CODE:-/usr/share/edk2/x64/OVMF_CODE.4m.fd}
OVMF_VARS_SRC=${OVMF_VARS_SRC:-/usr/share/edk2/x64/OVMF_VARS.4m.fd}
for f in "$OVMF_CODE" "$OVMF_VARS_SRC"; do [ -r "$f" ] || { echo "missing $f (install edk2-ovmf, or set OVMF_CODE/OVMF_VARS_SRC)" >&2; exit 1; }; done
[ -w /dev/kvm ] || { echo "no /dev/kvm: numbers without KVM are meaningless" >&2; exit 1; }
vars=$(mktemp /tmp/OVMF_VARS.XXXXXX.fd); cp "$OVMF_VARS_SRC" "$vars"
common=(-enable-kvm -machine q35 -cpu host -smp 2 -m 4G -device virtio-gpu-pci
        -drive if=pflash,format=raw,readonly=on,file="$OVMF_CODE" -drive if=pflash,format=raw,file="$vars"
        -device qemu-xhci -device usb-tablet -device usb-kbd -nic user,model=virtio-net-pci -display gtk,gl=off)
case $mode in
  iso)  iso=${1:?iso}; disk=${2:?disk}
        [ -e "$disk" ] || qemu-img create -f qcow2 "$disk" 20G
        exec qemu-system-x86_64 "${common[@]}" -drive file="$disk",if=virtio,format=qcow2 -cdrom "$iso" -boot d ;;
  disk) disk=${1:?disk}
        exec qemu-system-x86_64 "${common[@]}" -drive file="$disk",if=virtio,format=qcow2 ;;
  *) echo "mode must be iso or disk" >&2; exit 1 ;;
esac
