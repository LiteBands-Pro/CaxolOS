#!/usr/bin/env bash
# Task 4 report (Arch, synced db): which X11-related packages are pulled and WHO requires them.
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
PKGS=$(grep -hv -E '^\s*(#|$)' "$ROOT"/packages.d/*.txt | sed 's/#.*//' | xargs)
CONF=${PACMAN_CONF:-$ROOT/profile/pacman.conf}
[ -f "$CONF" ] || { echo "ERROR: $CONF missing, run prepare-profile.sh first"; exit 1; }
# Empty private db: otherwise -Sp leaves out whatever this machine already has installed.
DB=$(mktemp -d); chmod 755 "$DB"; trap 'rm -rf "$DB"' EXIT
pac() { pacman --config "$CONF" --dbpath "$DB" "$@"; }
pac -Sy >/dev/null
RES=$(pac -Sp --noconfirm --print-format '%n' $PKGS | sort -u)
X=$(echo "$RES" | grep -E '^(xorg-.*|libx.*|xcb-.*|libxcb|x11.*|xdg-desktop-portal-gtk|kwin-x11|xdotool|xf86-.*)$' || true)
echo "Total resolved: $(echo "$RES" | wc -l); X11-related: $(echo "$X" | grep -c . || true)"
for p in $X; do
  by=$(pac -Sii "$p" | awk -F: '/^Required By/{print $2}' | tr ' ' '\n' | grep -Fx -f <(echo "$RES") | tr '\n' ' ')
  echo "$p  <- $by"
done
echo "xorg-server pulled? $(echo "$RES" | grep -qx xorg-server && echo YES || echo no)"
echo "xorg-xwayland pulled? $(echo "$RES" | grep -qx xorg-xwayland && echo YES || echo no)"
