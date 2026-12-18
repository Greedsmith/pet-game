#!/usr/bin/env bash
# M0 hands-on check: starts the strip the way the finished game should behave
# on Linux/X11, including the three things Godot can't do on its own yet:
# showing on every workspace, staying out of the dock and Alt-Tab, and never
# taking keyboard focus
# (applied from outside with tools/m0_x11_probe.py).
#
# Usage: tools/m0_try.sh [game options...]   e.g. tools/m0_try.sh --focus
# Quit from the strip: click the egg (bottom left) or right-click the ground,
# then "Quit". Or press Ctrl+C here.
set -u
cd "$(dirname "$0")/.."
GODOT="${GODOT:-../Godot_v4.7.2-stable_linux.x86_64}"
"$GODOT" --headless --path . --import >/dev/null 2>&1
"$GODOT" --path . --audio-driver Dummy -- "$@" &
pid=$!
trap 'kill "$pid" 2>/dev/null' INT TERM
wid=""
for _ in $(seq 1 50); do
	for id in $(xwininfo -root -tree 2>/dev/null | awk '/Mytho/ {print $1}'); do
		if xprop -id "$id" _NET_WM_PID 2>/dev/null | grep -q "= $pid\$"; then wid="$id"; break 2; fi
	done
	sleep 0.2
done
if [ -n "$wid" ]; then
	python3 -I tools/m0_x11_probe.py "$wid" --sticky --skip-taskbar --no-focus >/dev/null
	echo "Strip running (window $wid): on every workspace, hidden from the dock and Alt-Tab, never takes focus."
else
	echo "Couldn't find the strip's X11 window; it runs without the workspace, dock and focus fixes."
fi
wait "$pid"
