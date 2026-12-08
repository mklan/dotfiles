#!/usr/bin/env sh
# focus-mirror — directional focus that carries the cursor with you.
#
# Hyprland centers the cursor on keyboard focus changes. This script keeps
# the cursor's relative position inside the old window and places it at the
# same relative position inside the new one. On the movement axis the near
# half reflects across the shared border (as if the border were a mirror),
# so a cursor near the edge lands near the edge on the other side; the far
# half keeps its position. The perpendicular axis always keeps position.
#
# Works with both hyprland.conf and the Lua config (dispatches go through
# `hyprctl eval`, which the Lua config manager requires).
#
# Usage: focus-mirror.sh {l|r|u|d}
#
# Bind it (hyprland.conf):
#   bind = CTRL_SUPER_ALT, left,  exec, /path/to/focus-mirror.sh l
#   bind = CTRL_SUPER_ALT, right, exec, /path/to/focus-mirror.sh r
#   bind = CTRL_SUPER_ALT, up,    exec, /path/to/focus-mirror.sh u
#   bind = CTRL_SUPER_ALT, down,  exec, /path/to/focus-mirror.sh d
#
# Bind it (Lua config):
#   hl.bind("CTRL+SUPER+ALT + left",  hl.dsp.exec_cmd("/path/to/focus-mirror.sh l"))
#
# Deps: hyprctl, jq

set -eu

if [ $# -ne 1 ]; then
    echo "usage: focus-mirror.sh {l|r|u|d}" >&2
    exit 1
fi
dir="$1"

case "$dir" in
    l|r|u|d) ;;
    *) echo "focus-mirror: direction must be one of l r u d, got '$dir'" >&2; exit 1 ;;
esac

command -v hyprctl >/dev/null || { echo "focus-mirror: hyprctl not found" >&2; exit 1; }
command -v jq >/dev/null || { echo "focus-mirror: jq not found" >&2; exit 1; }

eval_lua() {
    hyprctl eval "$1" >/dev/null
}

old_addr="$(hyprctl -j activewindow | jq -r '.address')"
[ "$old_addr" = "null" ] && exit 0 # no active window

old_at="$(hyprctl -j activewindow | jq -r '"\(.at[0]) \(.at[1]) \(.size[0]) \(.size[1])"')"
cur="$(hyprctl -j cursorpos | jq -r '"\(.x) \(.y)"')"

eval_lua "hl.dispatch(hl.dsp.focus({direction=\"$dir\"}))"

new_json="$(hyprctl -j activewindow)"
new_addr="$(printf '%s' "$new_json" | jq -r '.address')"
[ "$new_addr" = "$old_addr" ] && exit 0 # no window that way

# shellcheck disable=SC2086
set -- $old_at; ox=$1; oy=$2; ow=$3; oh=$4
# shellcheck disable=SC2086
set -- $cur; cx=$1; cy=$2
nx="$(printf '%s' "$new_json" | jq -r '.at[0]')"
ny="$(printf '%s' "$new_json" | jq -r '.at[1]')"
nw="$(printf '%s' "$new_json" | jq -r '.size[0]')"
nh="$(printf '%s' "$new_json" | jq -r '.size[1]')"

pos="$(jq -n \
    --argjson ox "$ox" --argjson oy "$oy" --argjson ow "$ow" --argjson oh "$oh" \
    --argjson cx "$cx" --argjson cy "$cy" \
    --argjson nx "$nx" --argjson ny "$ny" --argjson nw "$nw" --argjson nh "$nh" \
    --arg dir "$dir" '
    def clamp(v): if v < 0 then 0 elif v > 1 then 1 else v end;
    def map_axis(frac; d; low; high):
        if d == high and frac > 0.5 then 1 - frac
        elif d == low and frac < 0.5 then 1 - frac
        else frac end;
    ($cx - $ox) / $ow | clamp(.) as $rx0
    | ($cy - $oy) / $oh | clamp(.) as $ry0
    | map_axis($rx0; $dir; "l"; "r") as $rx
    | map_axis($ry0; $dir; "u"; "d") as $ry
    | "\(($nx + $rx * $nw) | round) \(($ny + $ry * $nh) | round)"
    ' -r)"

# shellcheck disable=SC2086
set -- $pos
eval_lua "hl.dispatch(hl.dsp.cursor.move({x=$1,y=$2}))"
