#!/usr/bin/env bash
# UEFI boot test in QEMU/OVMF. Usage: boot-test.sh path.iso [wait_seconds]
# Needs qemu + edk2-ovmf. Saves a screenshot of the console after the wait.
set -euo pipefail
ISO=${1:?iso}; WAIT=${2:-60}
OUT=$(mktemp -d); MON=$OUT/mon.sock
CODE=/usr/share/edk2/x64/OVMF_CODE.4m.fd; VARS_SRC=/usr/share/edk2/x64/OVMF_VARS.4m.fd
[ -f "$CODE" ] || { CODE=/usr/share/edk2-ovmf/x64/OVMF_CODE.fd; VARS_SRC=/usr/share/edk2-ovmf/x64/OVMF_VARS.fd; }
cp "$VARS_SRC" "$OUT/vars.fd"
KVM=""; [ -w /dev/kvm ] && KVM="-enable-kvm -cpu host" || { echo "WARN: no KVM, running TCG (slow)"; KVM="-cpu max"; }
qemu-system-x86_64 $KVM -machine q35 -smp 2 -m 4G -device virtio-gpu-pci \
  -drive if=pflash,format=raw,readonly=on,file="$CODE" \
  -drive if=pflash,format=raw,file="$OUT/vars.fd" \
  -cdrom "$ISO" -boot d -display none -monitor unix:"$MON",server,nowait &
QPID=$!
sleep "$WAIT"
echo "screendump $OUT/screen.ppm" | socat - UNIX-CONNECT:"$MON" >/dev/null
sleep 1; echo quit | socat - UNIX-CONNECT:"$MON" >/dev/null || true
wait "$QPID" 2>/dev/null || true
python3 -c "from PIL import Image; Image.open('$OUT/screen.ppm').save('$OUT/screen.png')" 2>/dev/null || true
echo "Screenshot in: $OUT  (screen.png or screen.ppm)"
