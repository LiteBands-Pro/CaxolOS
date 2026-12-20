#!/usr/bin/env bash
# Task 20 (guest side): run in a terminal INSIDE the VM, exactly 2 minutes after the desktop appeared.
# Prints one line; do this 3 times (3 fresh boots) and take the median.
set -euo pipefail
used_mb=$(free -m | awk '/^Mem:/ {print $3}')
echo "ram_used_MB=$used_mb"
systemd-analyze 2>/dev/null | sed -n 1p
echo "packages=$(pacman -Qq | wc -l) explicit=$(pacman -Qqe | wc -l) kernel=$(uname -r)"
echo "os=$(. /etc/os-release; echo "$PRETTY_NAME")"
echo "autologin_conf=$(ls /etc/sddm.conf.d/ | tr '\n' ' ')"
echo "liveuser_in_passwd=$(grep -c '^liveuser:' /etc/passwd)"
