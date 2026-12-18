#!/usr/bin/env bash
# Runs the headless test suite. Usage: tools/run_tests.sh [--only=<substring>]
# Set GODOT to your Godot 4 binary if it is not at the default location.
set -u
cd "$(dirname "$0")/.."
GODOT="${GODOT:-../Godot_v4.7.2-stable_linux.x86_64}"
"$GODOT" --headless --path . --import >/dev/null 2>&1
"$GODOT" --headless --path . res://tests/TestRunner.tscn -- --test "$@"
