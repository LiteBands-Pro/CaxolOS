#!/usr/bin/env bash
# Pre-build check (Arch, synced db): resolve the full dependency set WITHOUT installing,
# fail on forbidden packages, report X11/Baloo/PIM pulls. Usage: check-packages.sh
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
PKGS=$(grep -hv -E '^\s*(#|$)' "$ROOT"/packages.d/*.txt | sed 's/#.*//' | xargs)
CONF=${PACMAN_CONF:-$ROOT/profile/pacman.conf}
[ -f "$CONF" ] || { echo "ERROR: $CONF missing, run prepare-profile.sh first"; exit 1; }
# Empty private db: otherwise -Sp leaves out whatever this machine already has installed.
DB=$(mktemp -d); chmod 755 "$DB"; trap 'rm -rf "$DB"' EXIT
pac() { pacman --config "$CONF" --dbpath "$DB" "$@"; }
pac -Sy >/dev/null
RESOLVED=$(pac -Sp --noconfirm --print-format '%n' $PKGS | sort -u)
echo "Resolved packages (with deps): $(echo "$RESOLVED" | wc -l)"
BAD=$(echo "$RESOLVED" | grep -E '^(plasma-meta|kde-applications.*|akonadi.*|kdepim.*|kmail.*|korganizer.*|discover|plasma-discover.*|packagekit-qt.*|pulseaudio|pulseaudio-alsa|jack2)$' || true)
if [ -n "$BAD" ]; then echo "FORBIDDEN pulled in:"; echo "$BAD"; exit 1; fi
echo "OK: no plasma-meta / kde-applications / Akonadi-PIM / Discover"
echo "--- informational (for Task 4 report) ---"
echo "X11-related:"; echo "$RESOLVED" | { grep -E '^(xorg-.*|libx.*|xcb-.*|libxcb|x11.*|xdg-desktop-portal-gtk|kwin-x11)$' || true; } | tr '\n' ' '; echo
echo "Baloo/indexing:"; echo "$RESOLVED" | { grep -iE 'baloo|kfilemetadata' || true; } | tr '\n' ' '; echo
echo "--- installed size of the resolved set (from sync db) ---"
pac -Si $(echo "$RESOLVED") 2>/dev/null | awk '
/^Name/{n=$3} /^Installed Size/{v=$4; u=$5; if(u=="KiB")v/=1024; else if(u=="GiB")v*=1024; s+=v; print v, n}
END{printf "TOTAL %.0f MiB\n", s}' | sort -rn > /tmp/caxolos-sizes.txt
echo "Top 8 largest:"; grep -v "^TOTAL" /tmp/caxolos-sizes.txt | sed -n 1,8p; grep '^TOTAL' /tmp/caxolos-sizes.txt
