#!/bin/bash

# Don't stack multiple lockers (Super+L spam, lid-close + sleep double-fire, …)
if pidof hyprlock >/dev/null 2>&1; then
	exit 0
fi

# suspend message display
# source: https://faq.i3wm.org/question/5654/how-can-i-disable-notifications-when-the-screen-locks-and-enable-them-again-when-unlocking/
pkill -u "$USER" -USR1 dunst

# Lock the screen. hyprlock runs fingerprint + password concurrently from the
# moment it shows: touch the sensor any time, or type + Enter. Esc clears.
# Backgrounded (&) like swaylock -f before it: hypridle's before_sleep_cmd /
# lock_cmd must return immediately so suspend isn't delayed until unlock.
hyprlock &

# resume message display
pkill -u "$USER" -USR2 dunst
