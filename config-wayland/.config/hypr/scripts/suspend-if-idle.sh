#!/usr/bin/env bash
# suspend-if-idle.sh – hypridle suspend-stage guard.
#
# hypridle only sees local input idle + dbus idle-inhibitors. SSH sessions and
# headless work (agents, builds, downloads) are invisible to it, so a bare
# `systemctl suspend` would freeze the machine mid-task. Dim/lock/DPMS are
# harmless to work in progress – only suspend stalls it – so this wraps just
# the suspend listener.
#
# Suspend is skipped while:
#   1. an SSH connection shows recent traffic (either direction – covers the
#      local `ssh` client on any port and a possible future `sshd` server).
#      Measured with the socket's lastsnd/lastrcv timers from `ss -ti`, so
#      *leftover* sessions (dead TCP, parked shells, utmp ghosts) do NOT
#      veto: no traffic, no veto. Deliberately NOT based on `who` (ghosts
#      linger) or on process existence (a hung ssh client has no socket).
#      mosh needs no veto – it roams across suspend by design and remote work
#      continues either way.
#   2. someone holds a systemd *block* inhibitor for sleep/idle/shutdown
#      (the native "do not disturb" mechanism – an agent can self-protect with
#      `systemd-inhibit --what=sleep:idle …`),
#   3. the machine is busy (1-min load above half the thread count).
#
# Companion hygiene: ServerAliveInterval/CountMax in ~/.ssh/config reaps dead
# connections within minutes, so half-open leftovers can't accumulate.
#
# DRY_RUN=1 prints the decision without suspending (for testing).
# SSH_ALIVE_MS overrides the traffic-freshness window (default 900000 = 15 min).

NOTIFY=notify-send
SSH_ALIVE_MS=${SSH_ALIVE_MS:-900000}

skip() {
    echo "suspend-if-idle: skipping suspend: $1" >&2
    $NOTIFY -u low "Suspend skipped" "$1" 2>/dev/null || true
    exit 0
}

# 1. SSH sockets (client `ssh` on any port, server `sshd`) with recent traffic.
# Per-socket one-shot: lastsnd/lastrcv = ms since data was sent/received.
while read -r snd rcv; do
    # Missing counters (old kernel) = cannot measure -> assume active (safe).
    if [ "$snd" -lt 0 ] || [ "$rcv" -lt 0 ] \
        || [ "$snd" -lt "$SSH_ALIVE_MS" ] || [ "$rcv" -lt "$SSH_ALIVE_MS" ]; then
        skip "active SSH connection (last traffic ${snd}ms sent / ${rcv}ms received ago)"
    fi
done < <(ss -Htinp state established 2>/dev/null | awk '
    /^[^\t ]/ { want = ($0 ~ /users:\(\("(ssh|sshd)/) }
    want && /^[ \t]/ {
        s = -1; r = -1
        if (match($0, /lastsnd:[0-9]+/)) s = substr($0, RSTART + 8, RLENGTH - 8) + 0
        if (match($0, /lastrcv:[0-9]+/)) r = substr($0, RSTART + 8, RLENGTH - 8) + 0
        print s, r
        want = 0
    }')

# 2. systemd block inhibitor for sleep/idle/shutdown.
if systemd-inhibit --list --mode=block --no-legend 2>/dev/null | grep -Eqw 'sleep|idle|shutdown'; then
    skip "sleep/idle inhibitor held ($(systemd-inhibit --list --mode=block --no-legend 2>/dev/null | head -1 | awk '{print $1}'))"
fi

# 3. Machine is busy.
LOAD1=$(awk '{print $1}' /proc/loadavg)
THRESHOLD=$(( $(nproc) / 2 ))
if awk "BEGIN {exit !( $LOAD1 > $THRESHOLD )}"; then
    skip "system busy (load $LOAD1 > $THRESHOLD)"
fi

if [ -n "$DRY_RUN" ]; then
    echo "suspend-if-idle: idle and clear – would suspend now"
    exit 0
fi

exec systemctl suspend
