#!/usr/bin/env bash
# Plays whole games headless for each player profile and species and prints
# how long creatures take to grow up (M2's balance check). Usage:
#   tools/run_balance.sh [--out=docs/balance.md] [--seed=N]
# Set GODOT to your Godot 4 binary if it is not at the default location.
set -u
cd "$(dirname "$0")/.."
GODOT="${GODOT:-../Godot_v4.7.2-stable_linux.x86_64}"
"$GODOT" --headless --path . --import >/dev/null 2>&1
"$GODOT" --headless --path . res://tools/balance/BalanceSim.tscn -- --test "$@"
