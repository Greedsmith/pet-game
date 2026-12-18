# Mytho's Nest (working title)

A cozy desktop-pet idle game made in Godot. A small sanctuary of mythological creatures lives in a strip along the bottom of your screen while you work. You hatch eggs, raise each creature from egg to elder, grow mythic plants, and (if you like) breed lineages with rare elements, aspects and colors. When you close the game, everything pauses until you're back.

**Status:** planning is done; no game code yet. The next step is milestone M0, a test of the always-on-top, click-through strip window.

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

## Autoload order
Not set up yet. Once the first autoloads exist, their registration order is documented here and nowhere else (see technical design §6).
