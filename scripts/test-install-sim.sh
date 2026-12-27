#!/bin/bash
# Simulates the Calamares file steps on a tree built from the real releng profile + CaxolOS overlay:
# unpackfs (rsync with the shipped exclude list) -> removeuser -> users -> calamares-post, then asserts.
set -uo pipefail
P=${1:?profile dir}; W=$(mktemp -d); S=$W/sfs; T=$W/target; fail=0
ok(){ echo "PASS  $*"; }; no(){ echo "FAIL  $*"; fail=1; }
cp -a "$P/airootfs" "$S"; mkdir -p "$T"
# what packages/mkarchiso add that matters here: zen kernel dir, mkinitcpio.conf, login.defs, sudo; /boot emptied
mkdir -p "$S/usr/lib/modules/6.99.1-zen1-1-zen" "$S/boot" "$S/etc/sudoers.d"
echo linux-zen > "$S/usr/lib/modules/6.99.1-zen1-1-zen/pkgbase"; echo KERNEL > "$S/usr/lib/modules/6.99.1-zen1-1-zen/vmlinuz"
echo 'HOOKS=(base udev)' > "$S/etc/mkinitcpio.conf"; cp /etc/login.defs "$S/etc/login.defs"
chown -R 1000:1000 "$S/home/liveuser"
# unpackfs
rsync -aHAXSr --exclude-from="$P/airootfs/etc/calamares/live-only.list" "$S/" "$T/" || no "rsync"
mkdir -p "$T/dev" "$T/var/mail"; mknod -m666 "$T/dev/null" c 1 3 2>/dev/null; ln -sf /bin/bash "$T/bin-bash-test" 2>/dev/null; rm -f "$T/bin-bash-test"
# removeuser, then users module equivalent
userdel --root "$T" -f -r liveuser 2>&1 | sed 's/^/      userdel: /'
groupadd --root "$T" wheel; useradd --root "$T" -m -G wheel -s /bin/bash alice 2>&1 | sed 's/^/      useradd: /'
echo 'alice:$6$x$y' | chpasswd --root "$T" -e 2>&1 | sed 's/^/      chpasswd: /'
echo "--- calamares-post"; bash "$P/airootfs/usr/lib/caxolos/calamares-post" "$T"; echo "post exit=$?"
echo "--- assertions"
for f in etc/sddm.conf.d/50-caxolos-live-autologin.conf etc/sudoers.d/10-caxolos-live etc/polkit-1/rules.d/49-caxolos-live.rules \
  etc/mkinitcpio.conf.d/archiso.conf etc/systemd/system/pacman-init.service etc/systemd/system/etc-pacman.d-gnupg.mount \
  etc/systemd/system/multi-user.target.wants/pacman-init.service etc/systemd/journald.conf.d/volatile-storage.conf \
  etc/systemd/logind.conf.d/do-not-suspend.conf etc/systemd/system-generators/systemd-gpt-auto-generator etc/calamares etc/xdg/kscreenlockerrc etc/xdg/powerdevilrc \
  usr/share/calamares/branding/caxolos usr/bin/caxolos-installer usr/lib/caxolos/run-installer \
  usr/share/applications/caxolos-installer.desktop usr/share/polkit-1/actions/io.caxolos.installer.policy home/liveuser; do
  [ -e "$T/$f" ] || [ -L "$T/$f" ] && no "present in installed system: /$f" || ok "absent: /$f"; done
for f in etc/mkinitcpio.conf.d/99-caxolos.conf etc/sddm.conf.d/10-wayland.conf \
  etc/xdg/kdeglobals etc/pacman.d/hooks/caxolos-os-release.hook etc/pacman.d/hooks/50-caxolos-plymouth.hook usr/share/icons/CaxolOS-Dark/index.theme \
  usr/share/plasma/look-and-feel/org.caxolos.desktop/metadata.json etc/systemd/system/display-manager.service etc/systemd/system/multi-user.target.wants/NetworkManager.service \
  etc/caxolos/cmdline usr/lib/caxolos/limine-install etc/pacman.d/hooks/60-caxolos-limine.hook etc/sysctl.d/99-caxolos.conf boot/vmlinuz-linux-zen etc/mkinitcpio.d/linux-zen.preset home/alice; do
  [ -e "$T/$f" ] || [ -L "$T/$f" ] && ok "present: /$f" || no "MISSING in installed system: /$f"; done
grep -q liveuser "$T/etc/passwd" "$T/etc/shadow" "$T/etc/group" "$T/etc/gshadow" && no "liveuser still in account files" || ok "liveuser gone from passwd/shadow/group/gshadow"
grep -q '^root:[!*]' "$T/etc/shadow" && ok "root locked" || no "root not locked"
[ -z "$(awk -F: '$2==""' "$T/etc/shadow")" ] && ok "no empty password fields" || no "empty password field"
grep -rqi 'autologin' "$T/etc/sddm.conf.d" "$T/etc/sddm.conf" 2>/dev/null && no "autologin config left" || ok "no SDDM autologin config"
grep -q "archiso" "$T/etc/mkinitcpio.d/linux-zen.preset" && no "preset still archiso" || ok "preset is the standard one"
grep -q "^PRESETS=('default')" "$T/etc/mkinitcpio.d/linux-zen.preset" && ok "preset PRESETS=default" || no "preset content"
cmp -s "$T/boot/vmlinuz-linux-zen" "$S/usr/lib/modules/6.99.1-zen1-1-zen/vmlinuz" && ok "kernel restored to /boot" || no "kernel"
grep -q '^root:/bin/bash\|root:x:0:0:root:/root:/bin/bash' "$T/etc/passwd" && ok "root shell is bash" || no "root shell"
# negative controls: the guard must fail on a leak / empty password
cp -a "$T" "$W/neg"; cp "$S/etc/sudoers.d/10-caxolos-live" "$W/neg/etc/sudoers.d/"; bash "$P/airootfs/usr/lib/caxolos/calamares-post" "$W/neg" >/dev/null 2>&1 && no "guard missed leaked sudoers" || ok "guard fails on leaked live sudoers"
rm "$W/neg/etc/sudoers.d/10-caxolos-live"; sed -i 's/^alice:[^:]*:/alice::/' "$W/neg/etc/shadow"; bash "$P/airootfs/usr/lib/caxolos/calamares-post" "$W/neg" >/dev/null 2>&1 && no "guard missed empty password" || ok "guard fails on empty password"
echo "--- installed-vs-live file diff (top-level counts)"; echo "live files: $(find "$S" | wc -l)  installed: $(find "$T" | wc -l)"
rm -f "$T/dev/null"; rm -rf "$W"; exit $fail
