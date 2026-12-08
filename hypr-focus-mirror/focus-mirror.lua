-- focus-mirror: directional focus that carries the cursor with you.
--
-- Hyprland centers the cursor on keyboard focus changes. This module keeps
-- the cursor's relative position inside the old window and places it at the
-- same relative position inside the new one. On the movement axis the near
-- half reflects across the shared border (as if the border were a mirror),
-- so a cursor near the edge lands near the edge on the other side; the far
-- half keeps its position. The perpendicular axis always keeps position.
--
-- Requires the Hyprland Lua config (0.56+): uses hl.get_active_window(),
-- hl.get_cursor_pos(), hl.dsp.focus(), hl.dsp.window.move() and
-- hl.dsp.cursor.move().
--
-- Usage (in your hyprland.lua or a required module):
--
--   local fm = require("focus-mirror")
--   fm.setup()  -- binds HYPER + arrows by default
--
-- Or with your own binds:
--
--   local fm = require("focus-mirror")
--   hl.bind("SUPER + h", function() fm.focus("l") end)
--   hl.bind("SUPER + l", function() fm.focus("r") end)
--
-- Options for setup():
--   { prefix = "CTRL+SUPER+ALT", keys = { l = "left", r = "right", u = "up", d = "down" } }
-- Set keys.<dir> to nil/false to skip that bind.

local M = {}

local function clamp(v, lo, hi)
    return math.max(lo, math.min(hi, v))
end

local function rect(win)
    return { x = win.at.x, y = win.at.y, w = win.size.x, h = win.size.y }
end

-- Relative cursor position (0..1) inside a window rect.
local function rel_pos(rect_, cur)
    return clamp((cur.x - rect_.x) / rect_.w, 0, 1),
           clamp((cur.y - rect_.y) / rect_.h, 0, 1)
end

local function move_cursor(x, y)
    hl.dispatch(hl.dsp.cursor.move({ x = math.floor(x + 0.5), y = math.floor(y + 0.5) }))
end

-- Reflect the movement-axis fraction when the cursor sits in the half
-- facing the target window; otherwise keep it as-is.
local function map_axis(frac, direction, near_low, near_high)
    if direction == near_high and frac > 0.5 then return 1 - frac end
    if direction == near_low and frac < 0.5 then return 1 - frac end
    return frac
end

-- Focus in a direction ("l" | "r" | "u" | "d"), carrying the cursor's
-- relative position along. No-op when there is no window that way.
function M.focus(direction)
    local old = hl.get_active_window()
    local cur = hl.get_cursor_pos()

    hl.dispatch(hl.dsp.focus({ direction = direction }))

    local new = hl.get_active_window()
    if not new or not old or new.address == old.address then return end

    local rx, ry = rel_pos(rect(old), cur)
    rx = map_axis(rx, direction, "l", "r")
    ry = map_axis(ry, direction, "u", "d")
    local nr = rect(new)
    move_cursor(nr.x + rx * nr.w, nr.y + ry * nr.h)
end

-- Move the focused window ("l" | "r" | "u" | "d"), keeping the cursor's
-- relative position inside it. The same window travels (it swaps with the
-- neighbor), so unlike focus() the fractions are kept exactly – no mirror
-- reflection. The cursor is left alone when it started outside the window.
function M.move(direction)
    local old = hl.get_active_window()
    if not old then
        hl.dispatch(hl.dsp.window.move({ direction = direction }))
        return
    end
    local cur = hl.get_cursor_pos()
    local r = rect(old)
    local inside = cur.x >= r.x and cur.x < r.x + r.w
               and cur.y >= r.y and cur.y < r.y + r.h
    local rx, ry
    if inside then rx, ry = rel_pos(r, cur) end

    hl.dispatch(hl.dsp.window.move({ direction = direction }))

    if not inside then return end
    local new = hl.get_active_window()
    if not new or new.address ~= old.address then return end
    local nr = rect(new)
    move_cursor(nr.x + rx * nr.w, nr.y + ry * nr.h)
end

local DEFAULT_KEYS = { l = "left", r = "right", u = "up", d = "down" }

-- Bind HYPER + arrows (or your own prefix/keys) to mirrored focus.
function M.setup(opts)
    opts = opts or {}
    local prefix = opts.prefix or "CTRL+SUPER+ALT"
    local keys = opts.keys or DEFAULT_KEYS
    for dir, key in pairs(keys) do
        if key then
            hl.bind(prefix .. " + " .. key, function() M.focus(dir) end)
        end
    end
end

return M
