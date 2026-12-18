#!/usr/bin/env bash
# Let group "wheel" set the power profile without sudo, so `ds mode` and the
# bar can (design-system/dskit/power.py). Run once with sudo.
#   - platform profile: fans and power limits
#   - the CPU's energy preference
# Undo: sudo ./power-access.sh --remove
set -euo pipefail
RULE=/etc/udev/rules.d/90-ds-power.rules
[ "$(id -u)" = 0 ] || { echo "run with sudo: sudo $0 $*" >&2; exit 1; }

if [ "${1-}" = --remove ]; then
    rm -f "$RULE"
    udevadm control --reload
    echo "removed (write access ends at the next reboot)"
    exit 0
fi

cat > "$RULE" <<'R'
# Let group wheel set the power profile without sudo (configs: packages/power-access.sh).
ACTION=="add|change", SUBSYSTEM=="platform-profile", RUN+="/bin/sh -c 'chgrp wheel /sys%p/profile && chmod g+w /sys%p/profile'"
ACTION=="add|change", SUBSYSTEM=="cpu", TEST=="cpufreq/energy_performance_preference", RUN+="/bin/sh -c 'chgrp wheel /sys%p/cpufreq/energy_performance_preference && chmod g+w /sys%p/cpufreq/energy_performance_preference'"
R
udevadm control --reload
udevadm trigger --action=change --subsystem-match=platform-profile --subsystem-match=cpu
udevadm settle
ls -l /sys/class/platform-profile/*/profile /sys/devices/system/cpu/cpufreq/policy0/energy_performance_preference
