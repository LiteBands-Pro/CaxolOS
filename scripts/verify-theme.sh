#!/usr/bin/env bash
# Tasks 14-16: run inside a logged-in CaxolOS Plasma session (live or installed).
# Prints what the running system actually uses, so nothing is assumed.
ok(){ printf '  %-34s %s\n' "$1" "$2"; }
echo "== fonts";   fc-match "JetBrainsMono Nerd Font"; fc-match "JetBrainsMono Nerd Font Mono"
echo "== config"
ok "ColorScheme"     "$(kreadconfig6 --file kdeglobals --group General --key ColorScheme)"
ok "AccentColor"     "$(kreadconfig6 --file kdeglobals --group General --key AccentColor)"
ok "LookAndFeelPackage" "$(kreadconfig6 --file kdeglobals --group KDE --key LookAndFeelPackage)"
ok "Splash theme"    "$(kreadconfig6 --file ksplashrc --group KSplash --key Theme)"
ok "Konsole profile" "$(kreadconfig6 --file konsolerc --group 'Desktop Entry' --key DefaultProfile)"
ok "Blur plugin"     "$(kreadconfig6 --file kwinrc --group Plugins --key blurEnabled)"
echo "== look-and-feel package visible to Plasma"; kpackagetool6 --type Plasma/LookAndFeel --list 2>&1 | grep -i caxolos || echo "  NOT LISTED"
echo "== ksplash test (shows the splash for a few seconds)"; timeout 5 ksplashqml org.caxolos.desktop --test 2>&1 | tail -3
echo "== panels as Plasma sees them"
qdbus6 org.kde.plasmashell /PlasmaShell org.kde.PlasmaShell.dumpCurrentLayoutJS 2>&1 | grep -E 'location|floating|hiding|lengthMode|opacity|addWidget' || echo "  could not dump layout"
