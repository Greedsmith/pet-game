#!/usr/bin/env bash
# M2 hands-on check. Builds the Linux window helper if it's missing, then
# starts the game with its own save (user://save-m2test/, separate from the
# real one) at 60x speed: a dragon grows up in about 10 minutes, the pond
# catches a fish every 20 seconds and the Peddler comes after 20 seconds.
# Right-click the ground for the debug panel (+50 Gleam, call the Peddler).
#
# Usage: tools/m2_try.sh [--fresh] [game options...]
#   --fresh       start over (deletes only the m2test save)
#   game options  e.g. --speed=1 for real time, --night=on, --journal,
#                 --name-tags=hover
set -eu
cd "$(dirname "$0")/.."
GODOT="${GODOT:-../Godot_v4.7.2-stable_linux.x86_64}"
[ -f native/bin/libmythos_x11.linux.x86_64.so ] || tools/build_native.sh
if [ "${1:-}" = "--fresh" ]; then
	rm -rf "$HOME/.local/share/mythos-nest/save-m2test"
	shift
fi
exec "$GODOT" --path . -- --save-slot=m2test --speed=60 --debug "$@"
