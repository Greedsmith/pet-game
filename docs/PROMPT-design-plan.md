# Plan a mythological-creature desktop pet game in Godot (planning only, no code yet)

## Context
- Engine: Godot 4.7.2 stable, at `/home/dusan/Godot/Godot_v4.7.2-stable_linux.x86_64` (one folder above this working folder). Use statically typed GDScript unless there's a strong reason not to.
- Repo and Godot project: `/home/dusan/Godot/pet-game` (`project.godot` at the repo root, fresh template using Forward+).
- `../incremental-cultivation` is another Godot project of mine. Skim it for conventions I already use (folder layout, autoloads, save system) and reuse what fits.

## Goal
Design an idle / desktop-buddy / virtual-pet game: Tamagotchi-style care plus idle progression. The player hatches, raises and breeds creatures from world mythology. The game lives on the desktop in a small borderless, always-on-top, transparent window (for example a strip along the bottom of the screen) that stays out of the way of other work. It also needs a larger management view.

Do NOT write any game code in this step. Deliver a design and technical plan plus a list of open questions for me. Then stop and wait for my answers.

## Research
Look at popular games in this genre for inspiration: Rusty's Retirement (idle farming in a screen-edge strip), Tamagotchi, Neko Atsume, Dragonvale / Dragon City (elements and breeding), and Pokémon (shiny variants, egg groups). For each, give 2–3 bullets on what it does well that matters to us (idle loop, desktop footprint, retention, breeding) and what to avoid. Borrow genre conventions only. Our names, art and specific mechanics must be original.

## What the plan must cover

### 1. Core concept & loop
- A one-paragraph pitch, the intended play style (always running in the background vs. check-ins) and the short-, mid- and long-term goals.
- How the game behaves when running in the background, when minimised and when closed: offline progression, caps and catch-up.

### 2. Creature roster
A table of base species from every major mythology (Greek & Roman, Norse, Celtic, Slavic, Egyptian, Mesopotamian, Persian, Arabian, Indian, Chinese, Japanese, Korean, Southeast Asian, African, Mesoamerican, South American, North American, Oceanian, medieval European bestiaries and heraldry). It must include:
- Dragons: Western, Eastern/lóng, wyvern, amphiptere, lindworm, …
- Phoenix, qilin, griffin, hippogriff, roc, unicorn, bicorn, pegasus, kitsune, thunderbird, simurgh
- The Four Symbols: Azure Dragon, White Tiger, Vermilion Bird, Black Tortoise

Columns: name, mythology of origin, family/egg group, default element(s), rarity, how it's obtained (starter / breeding / event / special), personality quirk, one-line visual concept. Flag legendary or unbreedable species (e.g. the Four Symbols as endgame). Mark which species belong in the MVP, the 1.0 release and later updates, and add an extended pool of further candidates per mythology. Flag creatures that are sacred in living religions or cultures.

### 3. Life stages
Egg → Baby → Child → Teen → Adult → Elder. For each stage give:
- Rough real-time duration (with a global speed setting)
- What the player can do
- Which needs/stats are active
- How the creature looks
- What triggers the next stage (time, care quality, items)

Propose what happens after Elder (retirement, ascension, legacy bonus, death?). Leave it as an open question if it's a tone decision.

### 4. Variation system
Two independent axes, both visible and both inherited:
- **Type/affinity:** elements (fire, water, earth, air, lightning, ice, nature, …) plus alignment variants: corrupted/dark, holy/light, and others you propose (e.g. celestial, void, crystal, spectral). Define which combinations each species allows and how they affect stats and looks.
- **Color:** default, shiny, inverse, albino, melanistic, plus a set of standard palettes. Give base odds and how each is rendered (palette-swap shader, overlays, modulate, separate sprites).

Estimate the total number of visual combinations and explain how the art can scale (palette swaps and overlays, not a unique sprite per combination).

### 5. Breeding, genetics & family tree
- Breeding requirements: minimum stage, compatibility/egg groups, cooldowns, location or items.
- Inheritance model:
  - Which species the offspring is, including hybrids and special combos
  - How element and alignment are inherited
  - Color genetics (dominant/recessive or weighted)
  - Mutation chances, and how players can raise shiny odds
- Inbreeding rules: a penalty, or blocked?
- Family tree: what each creature stores (parents, generation, lineage ID), how many generations are kept, and a UI concept for browsing it.

### 6. Care & needs
- Stats: hunger, happiness, energy, hygiene, bond, health, …
- Decay rates and what happens when a stat hits zero
- Interactions: feed, pet, play, clean, train
- Personality traits and their effects

### 7. Garden & special food
- Plots, growth timers, watering/care, and where seeds come from
- Recipes and special foods, with effects such as faster growth, nudging an element, better color odds or breeding bonuses
- How the garden ties into the idle loop

### 8. Other systems
Economy/currencies, inventory, habitats/decor, bestiary/collection log, achievements, notifications, settings, save/load and any meta-progression. Tag each one Core (MVP), Planned or Stretch.

### 9. Technical architecture (Godot 4.7)
- **Folder structure:** the `res://` tree, with a one-line purpose for each folder.
- **Data models:** for each class (e.g. `SpeciesData`, `CreatureInstance`, `Genome`, `VariantData`, `ItemData`, `PlantData`, `SaveData`), list fields with types. Say whether it's a static `Resource` (.tres) definition or runtime state, and keep definitions separate from instances.
- **State machines:** Mermaid diagrams for life stages, creature behaviour (idle, wander, sleep, eat, play, …), egg incubation, garden plots and app/window modes.
- **Autoloads and signals:** the singletons and the event flow between systems.
- **Time handling:** tick rate, offline catch-up math, and whether to guard against changing the system clock.
- **Desktop window:**
  - A transparent, borderless, always-on-top window, with click-through regions (mouse passthrough)
  - Multi-monitor support and Linux X11 vs. Wayland caveats (I'm on Ubuntu GNOME, Wayland session)
  - Whether to switch from Forward+ to Compatibility for a lightweight 2D app
- **Saves:** format, location (`user://`), versioning and migration between versions.
- **Data-driven content:** how to add a species, color or plant without code changes.
- **Performance budget:** CPU and RAM targets while idling in the background.

### 10. Roadmap
Milestones from a vertical slice (one species hatching and growing to adult in the desktop strip, one need, saving works) through MVP to the full feature set. Give each milestone a scope and done criteria.

### 11. Risks
The top risks (art volume, window quirks across platforms, timer balancing) and how to reduce each.

## Questions for me
An extensive, numbered list (aim for 40+), grouped by topic:
- Vision & tone
- Target platforms & window behaviour
- Creatures & lore
- Life cycle & death
- Variants & rarity
- Breeding & genetics
- Care
- Garden
- Economy & business model
- Art style & audio
- UI/UX
- Scope & timeline

For each question, say why it matters and give your recommended default, so I can answer "default" where I don't care.

## Output
Write markdown files in `docs/` at the repo root:
- `docs/game-design.md`: sections 1–8 and 10
- `docs/technical-design.md`: sections 9 and 11
- `docs/questions.md`: the questions

Use tables for the roster, variants and stats, Mermaid for state machines and data relationships, and a code-block tree for the folder structure. Then reply with a short chat summary that links the files and lists the 5 questions that block the most decisions.
