#!/usr/bin/env bash
# Install/refresh the machine-wide build speedups: sccache + mold (apt), cargo-nextest (pinned release),
# ~/.cargo/config.toml, ~/.gradle/gradle.properties and the sccache server unit. Safe to rerun; never
# restarts a running server. See README.md.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
NEXTEST=0.9.154
NEXTEST_SHA=4168dffaa1d41dd9490c7027e4f59fe654d0a139cebcc96bf418d42c7c4b0e31

dpkg -s sccache mold >/dev/null 2>&1 || sudo apt-get install -y --no-install-recommends sccache mold

if [[ "$(cargo-nextest nextest --version 2>/dev/null | awk 'NR==1{print $2}')" != "$NEXTEST" ]]; then
  tmp="$(mktemp -d)"
  tgz="cargo-nextest-$NEXTEST-x86_64-unknown-linux-gnu.tar.gz"
  curl -fsSL -o "$tmp/$tgz" "https://github.com/nextest-rs/nextest/releases/download/cargo-nextest-$NEXTEST/$tgz"
  echo "$NEXTEST_SHA  $tmp/$tgz" | sha256sum -c --quiet
  tar -xzf "$tmp/$tgz" -C ~/.cargo/bin cargo-nextest
fi

# Refuse to replace a real file somebody put there by hand.
link() {
  mkdir -p "$(dirname "$2")"
  if [[ -e "$2" && ! -L "$2" ]]; then echo "$2 exists and is not a symlink: merge it into $1 first" >&2; exit 1; fi
  ln -sfn "$1" "$2"
}
link "$here/sccache-config" ~/.config/sccache/config
command cp -f "$here/sccache.service" ~/.config/systemd/user/ </dev/null
systemctl --user daemon-reload
systemctl --user enable --now sccache.service
# After the server, so no cargo run auto-starts a stray one.
link "$here/rustc-sccache" ~/.local/bin/rustc-sccache
link "$here/cargo-config.toml" ~/.cargo/config.toml
link "$here/gradle.properties" ~/.gradle/gradle.properties
