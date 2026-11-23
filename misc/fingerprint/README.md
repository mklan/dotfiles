# Fingerprint (Goodix MOC) + screen lock

## deps

Stock `fprintd` + `libfprint` (upstream `goodixmoc` driver, no AUR needed):

```
sudo pacman -S fprintd libfprint
```

## setup

`fprintd-enroll` and scan your right index finger.

`fprintd-verify` to verify (press the sensor, don't just rest on it).

Check enrollment: `fprintd-list "$USER"` should show `right-index-finger`.

## screen lock: fingerprint AND password, at the same time

The locker is **hyprlock** (`~/.config/hypr/scripts/lock.sh`, Super+L,
config in `~/.config/hypr/hyprlock.conf`). Unlike swaylock — which only starts
PAM when you press Enter, so the sensor could never listen first — hyprlock
verifies the fingerprint natively from the moment the lock screen shows,
while the password field stays live in parallel:

- touch the sensor any time → unlocks, nothing to press first
- type password + Enter → unlocks, no fingerprint stage in between
- Esc clears the password field (hyprlock built-in)
- failed scans just show a message; the password field is always available,
  so there is no attempt limit to configure — fallback is inherent

Palette comes live from pywal (`source = ~/.cache/wal/colors-hyprland.conf`
at the top of `hyprlock.conf`), so theme switches apply on the next lock.

Setup:

```
sudo pacman -S hyprlock
cat /etc/pam.d/hyprlock   # check what the package shipped
```

Password goes through PAM service `hyprlock`; fingerprint bypasses PAM
entirely (hyprlock talks to fprintd over D-Bus). If password unlock doesn't
work with the shipped file, install the staged password-first stack:

```
sudo install -m 644 ~/dotfiles/misc/fingerprint/hyprlock.pam /etc/pam.d/hyprlock
```

(`swaylock.pam` in this folder is the legacy swaylock setup, kept for
reference — same password-first idea, but swaylock's Enter-gated PAM means
the sensor only listens after Enter there.)

Note: only `swaylock` was changed on purpose — `sudo`/login keep the
system `system-auth` stack untouched.

If the sensor stops matching after suspend, re-enroll that finger
(`fprintd-delete` + `fprintd-enroll`) — a stale template reads as
"fingerprint AND then password" because every scan fails into the fallback.

## lid close → lock

Closing the lid suspends via logind (`HandleLidSwitch=suspend`, the default).
`~/.config/hypr/hypridle.conf` sets

```
before_sleep_cmd = ~/.config/hypr/scripts/lock.sh
```

so the locker is up before sleep finishes — opening the lid shows the same
swaylock as Super+L. `lock.sh` refuses to stack a second instance
(`pidof swaylock` guard) since suspend + `lock_cmd` can both fire.

After editing `hypridle.conf`: `systemctl --user restart hypridle`.

Verify: close the lid a few seconds, reopen → lock screen is showing.
