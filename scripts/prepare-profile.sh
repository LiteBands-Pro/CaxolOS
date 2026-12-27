#!/usr/bin/env bash
# Task 2: derive the CaxolOS base profile from archiso's releng profile.
# Run on Arch (needs the `archiso` package). Regenerates ../profile each time.
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
P="$ROOT/profile"
SRC=${RELENG:-/usr/share/archiso/configs/releng}
[ -d "$SRC" ] || { echo "ERROR: $SRC missing (pacman -S archiso)"; exit 1; }
rm -rf "$P"; cp -r "$SRC" "$P"

# --- packages: packages.d/*.txt, every line must be "name  # reason" ---
: > "$P/packages.x86_64"
for f in "$ROOT"/packages.d/*.txt; do
  while IFS= read -r line; do
    [[ "$line" =~ ^[[:space:]]*(#|$) ]] && continue
    name=${line%%#*}; reason=${line#*#}; name=$(echo "$name" | xargs)
    if [[ "$line" != *'#'* || -z "$(echo "$reason" | xargs)" ]]; then
      echo "ERROR: '$name' in $(basename "$f") has no reason"; exit 1; fi
    echo "$name" >> "$P/packages.x86_64"
  done < "$f"
done

# --- profiledef: name; releng's bootmodes (bios.syslinux + uefi.systemd-boot) are kept ---
sed -i -E 's/^iso_name=.*/iso_name="caxolos"/;
           s/^iso_label=.*/iso_label="CAXOLOS_$(date +%Y%m)"/;
           s/^iso_publisher=.*/iso_publisher="CaxolOS"/;
           s/^iso_application=.*/iso_application="CaxolOS - lightweight live\/installer for 4 GB RAM"/' "$P/profiledef.sh"
for m in bios.syslinux uefi.systemd-boot; do
  grep -q "'$m'" "$P/profiledef.sh" || { echo "ERROR: bootmode $m missing"; exit 1; }
done
# releng's grub/ directory only serves boot modes we do not use
rm -rf "${P:?}/grub"

# --- kernel: linux -> linux-zen in the live boot entries ---
shopt -s nullglob
rm -f "$P"/efiboot/loader/entries/*memtest* "$P"/efiboot/loader/entries/*edk2-shell*
sed -i 's/vmlinuz-linux\b/vmlinuz-linux-zen/g; s/initramfs-linux\.img/initramfs-linux-zen.img/g' \
    "$P"/efiboot/loader/entries/*.conf "$P"/syslinux/*.cfg

# --- boot menu titles: releng says "Arch Linux install medium" (systemd-boot and syslinux) ---
sed -i 's/Arch Linux install medium/CaxolOS Live/g' "$P"/efiboot/loader/entries/*.conf "$P"/syslinux/*.cfg
sed -i 's/^MENU TITLE Arch Linux/MENU TITLE CaxolOS/' "$P"/syslinux/archiso_head.cfg
# memtest86+ and the speech services are not installed: drop their BIOS menu entries
sed -i '/^# https:\/\/www.memtest.org/,/^LINUX .*memtest$/d' "$P"/syslinux/archiso_tail.cfg
sed -i '/^# Accessibility boot option/,/^APPEND .*accessibility=on/d' "$P"/syslinux/archiso_sys-linux.cfg
grep -q 'CaxolOS Live (%ARCH%, UEFI)' "$P/efiboot/loader/entries/01-archiso-linux.conf" || { echo "ERROR: boot title not rebranded"; exit 1; }

# --- initramfs: zen preset, archiso hooks without PXE/NBD/NFS (not needed) ---
rm -f "$P/airootfs/etc/mkinitcpio.d/linux.preset"
mkdir -p "$P/airootfs/etc/mkinitcpio.d" "$P/airootfs/etc/mkinitcpio.conf.d"
cat > "$P/airootfs/etc/mkinitcpio.d/linux-zen.preset" <<'PRE'
PRESETS=('archiso')
ALL_kver='/boot/vmlinuz-linux-zen'
archiso_config='/etc/mkinitcpio.conf.d/archiso.conf'
archiso_image='/boot/initramfs-linux-zen.img'
PRE
cat > "$P/airootfs/etc/mkinitcpio.conf.d/archiso.conf" <<'CONF'
HOOKS=(base udev microcode modconf kms plymouth memdisk archiso archiso_loop_mnt block filesystems keyboard)
COMPRESSION="zstd"
COMPRESSION_OPTIONS=(-9)
CONF
# --- overlay: our files into the live root filesystem ---
cp -a "$ROOT/overlay/." "$P/airootfs/"

# --- Task 13: quiet boot splash on the live boot entries (systemd-boot and syslinux) ---
# The speech entry is dropped: its services are not installed.
rm -f "$P"/efiboot/loader/entries/*speech*
sed -i -E '/^options /s/$/ quiet splash/' "$P"/efiboot/loader/entries/*.conf
sed -i -E '/^APPEND archisobasedir/s/$/ quiet splash/' "$P"/syslinux/archiso_sys-linux.cfg
grep -q 'quiet splash' "$P"/efiboot/loader/entries/*.conf || { echo "ERROR: quiet splash not added to live boot entries"; exit 1; }

# A/B switch for the boot-time comparison: CAXOLOS_SPLASH=0 builds the same ISO without
# the plymouth hook and without "quiet splash" (live and installed).
if [ "${CAXOLOS_SPLASH:-1}" = 0 ]; then
  sed -i 's/ plymouth / /' "$P/airootfs/etc/mkinitcpio.conf.d/archiso.conf" "$P/airootfs/etc/mkinitcpio.conf.d/99-caxolos.conf"
  sed -i 's/ quiet splash//' "$P"/efiboot/loader/entries/*.conf
  sed -i 's/ quiet splash//' "$P"/syslinux/archiso_sys-linux.cfg
  sed -i 's/ quiet splash//' "$P/airootfs/etc/caxolos/cmdline"
  sed -i '/^plymouth$/d' "$P/packages.x86_64"
  echo "SPLASH OFF build"
fi

# --- Task 4: boot to graphical target and enable SDDM (symlinks made here, zip-safe) ---
SYS="$P/airootfs/etc/systemd/system"; mkdir -p "$SYS"
ln -sfn /usr/lib/systemd/system/graphical.target "$SYS/default.target"
ln -sfn /usr/lib/systemd/system/sddm.service     "$SYS/display-manager.service"

# --- Task 5: NetworkManager replaces releng's systemd-networkd/resolved ---
find "$SYS" -type l \( -lname '*systemd-networkd*' -o -lname '*systemd-resolved*' -o -lname '*network1*' -o -lname '*resolve1*' \) -delete
rm -f "$P/airootfs/etc/resolv.conf"
mkdir -p "$SYS/multi-user.target.wants"
ln -sfn /usr/lib/systemd/system/NetworkManager.service            "$SYS/multi-user.target.wants/NetworkManager.service"
ln -sfn /usr/lib/systemd/system/NetworkManager-dispatcher.service "$SYS/dbus-org.freedesktop.nm-dispatcher.service"
# (NetworkManager-wait-online deliberately NOT enabled: it delays boot and nothing needs it)

# --- Task 5: PipeWire user services (global enable, explicit in case presets don't) ---
USR="$P/airootfs/etc/systemd/user"; mkdir -p "$USR/sockets.target.wants" "$USR/pipewire.service.wants"
ln -sfn /usr/lib/systemd/user/pipewire.socket        "$USR/sockets.target.wants/pipewire.socket"
ln -sfn /usr/lib/systemd/user/pipewire-pulse.socket  "$USR/sockets.target.wants/pipewire-pulse.socket"
ln -sfn /usr/lib/systemd/user/wireplumber.service    "$USR/pipewire.service.wants/wireplumber.service"

# --- Task 11: drop releng services that CaxolOS does not use or does not ship ---
# (systemd-time-wait-sync delays boot until NTP answers; the rest are Hyper-V tools,
# SSH, modem, smartcard, cloud-init, speech and mirror helpers.)
UNNEEDED=(sshd.service ModemManager.service dbus-org.freedesktop.ModemManager1.service
  iwd.service hv_fcopy_daemon.service hv_kvp_daemon.service hv_vss_daemon.service pcscd.socket
  livecd-talk.service livecd-alsa-unmuter.service choose-mirror.service
  systemd-time-wait-sync.service 'cloud-*.service')
for u in "${UNNEEDED[@]}"; do find "$SYS" -type l -name "$u" -delete; done

# --- Tasks 17-19: live user, locked root, installer files, no releng leftovers ---
A="$P/airootfs"
# live-only files (autologin, sudo/polkit, installer launcher, Calamares config + branding)
cp -a "$ROOT/live/." "$A/"
# releng leftovers CaxolOS does not use (root autologin on tty1, installer-guide scripts, SSH, networkd config, ...)
rm -rf "$A/etc/systemd/system/getty@tty1.service.d" "$A/root/.zlogin" "$A/root/.automated_script.sh" \
       "${A:?}/usr/local" "$A/etc/ssh" "$A/etc/motd" "$A/etc/systemd/network" "$A/etc/systemd/networkd.conf.d" \
       "$A/etc/systemd/resolved.conf.d" "$A/etc/systemd/system/systemd-networkd-wait-online.service.d" \
       "$A/etc/systemd/system/choose-mirror.service" "$A/etc/systemd/system/livecd-talk.service" \
       "$A/etc/systemd/system/livecd-alsa-unmuter.service"
rm -rf "$A/etc/systemd/system/cloud-init.target.wants" "$A/etc/systemd/system/sound.target.wants" \
       "$A/etc/systemd/system/network-online.target.wants"
echo caxolos > "$A/etc/hostname"
# accounts: root locked (releng ships an EMPTY root password), live user without password
cat > "$A/etc/passwd" <<'EOF'
root:x:0:0:root:/root:/bin/bash
liveuser:x:1000:1000:CaxolOS Live:/home/liveuser:/bin/bash
EOF
cat > "$A/etc/shadow" <<'EOF'
root:!*:14871::::::
liveuser::14871::::::
EOF
printf 'root:x:0:root\nwheel:x:998:liveuser\nliveuser:x:1000:\n' > "$A/etc/group"
printf 'root:!::root\nwheel:!::liveuser\nliveuser:!::\n' > "$A/etc/gshadow"
# file permissions: drop the removed releng entries, add ours
sed -i -E '/\/root\/\.automated_script\.sh|\/usr\/local\/bin\//d' "$P/profiledef.sh"
sed -i '/^file_permissions=(/a\
  ["/etc/gshadow"]="0:0:400"\
  ["/home/liveuser/Desktop/caxolos-installer.desktop"]="1000:1000:755"\
  ["/etc/sudoers.d/10-caxolos-live"]="0:0:440"\
  ["/usr/bin/caxolos-installer"]="0:0:755"\
  ["/usr/lib/caxolos/run-installer"]="0:0:755"\
  ["/usr/lib/caxolos/calamares-post"]="0:0:755"\
  ["/usr/lib/caxolos/limine-install"]="0:0:755"\
  ["/usr/lib/caxolos/write-os-release"]="0:0:755"' "$P/profiledef.sh"
bash -n "$P/profiledef.sh" || { echo "ERROR: profiledef.sh no longer parses"; exit 1; }

# --- Task 7: local AUR repo, listed before [core] in the build-time pacman.conf ---
REPO="${CAXOLOS_STATE:-/var/tmp/caxolos}/repo"
[ -f "$REPO/caxolos.db" ] || { echo "ERROR: $REPO/caxolos.db missing, run build-local-repo.sh first"; exit 1; }
grep -q '^\[core\]' "$P/pacman.conf" || { echo "ERROR: no [core] in releng pacman.conf"; exit 1; }
sed -i "/^\[core\]/i [caxolos]\nSigLevel = Optional TrustAll\nServer = file://$REPO\n" "$P/pacman.conf"

echo "profile ready: $P"
