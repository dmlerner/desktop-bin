#!/usr/bin/env bash
# Install/refresh this project's user units (jabra-batteryd mic-autoselect). Safe to rerun: copies systemd/*.service to
# ~/.config/systemd/user, enables them and starts any that are not running (never restarts a live one).
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
units=(jabra-batteryd mic-autoselect)
mkdir -p ~/.config/systemd/user ~/bin
# The daemons run from ~/bin, which holds symlinks to bin/ here.
for f in jabra-batteryd jabra-battery mic-autoselect; do ln -sfn "$here/bin/$f" ~/bin/$f; done
for u in "${units[@]}"; do command cp -f "$here/systemd/$u.service" ~/.config/systemd/user/ </dev/null; done
systemctl --user daemon-reload
for u in "${units[@]}"; do systemctl --user enable --now "$u.service"; done
