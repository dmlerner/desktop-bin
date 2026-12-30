# Desktop boot: changes that need a reboot (2026-12-29, todo 4zfq)

Baseline, boot of 2026-12-23: login screen about 54 s after power-on; "startup finished" 136 s
(firmware 17, loader 1, kernel 11, userspace 106).

## Recommendation

Reboot whenever convenient, to measure the changes already made. Don't do the rest unless the login
screen starts to feel slow: each saves a few seconds at most.

## 1. Measure the changes already made (just reboot)

Expected: "startup finished" drops by about 18 s (InfluxDB and Dexcom no longer hold it up). The login
screen should stay near 54 s. Check with `boot-log show` and `systemd-analyze critical-chain`.

## 2. Where the wait before the login screen actually goes (24.4 s of userspace)

Measured from the 2026-12-23 boot (`systemd-analyze plot` saved to `~/.local/share/boot-time/boot-2026-12-23.svg`,
cross-checked against `journalctl -b _PID=1 -o short-monotonic`; kernel finishes at 11.29 s, `gdm.service` starts at 35.67 s):

| Step (monotonic) | Wall time | What runs |
|---|---|---|
| 11.29 -> 16.92 s | 5.63 s | Early systemd setup up to `local-fs-pre.target` |
| 17.09 -> 20.84 s | 3.75 s | `systemd-udev-settle.service` (deprecated; pulled in by `zfs-load-module` and `zfs-import-cache`) |
| 20.87 -> 28.07 s | 7.20 s | `zfs-import-cache.service` (imports `tank`, the 7-HDD RAIDZ2) |
| 28.07 -> 29.10 s | 1.04 s | `zfs-mount.service` (overlaps `zfs-volume-wait`, 0.34 s) |
| 29.11 -> 30.84 s | 1.73 s | `snapd.mounts.target`: all 66 snap mounts run **in parallel** (29.38 -> 30.78 s, 1.40 s wall time) |
| 30.89 -> 31.67 s | 0.78 s | `apparmor.service` |
| 31.68 -> 32.76 s | 1.08 s | `snapd.apparmor.service` (121 profiles) |
| 32.83 -> 34.28 s | 1.45 s | `dbus.service` (parallel with `avahi`, `bluetooth`, `udisks2`, `logind`, etc.) |
| 34.29 -> 35.01 s | 0.72 s | `NetworkManager.service` |
| 35.11 -> 35.67 s | 0.56 s | `gdm.service` |

Note: `systemd-analyze critical-chain gdm.service` prints a misleading `run-docker-netns-default.mount @1min 8.068s`
under `local-fs.target @19.557s`; Docker created that mount after boot and it did not delay the login screen.

### Snap audit (`snap list --all`: 39 active / 5.94 GB, 27 disabled old revisions / 4.96 GB)

- **Boot-time impact is small:** `systemd-analyze blame` sums to 62.3 s across 66 snap mounts, but they mount in
  parallel in **1.40 s** wall time, plus 1.08 s for `snapd.apparmor.service`. Cleaning snaps saves **disk space (~5 GB)**,
  not much boot time (likely under 1 s).
- **Orphaned runtimes (zero plugs connected, zero AppArmor profiles):** `gnome-42-2204` (2 revs, 1.11 GB) and
  `mesa-core20` (2 revs, 117 MB). Safe to remove whenever you want the space.
- **Unused-looking app candidates (confirm before removing):**
  - `ghidra` (2 revs, 1.53 GB, last real file 2023-12-22)
  - `picasa-snap` stack (last real file 2024-11-11, 425 MB Wine data in `~/snap/picasa-snap`; drags in
    `wine-platform-5-stable`, `wine-platform-runtime`, `gnome-3-28-1804`: 1.23 GB across 5 revs, plus `core18` if
    `postman` is also removed)
  - `rpi-imager` (2 revs, 388 MB; `/usr/bin/rpi-imager` is already installed natively)
  - `postman` (2 revs, 366 MB, last real file 2024-09-20)
  - `djv` (1 rev, 90 MB, last real file 2025-12-20; only consumer of `core`, 2 revs, 222 MB)
  - `bashtop` (1 rev, 23 MB, last real file 2023-09-02; superseded by `bpytop`)
- **Keep:** `thunderbird` (active profile `~/.thunderbird/bqgclsu3.default-release` updated 2026-12-22), `firefox`
  (apt wrapper points to snap), `cups` (running daemon, required by `chromium`), `tailscale`, `tautulli`, `nvim`
  (37 bash history hits), `bpytop` (last used 2026-08-15, 8 history hits), `glow` (2026-07-15), and `chromium`
  (`~/snap/chromium` updated 2026-12-16). Also `refresh.retain` is already at the minimum default (`2`), so
  removing disabled revisions individually only clears space until the next refresh.

### ZFS and `systemd-udev-settle`

- `zfs-import-cache.service` (7.20 s) + `systemd-udev-settle.service` (3.75 s) are 45% of pre-login userspace.
- Risk: touching ZFS import order or masking `systemd-udev-settle` can leave `tank` unmounted for Plex and Docker,
  or race pool import. Not worth it unless the 54 s login screen starts to bother you.

## 3. BIOS (Gigabyte Z370 AORUS Gaming WIFI, F15)

Firmware was 17 s on the last boot (65 to 122 s on earlier logged boots). "Fast Boot" might save a few
seconds, but it can stop a USB keyboard working in the BIOS or ZFSBootMenu, so I'd leave it off.
If you are in the BIOS anyway for XMP (todo gst8), the first boot afterwards may be slower once.

## Looked at and left alone

- Docker (51 s): runs Home Assistant, so it should start at boot. It doesn't delay the login screen.
- InfluxDB's 946 shards (about 67 s to load): merging them means rewriting 5.5 GB of history.
  It now loads in the background instead.
- Kernel (11 s) and boot loader (1 s): little to gain.

## Undo

- Dexcom stack back: `sudo systemctl enable --now dexcom-glucose` (data is in `~/dexcom-data`).
- InfluxDB, apt: delete the `boot.conf` drop-in under `/etc/systemd/system/<unit>.service.d/`, then
  `sudo systemctl daemon-reload`.
