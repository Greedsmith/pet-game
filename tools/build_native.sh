#!/usr/bin/env bash
# Builds the Linux/X11 window helper (native/src/mythos_x11.c) with gcc.
# Nothing is downloaded: the GDExtension header comes from the Godot binary.
# The library and its .gdextension file are build outputs (not in git); without
# them the game still runs, it just can't fix the three X11 window details.
set -eu
cd "$(dirname "$0")/.."
GODOT="$(realpath "${GODOT:-../Godot_v4.7.2-stable_linux.x86_64}")"
CC="${CC:-gcc}"
mkdir -p native/build native/bin
(cd native/build && "$GODOT" --headless --dump-gdextension-interface >/dev/null 2>&1)
"$CC" -std=gnu11 -O2 -fPIC -shared -fvisibility=hidden -Wall -Wextra -Werror \
	-I native/build -o native/bin/libmythos_x11.linux.x86_64.so native/src/mythos_x11.c -lpthread -ldl
cat > native/mythos_x11.gdextension <<'EOF'
[configuration]

entry_symbol = "mythos_x11_init"
compatibility_minimum = "4.7"
reloadable = false

[libraries]

linux.x86_64 = "res://native/bin/libmythos_x11.linux.x86_64.so"
EOF
"$GODOT" --headless --path . --import >/dev/null 2>&1
echo "built native/bin/libmythos_x11.linux.x86_64.so"
