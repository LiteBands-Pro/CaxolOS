#!/usr/bin/env bash
# Task 8: full ISO build on native Arch (root). Other distros / WSL2: build-in-container.sh
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd -P)
[ "$EUID" -eq 0 ] || { echo "run as root: sudo bash scripts/build-iso.sh"; exit 1; }
[ -f /etc/arch-release ] || { echo "ERROR: not Arch. Use: bash scripts/build-in-container.sh"; exit 1; }
if [[ "$ROOT" =~ ^/mnt/[a-zA-Z](/|$) ]]; then
  echo "ERROR: $ROOT is on a Windows drive. Copy the project into the WSL home (~/caxolos)."; exit 1
fi
for c in mkarchiso makepkg git; do
  command -v "$c" >/dev/null || { echo "ERROR: $c missing. Run: pacman -Syu --needed archiso base-devel git"; exit 1; }
done

export CAXOLOS_STATE=${CAXOLOS_STATE:-/var/tmp/caxolos}
OUT=${CAXOLOS_OUT:-$ROOT/out}
WORK=$CAXOLOS_STATE/work

bash "$ROOT/scripts/build-local-repo.sh"
bash "$ROOT/scripts/prepare-profile.sh"
bash "$ROOT/scripts/check-packages.sh"

# A rebuild can have the same filename and a new checksum: drop stale cached copies.
for f in "$CAXOLOS_STATE"/repo/*.pkg.tar.*; do
  rm -f "/var/cache/pacman/pkg/$(basename "$f")" "/var/cache/pacman/pkg/$(basename "$f").sig"
done

rm -rf "$WORK"; mkdir -p "$OUT"
STAGE=$(mktemp -d "$CAXOLOS_STATE/iso.XXXXXX")
trap 'rm -rf "$STAGE"' EXIT
mkarchiso -v -w "$WORK" -o "$STAGE" "$ROOT/profile"

shopt -s nullglob
isos=("$STAGE"/*.iso)
[ ${#isos[@]} -eq 1 ] || { echo "ERROR: expected 1 ISO, found ${#isos[@]}"; exit 1; }
NAME=$(basename "${isos[0]}")
mv "${isos[0]}" "$OUT/$NAME"
(cd "$OUT" && sha256sum "$NAME" > "$NAME.sha256")
cp "$CAXOLOS_STATE/repo/aur-commits.txt" "$OUT/"
echo "ISO:    $OUT/$NAME"
echo "Size:   $(du -h "$OUT/$NAME" | cut -f1)"
echo "SHA256: $(cut -d' ' -f1 "$OUT/$NAME.sha256")"
PL=$(find "$WORK" -name 'pkglist.x86_64.txt' -print -quit)
if [ -n "$PL" ]; then echo "Packages (incl. deps): $(wc -l < "$PL")"; fi
