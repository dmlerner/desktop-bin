# desktop-bin

Hand-written desktop daemons that used to live only in `~/bin` + `~/.config/systemd/user` (DRIV-tk5ko4).
- `bin/jabra-batteryd` (+ `jabra-battery` CLI): Jabra battery status, writes `~/.cache/jabra-battery`.
- `bin/mic-autoselect`: sets the PulseAudio default source/sink; reads the Jabra cache.
- `systemd/*.service`, `install-units.sh`: symlinks the scripts into `~/bin`, copies the units, enables them.
Related Jabra audio-watch lives in `~/.local/share/jabra-battery/` (not yet moved).
- `gpu-rgb-off/`: keeps the Gigabyte GTX 1080 Ti's RGB LED dark (todo hkkv, 2026-12-03). `install.sh` puts OpenRGB 0.9
  in `/opt/openrgb` (1.x AppImages need glibc 2.38; this is 22.04) and enables the root unit `gpu-rgb-off.service`,
  which sets the card (I2C `/dev/i2c-1` addr 0x47, "RGB Fusion GPU") to Direct mode, color 000000, at boot and after
  every suspend/hibernate resume. Root because I2C needs it (no udev rules). To turn the light back on:
  `sudo systemctl disable gpu-rgb-off` and power-cycle, or run `/opt/openrgb/AppRun -d 0 -m 'Spectrum Cycle'` as root.
- `build-speed/`: machine-wide Rust and Gradle build settings: shared sccache server, `~/.cargo/config.toml`,
  `~/.gradle/gradle.properties`, cargo-nextest (todo vyce, 2026-12-29). `install.sh`; numbers in its README.
- `boot-time/`: boot tweaks and boot-time logging (todo 4zfq). `install.sh` adds drop-ins (InfluxDB no longer holds up
  boot; catch-up apt runs wait for boot to finish) and a user timer running `boot-log`, which appends each boot to
  `~/.local/share/boot-time/boots.csv` and files a Claude todo when the login screen is much slower than usual.
  `boot-log show` prints it; `reboot-plan.md` has what is left. `dexcom-glucose.service` is disabled (not in use).
