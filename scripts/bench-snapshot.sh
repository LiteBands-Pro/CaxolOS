#!/usr/bin/env bash
# Run in a logged-in Plasma session, 2 minutes after login. Compare outputs between builds.
echo "== boot";        systemd-analyze 2>&1
echo "== memory MiB";  free -m
echo "== swap";        swapon --show; zramctl 2>/dev/null
echo "== swappiness";  cat /proc/sys/vm/swappiness
echo "== zswap";       cat /sys/module/zswap/parameters/enabled 2>/dev/null
echo "== schedulers";  grep . /sys/block/*/queue/scheduler /sys/block/*/queue/rotational 2>/dev/null
echo "== baloo";       pgrep -a baloo || echo "no baloo process"
echo "== kde config"
for k in "kdeglobals KDE AnimationDurationFactor" "kwinrc Plugins blurEnabled" "kwinrc Plugins contrastEnabled"; do
  read -r f g key <<<"$k"; echo "$key=$(kreadconfig6 --file "$f" --group "$g" --key "$key" 2>/dev/null)"
done
echo "== failed units"; systemctl --failed --no-legend; systemctl --user --failed --no-legend
