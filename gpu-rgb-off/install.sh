#!/usr/bin/env bash
# Install OpenRGB 0.9 (last release whose AppImage runs on Ubuntu 22.04's glibc 2.35; 1.x needs glibc 2.38) to
# /opt/openrgb and enable gpu-rgb-off.service, which blacks out the GPU LED at boot and after every resume.
# Safe to rerun. Needs sudo (I2C access is root-only; no udev rules installed on purpose).
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
url=https://codeberg.org/OpenRGB/OpenRGB/releases/download/release_0.9/OpenRGB_0.9_x86_64_b5f46e3.AppImage
if [ ! -x /opt/openrgb/AppRun ]; then
  tmp="$(mktemp -d)"
  curl -fsSL -o "$tmp/openrgb.AppImage" "$url"
  chmod +x "$tmp/openrgb.AppImage"
  (cd "$tmp" && ./openrgb.AppImage --appimage-extract >/dev/null)
  sudo mkdir -p /opt
  sudo mv "$tmp/squashfs-root" /opt/openrgb
  sudo chown -R root:root /opt/openrgb
fi
sudo install -m 644 "$here/gpu-rgb-off.service" /etc/systemd/system/gpu-rgb-off.service
sudo systemctl daemon-reload
sudo systemctl enable gpu-rgb-off.service
sudo systemctl start gpu-rgb-off.service
