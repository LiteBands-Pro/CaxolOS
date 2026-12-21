#!/usr/bin/env bash
# Task 7: build brave-bin + calamares (and any AUR-only dependencies, e.g. ckbcomp)
# into the [caxolos] repo. Run as root on up-to-date Arch: root only installs deps,
# makepkg always runs as the unprivileged user $BUILD_USER.
# NOTE: build deps and AUR-only deps get installed on this system (use the container to avoid that).
set -euo pipefail
[ "$EUID" -eq 0 ] || { echo "run as root (makepkg itself runs as a non-root user)"; exit 1; }
for c in pacman makepkg repo-add git runuser; do
  command -v "$c" >/dev/null || { echo "ERROR: $c not found (pacman -S base-devel git)"; exit 1; }
done

BASE=${CAXOLOS_STATE:-/var/tmp/caxolos}
REPO=$BASE/repo
AUR_URL=${AUR_URL:-https://aur.archlinux.org}
BUILD_USER=${BUILD_USER:-caxolos-build}
TARGETS=(brave-bin calamares)

id "$BUILD_USER" &>/dev/null || useradd --system --no-create-home --shell /usr/bin/nologin "$BUILD_USER"
[ "$(id -u "$BUILD_USER")" -ne 0 ] || { echo "ERROR: BUILD_USER must not be root"; exit 1; }

mkdir -p "$BASE"; chmod 755 "$BASE"
TMP=$(mktemp -d "$BASE/build.XXXXXX"); chmod 755 "$TMP"
trap 'rm -rf "$TMP"' EXIT
mkdir "$TMP"/{src,pkgs,home,db}
chown "$BUILD_USER" "$TMP"/{src,pkgs,home}

cp /etc/makepkg.conf "$TMP/makepkg.conf" 2>/dev/null || : > "$TMP/makepkg.conf"
echo 'OPTIONS+=(!debug)' >> "$TMP/makepkg.conf"

# Private, freshly synced core+extra: answers "is this dependency official?"
# regardless of what is installed or which extra repos the host has.
cat > "$TMP/official.conf" <<'CONF'
[options]
Architecture = auto
SigLevel = Required DatabaseOptional
[core]
Include = /etc/pacman.d/mirrorlist
[extra]
Include = /etc/pacman.d/mirrorlist
CONF
official=(pacman --config "$TMP/official.conf" --dbpath "$TMP/db")
"${official[@]}" -Sy

as_user() { # as_user <dir> <cmd...>
  local dir=$1; shift
  runuser -u "$BUILD_USER" -- env HOME="$TMP/home" PKGDEST="$TMP/pkgs" \
    bash -c 'cd "$1" || exit; shift; exec "$@"' _ "$dir" "$@"
}

declare -A state=() files=()
build() {
  local name=$1 dir="$TMP/src/$1" info dep f
  case ${state[$name]:-} in
    done) return ;;
    busy) echo "ERROR: dependency cycle at $name"; exit 1 ;;
  esac
  state[$name]=busy
  echo "==> $name"
  as_user "$TMP/src" git clone -q "$AUR_URL/$name.git" "$name"
  [ -f "$dir/PKGBUILD" ] || { echo "ERROR: no AUR package called '$name'"; exit 1; }
  info=$(as_user "$dir" makepkg --printsrcinfo)

  local -a deps=() repo_deps=() aur_files=()
  mapfile -t deps < <(awk '$1 ~ /^(depends|makedepends|checkdepends)(_x86_64)?$/ && $2=="=" {print $3}' <<<"$info" | sort -u)
  for dep in "${deps[@]}"; do
    if "${official[@]}" -Sp --noconfirm "$dep" &>/dev/null; then
      repo_deps+=("$dep")
    else
      local aur=${dep%%[<>=]*}
      build "$aur"
      while IFS= read -r f; do aur_files+=("$f"); done <<<"${files[$aur]}"
    fi
  done
  if [ ${#repo_deps[@]} -gt 0 ]; then pacman -S --needed --noconfirm --asdeps "${repo_deps[@]}"; fi
  if [ ${#aur_files[@]} -gt 0 ]; then pacman -U --noconfirm --asdeps "${aur_files[@]}"; fi

  as_user "$dir" makepkg --config "$TMP/makepkg.conf" --noconfirm --clean --force
  local out=""
  while IFS= read -r f; do
    [[ "$f" == *-debug-* ]] && continue
    [ -f "$f" ] || { echo "ERROR: makepkg did not produce $f"; exit 1; }
    out+="${out:+$'\n'}$f"
  done < <(as_user "$dir" makepkg --config "$TMP/makepkg.conf" --packagelist)
  [ -n "$out" ] || { echo "ERROR: $name produced no packages"; exit 1; }
  files[$name]=$out
  echo "$name $(as_user "$dir" git rev-parse HEAD)" >> "$TMP/aur-commits.txt"
  state[$name]=done
}

# The AUR calamares PKGBUILD does not list python. Without it CMake silently skips every
# Python module and the installer opens on an empty/failed page.
pacman -S --needed --noconfirm --asdeps python

for t in "${TARGETS[@]}"; do build "$t"; done

# Guard: every module in settings.conf's sequence must be inside the built calamares package.
SETTINGS=$(cd "$(dirname "$0")/.." && pwd)/live/etc/calamares/settings.conf
contents=$(while IFS= read -r f; do bsdtar -tf "$f"; done <<<"${files[calamares]}")
missing=
for m in $(awk '/^sequence:/{s=1;next} /^[a-z]/{s=0} s && /^  - /{sub(/@.*/,"",$2); print $2}' "$SETTINGS"); do
  grep -qx "usr/lib/calamares/modules/$m/module.desc" <<<"$contents" || missing+=" $m"
done
[ -z "$missing" ] || { echo "ERROR: calamares was built without:$missing"; exit 1; }

# Assemble completely first, replace the old repo only after everything succeeded.
NEW=$TMP/repo; mkdir "$NEW"
for n in "${!files[@]}"; do
  while IFS= read -r f; do cp "$f" "$NEW/"; done <<<"${files[$n]}"
done
repo-add "$NEW/caxolos.db.tar.gz" "$NEW"/*.pkg.tar.*
cp "$TMP/aur-commits.txt" "$NEW/"
chmod -R a+rX "$NEW"   # pacman 7 reads file:// repos as the 'alpm' user
rm -rf "$REPO"; mv "$NEW" "$REPO"
echo "==> repo ready: $REPO"
cat "$REPO/aur-commits.txt"
