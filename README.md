# Mytho's Nest (working title)

A cozy desktop-pet idle game made in Godot. A small sanctuary of mythological creatures lives in a strip along the bottom of your screen while you work. You hatch eggs, raise each creature from egg to elder, grow mythic plants, and (if you like) breed lineages with rare elements, aspects and colors. When you close the game, everything pauses until you're back.

**Status:** milestones **M0** (the strip window test) and **M1** (the vertical slice) are done. **M2** (core care) is built and waiting for your hands-on checks. It brings four species (Western Dragon, Griffin, Kelpie, Salamander), all five needs, sickness, personalities, sleep and play, two habitats, the pond, the auto-feeder, Gleam, the Peddler, and the new look: a tamagotchi-style focus panel in the bottom-right corner and name tags over the creatures. With good care a creature grows up in 8 to 11 hours of play ([balance report](docs/balance-m2.md)). Results and decisions are in [DECISIONS.md](DECISIONS.md).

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
- **Creatures:** click one to pet it and show it on the **focus panel** (the handheld in the bottom-right corner). Right-click shows it without petting. Each has a name tag (`--name-tags=hover` shows them only on hover).
- **Focus panel:** the creature's needs, and buttons to Feed, Pet, Play, Clean and open its Journal page. The hotbar holds your food: pick one, then press Feed, or drag it onto any creature. The numbers are how many you have.
- **Eggs:** click a wobbling egg in the nest to hatch it.
- **The strip:** two habitats (Meadow and Volcano; a creature is happier where its element belongs), the pond (it catches fish: click it to collect them) and, once you buy it, the auto-feeder between the habitats (click it to fill it). Click Gleam drops to pick them up. The Peddler's cart turns up now and then; click it to trade.
- **Journal:** the book in the bottom-left corner opens the **Keeper's Journal**. It shows the incubator, every creature's stage, growth, needs, personality and habitat, your pantry, upgrades, and the Peddler's stall during a visit. Rename, care, move creatures between habitats and the hall, and trade from there. **Quit game** is there (it saves first).

The save is `~/.local/share/mythos-nest/save/save.json`, with backups `save.bak1..3`.

To try M2 quickly, run `tools/m2_try.sh`. It uses its own save and runs at 60× speed, so a dragon grows up in about 10 minutes and the Peddler comes after 20 seconds; add `--fresh` to start over. Right-click the ground for the debug panel: it can add 50 Gleam, call the Peddler and fill the pond.

Game options go after `--`, for example `../Godot_v4.7.2-stable_linux.x86_64 --path . -- --scale=3 --width=0.5`:
- **Window:** listed at the top of `autoloads/WindowManager.gd`.
- **Testing:** `--speed=N` (sim speed), `--save-slot=NAME` (a separate save in `user://save-NAME/`), `--auto-hatch`, `--night=on|off` (instead of your clock), `--name-tags=hover`, `--debug` (right-click the ground for the diagnostics panel, which has a speed switch), `--journal` (opens it at start).

## Tests and measurements
```bash
tools/run_tests.sh
```
```bash
tools/run_balance.sh --out=docs/balance-m2.md
```
```bash
tools/m0_measure.sh 30
```
`run_tests.sh` runs the headless test suites; add `--only=<text>` to run some of them. They never touch your save. `run_balance.sh` plays whole games headless for five player profiles and every species, and reports how long they take to grow up (about 6 s). `m0_measure.sh` opens the strip once per display driver and renderer, then reports window facts, CPU and memory.

## Autoload order
This list is the single source of truth (technical design §6); `tests/suites/test_00_skeleton.gd` checks it. The design's other autoloads slot in between as their milestones add them.
1. `ContentDB`
2. `GameState`
3. `SimClock`
4. `WorldState`
5. `EconomyState`
6. `InventoryState`
7. `UpgradeState`
8. `HabitatState`
9. `CreatureState`
10. `EggState`
11. `PeddlerState`
12. `WindowManager`
13. `SaveManager` (always last)
