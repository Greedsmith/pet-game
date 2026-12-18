# Mytho's Nest (working title)

A cozy desktop-pet idle game made in Godot. A small sanctuary of mythological creatures lives in a strip along the bottom of your screen while you work. You hatch eggs, raise each creature from egg to elder, grow mythic plants, and (if you like) breed lineages with rare elements, aspects and colors. When you close the game, everything pauses until you're back.

**Status:** milestones **M0** (the strip window test) and **M1** (the vertical slice) are done. In M1 a Western Dragon hatches from the starter egg and grows from Baby to Adult in about ten hours of play. You can feed and pet it, everything saves, and nothing changes while the game is closed. Next is **M2** (core care), which also brings the new look: a tamagotchi-style focus panel in the bottom-right corner and name tags over the creatures. Results and decisions are in [DECISIONS.md](DECISIONS.md).

## Docs
- [Game design](docs/game-design.md): pillars, creature roster, life stages, variants, breeding, garden, roadmap
- [Technical design](docs/technical-design.md): architecture, data models, state machines, window handling, saves, tests
- [Decisions](DECISIONS.md): every decision made so far
- [Questions](docs/questions.md): the planning questions and open follow-ups

## Requirements
- Godot **4.7.2** (standard build), expected at `../Godot_v4.7.2-stable_linux.x86_64`
- Linux (developed on Ubuntu GNOME). On Wayland the game runs through XWayland (decided in M0).
- gcc and the X11 headers, to build the window helper

## Open in the editor
```bash
../Godot_v4.7.2-stable_linux.x86_64 --path . -e
```

## Build the Linux window helper (once)
```bash
tools/build_native.sh
```
This builds a small C library (`native/src/mythos_x11.c`) with gcc. It fixes things Godot can't do on X11: the strip shows on every workspace and stays out of the dock and Alt-Tab, and no window of the game takes your keyboard focus (the Journal only does when you click Rename). It also makes a logout or `kill` save before quitting. Nothing is downloaded: the GDExtension header comes from the Godot binary. The library isn't in git, and the game runs without it (minus those fixes).

## Play
```bash
../Godot_v4.7.2-stable_linux.x86_64 --path .
```
The strip opens along the bottom of your primary monitor:
- **Creatures:** click one to pet it and open its care bar (feed pond fish, feed sunwheat, open the Journal). Right-click opens the bar without petting.
- **Eggs:** click a wobbling egg in the nest to hatch it.
- **Journal:** the book in the bottom-left corner opens the **Keeper's Journal**. It shows the incubator and every creature's stage, growth and needs, and lets you rename them. **Quit game** is there (it saves first).

The save is `~/.local/share/mythos-nest/save/save.json`, with backups `save.bak1..3`.

To try M1 quickly, run `tools/m1_try.sh`. It uses its own save and runs at 60× speed, so a dragon grows up in about 10 minutes; add `--fresh` to start over.

Game options go after `--`, for example `../Godot_v4.7.2-stable_linux.x86_64 --path . -- --scale=3 --width=0.5`:
- **Window:** listed at the top of `autoloads/WindowManager.gd`.
- **Testing:** `--speed=N` (sim speed), `--save-slot=NAME` (a separate save in `user://save-NAME/`), `--auto-hatch`, `--debug` (right-click the ground for the diagnostics panel, which has a speed switch), `--journal` (opens it at start).

## Tests and measurements
```bash
tools/run_tests.sh
```
```bash
tools/m0_measure.sh 30
```
`run_tests.sh` runs the headless test suites; add `--only=<text>` to run some of them. They never touch your save. `m0_measure.sh` opens the strip once per display driver and renderer, then reports window facts, CPU and memory.

## Autoload order
This list is the single source of truth (technical design §6); `tests/suites/test_00_skeleton.gd` checks it. The design's other autoloads slot in between as their milestones add them.
1. `ContentDB`
2. `GameState`
3. `SimClock`
4. `CreatureState`
5. `EggState`
6. `WindowManager`
7. `SaveManager` (always last)
