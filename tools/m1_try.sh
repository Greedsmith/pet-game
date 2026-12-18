#!/usr/bin/env bash
# M1 hands-on check. Builds the Linux window helper if it's missing, then
# starts the game with its own save (user://save-m1test/, separate from the
# real one) at 60x speed, so a dragon grows up in about 10 minutes.
#
# Usage: tools/m1_try.sh [--fresh] [game options...]
#   --fresh       start over (deletes only the m1test save)
#   game options  e.g. --speed=1 for real time, --auto-hatch, --journal
set -eu
cd "$(dirname "$0")/.."
GODOT="${GODOT:-../Godot_v4.7.2-stable_linux.x86_64}"
[ -f native/bin/libmythos_x11.linux.x86_64.so ] || tools/build_native.sh
if [ "${1:-}" = "--fresh" ]; then
	rm -rf "$HOME/.local/share/mythos-nest/save-m1test"
	shift
fi
exec "$GODOT" --path . -- --save-slot=m1test --speed=60 --debug "$@"
