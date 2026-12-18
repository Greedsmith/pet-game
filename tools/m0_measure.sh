#!/usr/bin/env bash
# M0 measurements (technical design §7, §12). Launches the strip once per
# variant, then records what the window reports about itself, X11 facts
# (stacking, focus hint, click region), idle CPU and memory, and a PNG of what
# the strip drew. The strip opens on your screen for each run, then closes.
#
# Usage: tools/m0_measure.sh [seconds] [variant...]
#   seconds   CPU sampling time per run (default 30)
#   variants  x11-compat (default set: x11-compat x11-forward wayland-compat)
#             x11-forward, wayland-compat, wayland-forward, x11-compat-windowed
# Output goes to $M0_OUT (default: a new temporary folder; its path is printed).
# Extra game options for every run go in $M0_ARGS, e.g. M0_ARGS="--fps=10 --low-cpu".
# Extra engine options go in $M0_ENGINE_ARGS, e.g. M0_ENGINE_ARGS="--audio-driver Dummy".
# Set M0_BASELINE=0 to skip the compositor baseline.
set -u
cd "$(dirname "$0")/.."
GODOT="${GODOT:-../Godot_v4.7.2-stable_linux.x86_64}"
SAMPLE="${1:-30}"
shift || true
if [ "$#" -gt 0 ]; then VARIANTS=("$@"); else VARIANTS=(x11-compat x11-forward wayland-compat); fi
OUT="${M0_OUT:-$(mktemp -d -t m0-XXXXXX)}"
mkdir -p "$OUT"
echo "output: $OUT"

"$GODOT" --headless --path . --import >/dev/null 2>&1

compositor_pids() {
	pgrep -x gnome-shell | head -1
	pgrep -x Xwayland | head -1
}

cpu_table() {
	# pidstat "Average" lines: %CPU is column 8, the command is column 10.
	awk '/^Average/ && $3 ~ /^[0-9]+$/ {printf "  cpu %-12s %5s%% of one core\n", $10, $8}'
}

if [ "${M0_BASELINE:-1}" != 0 ]; then
	echo "== baseline: compositor CPU with no strip (${SAMPLE}s)"
	base_pids=$(compositor_pids | paste -sd, -)
	pidstat -u -p "$base_pids" 1 "$SAMPLE" | cpu_table | tee "$OUT/baseline.txt"
fi

for v in "${VARIANTS[@]}"; do
	user_args=(--m0-report=6 "--m0-screenshot=$OUT/$v.png")
	# shellcheck disable=SC2206
	user_args+=(${M0_ARGS:-})
	case "$v" in
		x11-compat) engine=(--display-driver x11 --rendering-method gl_compatibility) ;;
		x11-forward) engine=(--display-driver x11 --rendering-method forward_plus) ;;
		wayland-compat) engine=(--display-driver wayland --rendering-method gl_compatibility) ;;
		wayland-forward) engine=(--display-driver wayland --rendering-method forward_plus) ;;
		x11-compat-windowed) engine=(--display-driver x11 --rendering-method gl_compatibility); user_args+=(--windowed) ;;
		*) echo "unknown variant: $v"; continue ;;
	esac
	echo
	echo "== $v"
	log="$OUT/$v.log"
	# shellcheck disable=SC2206
	engine+=(${M0_ENGINE_ARGS:-})
	"$GODOT" --path . "${engine[@]}" -- "${user_args[@]}" >"$log" 2>&1 &
	pid=$!
	sleep 8
	if ! kill -0 "$pid" 2>/dev/null; then
		echo "  crashed or quit early; log:"
		sed 's/^/    /' "$log" | tail -20
		continue
	fi
	grep -m1 '^M0_REPORT' "$log" | sed 's/^M0_REPORT /  report /'
	if [ "${v%%-*}" = x11 ]; then
		wid=""
		for id in $(xwininfo -root -tree | awk '/Mytho/ {print $1}'); do
			if xprop -id "$id" _NET_WM_PID 2>/dev/null | grep -q "= $pid\$"; then wid="$id"; break; fi
		done
		if [ -n "$wid" ]; then
			echo "  x11 window $wid"
			xwininfo -id "$wid" | awk '/Absolute upper-left|Width:|Height:|Map State/ {$1=$1; print "  x11 " $0}'
			xprop -id "$wid" _NET_WM_STATE WM_HINTS 2>/dev/null | sed 's/^/  x11 /' | grep -v 'Client accepts input or input focus: True'
			# Points in window pixels: empty sky, ground band, the left corner handle.
			h=$(xwininfo -id "$wid" | awk '/Height:/ {print $2}')
			w=$(xwininfo -id "$wid" | awk '/Width:/ {print $2}')
			python3 -I tools/m0_x11_probe.py "$wid" "$((w / 2)),$((h / 8))" "$((w / 2)),$((h - h / 10))" "$((w - 4)),$((h / 3))" | sed 's/^/  /'
		else
			echo "  x11 window not found for pid $pid"
		fi
	fi
	pidstat -u -p "$pid,$(compositor_pids | paste -sd, -)" 1 "$SAMPLE" | cpu_table
	awk '/VmRSS/ {printf "  memory rss %d MB\n", $2 / 1024}' "/proc/$pid/status"
	kill "$pid" 2>/dev/null
	wait "$pid" 2>/dev/null
	grep -E 'ERROR|WARNING' "$log" | sort | uniq -c | sed 's/^/  log /' | head -10
	grep -m1 '^M0_SCREENSHOT' "$log" | sed 's/^/  /'
done
