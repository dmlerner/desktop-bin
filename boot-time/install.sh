#!/usr/bin/env bash
# Boot-time tweaks (system drop-ins) and the boot-time logger (user timer). Safe to rerun.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
S() { SUDO_ASKPASS=~/.local/bin/sudo-askpass sudo -A "$@"; }
S install -D -m644 "$here/etc/influxdb.conf" /etc/systemd/system/influxdb.service.d/boot.conf
for u in apt-daily apt-daily-upgrade; do S install -D -m644 "$here/etc/apt-after-boot.conf" /etc/systemd/system/$u.service.d/boot.conf; done
S systemctl daemon-reload
mkdir -p ~/.config/systemd/user
command cp -f "$here"/boot-log.service "$here"/boot-log.timer ~/.config/systemd/user/ </dev/null
ln -sfn "$here/boot-log" ~/bin/boot-log
systemctl --user daemon-reload
systemctl --user enable --now boot-log.timer
