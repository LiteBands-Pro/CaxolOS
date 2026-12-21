#!/usr/bin/env bash
# Run by mkarchiso inside the image chroot after package install, then removed by it.
# Installs the unmodified sddm-astronaut-theme (hyprland_kath preset) and WhiteSur cursors.
set -euo pipefail

THEME=/usr/share/sddm/themes/sddm-astronaut-theme
TMP=$(mktemp -d)
added_git=0 added_resolv=0

cleanup() {
  [ "$added_resolv" = 1 ] && rm -f /etc/resolv.conf
  [ -d "$TMP/gnupg" ] && gpgconf --homedir "$TMP/gnupg" --kill all || true
  rm -rf "$TMP"
}
trap cleanup EXIT

if [ ! -s /etc/resolv.conf ]; then
  echo 'nameserver 1.1.1.1' > /etc/resolv.conf
  added_resolv=1
fi

# git is only needed for the clone: install with a throwaway keyring, remove afterwards
if ! command -v git >/dev/null; then
  cat > "$TMP/pacman.conf" <<CONF
[options]
Architecture = auto
SigLevel = Required DatabaseOptional
GPGDir = $TMP/gnupg
[core]
Server = https://geo.mirror.pkgbuild.com/\$repo/os/\$arch
[extra]
Server = https://geo.mirror.pkgbuild.com/\$repo/os/\$arch
CONF
  # pacman-key/pacman-conf must be able to resolve GPGDir, so it has to exist first
  mkdir -p "$TMP/gnupg"
  chmod 700 "$TMP/gnupg"
  pacman-key --config "$TMP/pacman.conf" --init
  pacman-key --config "$TMP/pacman.conf" --populate archlinux
  pacman --config "$TMP/pacman.conf" --disable-sandbox -Sy --needed --noconfirm git
  added_git=1
fi

rm -rf "$THEME"
git clone --depth 1 https://github.com/Keyitdev/sddm-astronaut-theme "$THEME"
git clone --depth 1 https://github.com/vinceliuice/WhiteSur-cursors "$TMP/whitesur"
if [ "$added_git" = 1 ]; then pacman -Rns --noconfirm git; fi

[ -f "$THEME/Themes/hyprland_kath.conf" ] || { echo "ERROR: hyprland_kath.conf missing" >&2; exit 1; }

cp -r "$THEME"/Fonts/* /usr/share/fonts/
fc-cache -f

sed -i 's|^ConfigFile=.*|ConfigFile=Themes/hyprland_kath.conf|' "$THEME/metadata.desktop"
grep -qx 'ConfigFile=Themes/hyprland_kath.conf' "$THEME/metadata.desktop" \
  || { echo "ERROR: ConfigFile not set" >&2; exit 1; }

mkdir -p /etc/sddm.conf.d
# /etc/sddm.conf and later conf.d files would win over 10-theme.conf
rm -f /etc/sddm.conf.d/20-theme.conf /etc/sddm.conf.d/kde_settings.conf
cat > /etc/sddm.conf.d/10-theme.conf <<'CONF'
[Theme]
Current=sddm-astronaut-theme

[General]
InputMethod=qtvirtualkeyboard
CONF
for f in /etc/sddm.conf /etc/sddm.conf.d/*.conf; do
  [ -f "$f" ] && [ "$f" != /etc/sddm.conf.d/10-theme.conf ] || continue
  if grep -Eq '^[[:space:]]*(Current|InputMethod)[[:space:]]*=' "$f"; then
    echo "ERROR: $f overrides 10-theme.conf" >&2; exit 1
  fi
done

# WhiteSur cursors: only the prebuilt default theme (dist/), no sources or other files
CURSORS=/usr/share/icons/WhiteSur-cursors
[ -d "$TMP/whitesur/dist/cursors" ] || { echo "ERROR: WhiteSur-cursors dist/cursors missing" >&2; exit 1; }
rm -rf "$CURSORS"
cp -r "$TMP/whitesur/dist" "$CURSORS"
chmod -R u=rwX,go=rX "$CURSORS"

# Only "Install CaxolOS" should show in app search: hide the calamares package's own entry.
found=0
for f in /usr/share/applications/*calamares*.desktop; do
  [ -f "$f" ] || continue
  sed -i '/^NoDisplay=/d; /^\[Desktop Entry\]/a NoDisplay=true' "$f"
  found=1
done
[ "$found" = 1 ] || { echo "ERROR: calamares desktop entry not found" >&2; exit 1; }

systemctl enable sddm.service
