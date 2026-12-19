#!/usr/bin/env bash
# Run inside the booted live system (as root on tty is fine). System-level hardware checks.
# Audio (pactl/wpctl) only works inside a logged-in user session; those lines say so.
pass(){ echo "PASS  $*"; }; fail(){ echo "FAIL  $*"; }
t(){ local d=$1; shift; if "$@" >/dev/null 2>&1; then pass "$d"; else fail "$d"; fi; }
t "NetworkManager enabled"        systemctl is-enabled NetworkManager
t "NetworkManager active"         systemctl is-active NetworkManager
t "systemd-networkd NOT enabled"  bash -c '! systemctl is-enabled systemd-networkd'
t "systemd-resolved NOT enabled"  bash -c '! systemctl is-enabled systemd-resolved'
t "nmcli sees devices"            bash -c 'nmcli -t device | grep -q .'
t "pipewire-pulse socket unit"    test -e /usr/lib/systemd/user/pipewire-pulse.socket
t "wireplumber installed"         test -x /usr/bin/wireplumber
t "mesa DRI present"              bash -c 'ls /usr/lib/dri/*_dri.so'
t "Intel Vulkan ICD json present" bash -c 'ls /usr/share/vulkan/icd.d/intel_icd*.json'
t "DRM device exists"             bash -c 'ls /dev/dri/card*'
echo "--- details ---"; nmcli -t device 2>&1 | head; ls /usr/share/vulkan/icd.d/ 2>&1
if [ "$EUID" -ne 0 ] && command -v wpctl >/dev/null; then wpctl status | head -20; else echo "(audio: check wpctl status / pactl info as a logged-in user)"; fi
echo "--- apps (Task 6) ---"
for b in dolphin konsole kate spectacle; do
  t "$b binary exists" test -x /usr/bin/$b
  m=$(ldd /usr/bin/$b 2>/dev/null | grep -c 'not found'); [ "$m" = 0 ] && pass "$b has no missing libs" || fail "$b missing libs: $m"
done
