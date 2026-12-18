# Mytho's Nest (working title)

A cozy desktop-pet idle game made in Godot. A small sanctuary of mythological creatures lives in a strip along the bottom of your screen while you work. You hatch eggs, raise each creature from egg to elder, grow mythic plants, and (if you like) breed lineages with rare elements, aspects and colors. When you close the game, everything pauses until you're back.

**Status:** milestone **M0** (the strip-window test) is done: a transparent, always-on-top, click-through strip with placeholder creatures and a diagnostics panel works on Ubuntu GNOME (Wayland, through XWayland). Results are in [DECISIONS.md](DECISIONS.md). No game systems yet; M1 (the vertical slice) is next.

## Docs
- [Game design](docs/game-design.md): pillars, creature roster, life stages, variants, breeding, garden, roadmap
- [Technical design](docs/technical-design.md): architecture, data models, state machines, window handling, saves, tests
- [Decisions](DECISIONS.md): every decision made so far
- [Questions](docs/questions.md): the planning questions and open follow-ups

## Requirements
- Godot **4.7.2** (standard build), expected at `../Godot_v4.7.2-stable_linux.x86_64`
- Linux (developed on Ubuntu GNOME). On Wayland the game runs through XWayland (planned in M0).

## Open in the editor
```bash
../Godot_v4.7.2-stable_linux.x86_64 --path . -e
```

## Run the strip
```bash
tools/m0_try.sh
```
This starts the strip along the bottom of your primary monitor. It also applies the two Linux window fixes Godot can't do yet: showing on every workspace, and staying out of the dock and Alt-Tab. Left-click the egg (bottom left), or right-click the ground, for the M0 panel with **Quit**.

Game options go after `--`, for example `../Godot_v4.7.2-stable_linux.x86_64 --path . -- --scale=3 --width=0.5`. They're listed at the top of `autoloads/WindowManager.gd`.

## Tests and measurements
```bash
tools/run_tests.sh
```
```bash
tools/m0_measure.sh 30
```
`run_tests.sh` runs the headless test suites; add `--only=<text>` to run some of them. `m0_measure.sh` opens the strip once per display driver and renderer, then reports window facts, CPU and memory.

## Autoload order
This list is the single source of truth (technical design §6); `tests/suites/test_00_skeleton.gd` checks it.
1. `WindowManager`
