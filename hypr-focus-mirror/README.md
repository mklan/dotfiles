# hypr-focus-mirror

Directional window focus for Hyprland that carries your cursor with you
instead of centering it. Works with both `hyprland.conf` and the Lua config.

- The cursor's relative position inside the old window is kept in the new one.
- On the movement axis the **near half reflects across the shared border**
  (as if the border were a mirror): near the edge → lands near the edge on
  the other side. The far half keeps its position.
- The perpendicular axis always keeps its position.
- No-op when there is no window in that direction.

## Install

```sh
./install.sh   # copies focus-mirror.sh to ~/.local/bin
```

Requires `hyprctl` and `jq` on PATH.

## Usage

```
focus-mirror.sh {l|r|u|d}
```

Bind it in `hyprland.conf`:

```ini
bind = CTRL_SUPER_ALT, left,  exec, focus-mirror.sh l
bind = CTRL_SUPER_ALT, right, exec, focus-mirror.sh r
bind = CTRL_SUPER_ALT, up,    exec, focus-mirror.sh u
bind = CTRL_SUPER_ALT, down,  exec, focus-mirror.sh d
```

Or in the Lua config (`hl.bind` with `exec_cmd`, since plain `dispatch`
does not survive the Lua config manager):

```lua
local fm = "focus-mirror.sh "  -- absolute path or ~/.local/bin on PATH
hl.bind("CTRL+SUPER+ALT + left",  hl.dsp.exec_cmd(fm .. "l"))
hl.bind("CTRL+SUPER+ALT + right", hl.dsp.exec_cmd(fm .. "r"))
hl.bind("CTRL+SUPER+ALT + up",    hl.dsp.exec_cmd(fm .. "u"))
hl.bind("CTRL+SUPER+ALT + down",  hl.dsp.exec_cmd(fm .. "d"))
```

## How it works

Before focusing, the script records the cursor position as fractions (0–1)
of the active window's rect (`hyprctl -j activewindow` + `cursorpos`). It
then focuses via `hyprctl eval 'hl.dispatch(hl.dsp.focus(...))'` and places
the cursor at the same fractions of the new window via
`hl.dsp.cursor.move`. All dispatching goes through `hyprctl eval`, which is
what the Lua config manager requires.

A pure-Lua variant (`focus-mirror.lua`, zero subprocess overhead) is
included for Lua-config users who prefer a `require()`-able module — see
the header comment in that file.

## License

GPL-3.0-or-later, same as the dotfiles this grew out of.
