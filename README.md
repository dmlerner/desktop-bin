# desktop-bin

Hand-written desktop daemons that used to live only in `~/bin` + `~/.config/systemd/user` (DRIV-tk5ko4).
- `bin/jabra-batteryd` (+ `jabra-battery` CLI): Jabra battery status, writes `~/.cache/jabra-battery`.
- `bin/mic-autoselect`: sets the PulseAudio default source/sink; reads the Jabra cache.
- `systemd/*.service`, `install-units.sh`: symlinks the scripts into `~/bin`, copies the units, enables them.
Related Jabra audio-watch lives in `~/.local/share/jabra-battery/` (not yet moved).
