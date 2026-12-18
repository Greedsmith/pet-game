# Technical design: Mytho's Nest (draft v0.2)

> Companion to [game-design.md](game-design.md). Updated with your answers from 2026-12-18 ([DECISIONS.md](../DECISIONS.md)); the questions are in [questions.md](questions.md). Nothing here is implemented yet.

## 1. Key recommendations at a glance
| Topic | Recommendation | Why |
|---|---|---|
| Engine and language | Godot **4.7.2**, **statically typed GDScript**, `untyped_declaration` warning set to **error** | Same setup as `incremental-cultivation`; catches bugs early |
| Renderer | Switch from Forward+ to **Compatibility** (OpenGL) | A small 2D overlay doesn't need Vulkan. Compatibility starts faster, uses less memory and has the widest driver support. Transparency is verified in M0 (Q64) |
| Linux display server | Pin the **X11 driver** (runs through XWayland on your GNOME Wayland session) | Native Wayland doesn't let an app place its own window or stay always-on-top, and click-through is unreliable there (§7.4) |
| Windows | One borderless, transparent, always-on-top **strip** window (the bar plus the focus panel), plus OS windows for the **Keeper's Journal** and the **garden** | The strip stays small; menus and the garden get real space |
| Simulation | One **SimClock** autoload drives **every** timer in the game. It only runs while the game is open: **no offline progress** (Q14, Q46) | One clock means one rule to test, and closing the game always means "pause" |
| Content filters | `ContentDB` hides species and items from switched-off mythologies and, if that setting is off, sensitive ones (Q21) | One place decides what exists; every other system just asks `ContentDB` |
| Content | **GDScript content tables** (`content/Default*.gd`) that build typed `Resource` objects at startup | Same as your other project: easy to diff, easy to edit as text, checked by tests (Q65) |
| Saves | **Versioned JSON**, one section per stateful autoload, atomic writes, rolling backups, `_migrate()` chain | Proven pattern; human-readable; no code execution risk from loading `.tres` files |
| Art pipeline | **Indexed-color sprites + a palette-swap shader**; aspects as shader layers; elements as particles | About 32,000 visual combinations from a single sprite set per species |
| Tests | Headless `tests/TestRunner.tscn` plus `tools/run_tests.sh`, the same as your other project | Genetics odds, timers, content filters and saves are testable without a window |

---

## 2. Project setup and conventions

### 2.1 Project settings to apply in M0
| Setting | Value | Purpose |
|---|---|---|
| `rendering/renderer/rendering_method` | `gl_compatibility` | Lightweight renderer (confirmed in M0: same CPU as Forward+, ~35 MB less memory) |
| `display/display_server/driver.linuxbsd` | `x11` | Use XWayland on Wayland sessions |
| `display/window/size/borderless` | `true` | No title bar |
| `display/window/size/always_on_top` | `true` | Stays over other apps |
| `display/window/size/transparent` + `display/window/per_pixel_transparency/allowed` | `true` | Transparent pixels show the desktop |
| `rendering/viewport/transparent_background` | `true` | Clear color is transparent |
| `display/window/subwindows/embed_subwindows` | `false` | The Journal opens as a real OS window |
| `display/window/stretch/mode` / `aspect` | `canvas_items` / `expand` (already set) | The strip width adapts to the monitor |
| `display/window/stretch/scale_mode` | `integer` | Crisp pixel art at 2× or 3× |
| `rendering/textures/canvas_textures/default_texture_filter` | `Nearest` | Pixel art |
| `application/run/max_fps` | `12` (changed at runtime, §7.6) | Low CPU use |
| `audio/driver/driver` | `Dummy` until the game has sound | Godot's audio thread costs ~2% of a core even when silent (M0) |
| `application/config/use_custom_user_dir` + `custom_user_dir_name` | `true` / `mythos-nest` | Saves go to `~/.local/share/mythos-nest/` |
| `debug/gdscript/warnings/untyped_declaration` | `2` (error) | Matches your other project |
| `physics/3d/physics_engine` | Remove the Jolt line (no 3D) | Less to load |

### 2.2 Conventions carried over from `incremental-cultivation`
These are reused only where they fit this game (Q61). **Not carried over:** offline progress, the offline-efficiency and offline-cap constants, and the "while you were away" flow, because this game pauses when closed.
- One autoload per domain, named `XState` (`CreatureState`, `GardenState`, …). Each owns its data and its signals and implements `to_save()`, `from_save()` and `reset()`.
- `SimClock` owns the only fixed-tick accumulator. `SaveManager` is registered **last**.
- `resources/XData.gd` hold the typed definition classes. `content/DefaultX.gd` hold the tables that build them.
- Pure helpers live in `utils/`: `RngUtil`, `TimeUtil`, enums.
- Headless tests in `tests/suites/test_NN_name.gd`. Shell wrappers in `tools/`: `run_tests.sh`, `run_balance.sh`.
- Root docs: `README.md` (the autoload order is documented there and nowhere else), `DECISIONS.md` and `PLAYTEST.md`.
- **One new addition:** a `sim/` folder for pure, node-free rules (genetics, growth, needs, activity scoring). The autoloads call into it, and tests can drive it directly.

---

## 3. Folder structure

```
pet-game/                          # repo root = Godot project root (res://)
├── project.godot
├── README.md                      # how to run, test and build; the autoload order (single source of truth)
├── DECISIONS.md                   # decision log (M0 onwards)
├── PLAYTEST.md                    # playtest notes per milestone
├── docs/                          # design docs and prompts (this file)
├── autoloads/                     # global systems: one State per domain, plus SimClock, WindowManager, SaveManager
├── resources/                     # Resource classes = the data schema (SpeciesData.gd, ItemData.gd, ...)
├── content/                       # content tables that build Resources (DefaultSpecies.gd, DefaultCrops.gd, ...)
│   ├── lore/                      # bestiary lore text per species (Markdown or CSV for localisation)
│   └── names/                     # default name lists, one per mythology (players edit copies in user://)
├── sim/                           # pure rules with no nodes: Genetics, Growth, Needs, ActivityAI, Odds, MoonPhase
│   └── quirks/                    # species quirk hooks (Hoarder, IdleFed, OutgrowsStrip, ...)
├── world/                         # everything drawn in the strip
│   ├── strip/                     # Strip.tscn (main scene), ground band, segments, sky band, focus panel, skyline polygon builder
│   ├── creature/                  # CreatureView.tscn, movement controller, hitbox, need bubbles
│   ├── nest/                      # Incubator.tscn, Nest.tscn
│   ├── garden/                    # Plot.tscn, Tree.tscn, well (drawn in the garden window)
│   ├── visitors/                  # Wild Edge, visitor view
│   └── fx/                        # particle scenes per element and aspect, hatch and shiny sparkles
├── ui/
│   ├── hud/                       # strip HUD: hotbar, name tags, toasts
│   ├── setup/                     # first-launch setup: starter, hemisphere, sensitive creatures
│   ├── garden/                    # GardenWindow.tscn (the garden's own window, game design §3.3)
│   ├── journal/                   # JournalWindow.tscn and panels/
│   │   └── panels/                # Creatures, CreatureDetail, FamilyTree, Breeding, Garden, Kitchen, Inventory,
│   │                              # Bestiary, Peddler, Upgrades, Achievements, Settings, Debug
│   ├── common/                    # shared widgets (CreaturePortrait, StatBar, OddsTable), UiUtil
│   └── theme/                     # GameTheme.tres, fonts setup
├── shaders/                       # palette_swap.gdshader, aspect_*.gdshaderinc, morph effects
├── assets/
│   ├── creatures/<species_id>/    # <stage>.png sheets + generated <stage>.tres SpriteFrames, palettes.png (default + shiny)
│   ├── eggs/                      # egg designs per family + per-species detail layers
│   ├── palettes/                  # standard.png (palette lookup texture), morph overrides
│   ├── habitats/<biome_id>/       # ground tiles, backdrops, decor
│   ├── items/                     # item and food icons
│   ├── ui/                        # icons, frames, cursor
│   ├── audio/{sfx,music,ambience}/
│   └── fonts/
├── native/src/                    # mythos_x11.c: the Linux/X11 window helper (GDExtension in plain C, §7.3)
├── utils/                         # RngUtil, TimeUtil, Enums, IdGen, Format
├── tests/                         # TestRunner.tscn, TestSuite.gd, TestUtil.gd, suites/
└── tools/                         # run_tests.sh, balance_sim.gd and run_balance.sh, build_spriteframes.gd,
                                   # VariantGallery.tscn, screenshot tools
```

---

## 4. Architecture

```mermaid
flowchart TB
    subgraph Definitions["Definitions (static, read-only)"]
        C[content/Default*.gd tables] --> DB[ContentDB autoload]
        R[resources/*Data.gd classes] --> DB
    end
    subgraph Simulation["Simulation (headless, saved)"]
        SC[SimClock] --> ST[State autoloads]
        ST --> SIM[sim/ pure rules]
    end
    subgraph View["View (nodes, never saved)"]
        STRIP[Strip scene] --> CV[CreatureView ×N]
        J[Journal window] --> P[Panels]
        WM[WindowManager]
    end
    DB --> ST
    ST -- signals --> STRIP
    ST -- signals --> J
    STRIP -- player actions via State methods --> ST
    J -- player actions via State methods --> ST
    SM[SaveManager] <--> ST
```

**Rules:**
1. **State never references views.** The view reads state and listens to signals. A player action calls a State method (`CreatureState.feed(id, item_id)`), never changes data directly.
2. **Anything that matters to the game lives in the simulation.** Needs, growth, activity (eating, sleeping, …), stage changes, duties and drops all run headless, so they're the same whether the strip is visible or minimised, and they work in tests.
3. **The view owns cosmetics only.** That means positions along the strip, walking, flying and animations. Positions aren't saved; creatures respawn at random spots in their segment.
4. **Definitions and instances are separate.** `SpeciesData` (static) vs. `CreatureInstance` (runtime). Instances store ids, never Resource references, so saves stay small and survive content changes.

---

## 5. Data models

### 5.1 Definitions (`resources/`, built from `content/` tables, read-only at runtime)

```gdscript
# Sketch of the fields only, not final code.
class_name SpeciesData extends Resource
@export var id: StringName
@export var display_name: String
@export var mythologies: Array[StringName]        # filter keys: [&"chinese", &"japanese", &"korean"]
@export var origin_label: String                  # shown in the bestiary: "Chinese, Japanese, Korean"
@export var sensitive: bool = false               # ⚠: hidden when the sensitive-content setting is off
@export var lore_key: String                      # key into content/lore
@export var families: Array[StringName]           # egg groups: &"dragonkin", &"skyborne", ...
@export var rarity: Enums.Rarity
@export var body_plan: StringName                 # &"quadruped_winged", &"serpent", &"bird", ...
@export var default_element: StringName
@export var allowed_elements: Array[StringName]
@export var allowed_aspects: Array[StringName]    # empty = all
@export var fixed_aspect: StringName              # legendaries, Cadejo rules, ...
@export var growth_multiplier: float = 1.0        # set from rarity; overridable
@export var incubation_hours: float = 0.5
@export var need_profile: StringName              # key into NeedProfileData
@export var diet_likes: Array[StringName]         # &"grain", &"fruit", &"mineral", ...
@export var diet_dislikes: Array[StringName]
@export var talent_affinity: Dictionary           # StringName -> float (0..1)
@export var habitat_likes: Array[StringName]
@export var quirks: Array[StringName]             # ids of sim/quirks hooks
@export var special_evolution: StringName         # &"imugi_ascend", &"fox_tails", &"zmey_heads", ...
@export var breedable: bool = true
@export var obtain: Array[Dictionary]             # [{kind: &"wild", lure_tags: [...], conditions: {...}}, ...]
                                                  # must include at least one non-breeding route (Q36)
@export var phase: StringName                     # &"mvp", &"1.0", &"later" (filters the content in builds)
@export var size_class: int                       # 1 small .. 4 giant (giants are only partly on screen)
@export var sensitivity_note: String              # why it's marked sensitive (shown in Settings)
```

| Definition class | Key fields |
|---|---|
| `ElementData` | `id`, `name`, `accent_color: Color`, `particles: PackedScene`, `habitat_affinity`, `talent_bonus`, `essence_item_id` |
| `AspectData` | `id`, `name`, `shader_params: Dictionary`, `overlay_tex: Texture2D`, `particles`, `modifiers: Dictionary` (need rates, talent bonuses), `awaken_food_tag` |
| `PaletteData` | `id`, `name`, `kind` (`standard`/`morph`/`post`), `lut_row: int`, `wild_weight: float` |
| `MorphData` | `id`, `inheritance` (`recessive`/`dominant`/`none`), `base_odds: float`, `wild_carrier_rate: float`, `stack_priority: int`, `shader_flag: int` |
| `NeedProfileData` | `id`, drain per hour for each need, stage multipliers |
| `TraitData` | `id`, `name`, need-rate modifiers, activity weight modifiers, `inherit_chance` |
| `ItemData` (base) | `id`, `name`, `description`, `icon`, `category`, `stack_max`, `sell_value`, `tags`, `mythologies`, `sensitive` (sacred plants use the same filter as creatures) |
| `FoodData` ← ItemData | `restores: Dictionary` (need → amount), `effects: Array[EffectData]`, `diet_tag` |
| `SeedData` ← ItemData | `crop_item_id`, `grow_seconds` (play time), `yield_min/max`, `element`, `growth_rules` (`day_bonus`, `night_bonus`, `rain_bonus`, `pond_only`, `on_tree`), `seed_drop_chance` |
| `TreeData` ← ItemData | `mature_seconds`, `fruit_item_id`, `fruit_interval_seconds`, `perch_for: Array[StringName]` |
| `RecipeData` | `id`, `inputs: Dictionary` (item → qty), `output_item_id`, `cook_seconds`, `unlock` |
| `EffectData` | `type` (`growth_speed`, `element_nudge`, `aspect_progress`, `shiny_mult`, `mood`, `cure`, `talent_xp`, `lure`), `params`, `duration_s` |
| `ComboData` | `result_species`, `parent_a`/`parent_b` (species id, `family:` tag or `any`), `conditions` (habitat, time window, moon, element, aspect, nest item, offering), `chance`, `hint_text` |
| `HabitatData` | `id`, `element`, art paths, `decor_slots` |
| `DecorData` ← ItemData | `footprint`, `mood_bonus`, `interaction` (perch, bath, toy) |
| `LureData` ← ItemData | `attract_tags`, `duration_s` |
| `VisitorRuleData` | `species_id`, `lure_tags`, `conditions`, `weight`, `gift_table` |
| `EventData` | `id`, `kind` (festival, celestial, weather), `schedule`, `visitors`, `decor`, `effects` |
| `UpgradeData`, `AchievementData`, `QuestData` | as in the other project; `QuestData` also lists its `mythologies` so a quest hides with its creatures |
| `MythologyData` | `id`, `name`, `name_list_path` (`content/names/<id>.txt`), sort order in Settings |

### 5.2 Runtime state (saved; plain `RefCounted` classes with `to_dict()` / `from_dict()`)

```gdscript
class_name CreatureInstance extends RefCounted
var id: String                          # "cr_000042"
var name: String
var species_id: StringName
var genome: Genome
var phenotype: Phenotype                # what shows; set at hatch, changed by awakening/purifying
var stage: Enums.Stage                  # EGG is EggInstance; this is BABY..ELDER
var growth: float                       # growth hours inside the current stage
var adult_hours: float
var care_history: Array[float]          # average satisfaction per finished stage
var needs: Dictionary                   # &"hunger" -> 0..100, &"happiness", &"energy", &"cleanliness", &"health"
var bond: float                         # 0..100
var traits: Array[StringName]
var talents: Dictionary                 # StringName -> float stars (0..5)
var activity: Enums.Activity            # IDLE, EAT, SLEEP, PLAY, WORK, SULK, SICK
var activity_until: float               # sim time
var location: Enums.Location            # STRIP, HALL (stasis), NEST
var segment_index: int                  # which habitat segment on the strip
var duty: StringName                    # &"" or &"gardener", &"forager", ...
var held_item: StringName               # Yeouiju pearl, toys, ...
var friendships: Dictionary             # creature_id -> 0..100 (mood bonuses; no breeding gate)
var diet_progress: Dictionary           # aspect id -> servings eaten as a Teen
var status: Enums.Status                # ACTIVE, ENSHRINED, RELEASED, REBORN
var hidden_by_filter: bool              # in the hall because its mythology or the sensitive setting is off
var favorite: bool
var idle_seconds: float                 # play time since you last touched it (Bicorn, Baku)
var hatched_at_unix: float              # a real date, for display only
var quirk_state: Dictionary             # per-quirk data (Bicorn plumpness, fox tails, Zmey heads)

class_name Genome extends RefCounted
var species_id: StringName
var element: Array[StringName]          # 2 alleles
var aspect: Array[StringName]           # 2 alleles, &"normal" is dominant
var palette: Array[StringName]          # 2 alleles
var morph_loci: Dictionary              # &"albino" -> [bool, bool], &"pastel" -> [bool, bool], ...
var shiny: bool                         # rolled at conception, not inherited
var post_morph: StringName              # &"", &"inverse", &"gilded", &"prismatic"
var talent_potential: Dictionary        # StringName -> 0..1
var size: float                         # 0.9..1.1
var special: Dictionary                 # species-specific genes (Wolpertinger parts)
var mutations: Array[String]            # log for the Journal

class_name Phenotype extends RefCounted
var elements: Array[StringName]         # 1 or 2 (dual)
var aspect: StringName
var palette: StringName
var morphs: Array[StringName]           # resolved in stacking order
var shiny: bool
var post_morph: StringName
var form: Dictionary                    # tail_count, head_count, ascended, plumpness...

class_name EggInstance extends RefCounted
var id: String                          # "eg_000017"
var species_id: StringName
var genome: Genome
var parent_ids: Array[String]           # [] for wild, found and starter eggs
var origin: Enums.Origin                # STARTER, CLUTCH_MATE, FOUND, WILD, BRED, EVENT, PEDDLER, REBIRTH
var state: Enums.EggState               # STORED, INCUBATING, CHILLED, READY
var incubator_index: int
var progress_hours: float
var needed_hours: float
var warmth: float                       # 0..100
var influences: Dictionary              # element / palette nudges from incubation foods
var laid_at_unix: float
var reborn_from: String                 # creature id (Rebirth Rite / Phoenix)

class_name LineageRecord extends RefCounted   # kept forever, small
var id: String
var name: String
var species_id: StringName
var look: Dictionary                    # element(s), aspect, palette, morphs, shiny: enough to draw a portrait
var parent_ids: Array[String]
var generation: int
var house: String
var origin: Enums.Origin
var status: Enums.Status
var born_unix: float
var ended_unix: float                   # released/enshrined time, 0 while active
```

**Timestamps:** fields ending in `_at` or `_until` are **SimClock seconds** (play time). Fields ending in `_unix` are real dates, used only for display (for example "hatched on 18 Dec").

| Other runtime state | Fields |
|---|---|
| `NestSlot` | `index`, `pair: Array[String]`, `state` (AVAILABLE, PAIRED, COURTING, NESTING), `timer`, `nest_item` |
| `PlotState` | `index`, `unlocked`, `element`, `seed_id`, `planted_at`, `ready_at`, `watered_cycle`, `state` |
| `TreeSlotState` | `index`, `tree_id`, `planted_at`, `mature_at`, `next_fruit_at`, `fruit_ready` |
| `CookPotState` | `recipe_id`, `started_at`, `done_at` |
| `Wallet` | `gleam: int`, `stardust: int`, `essence: Dictionary` (element → int) |
| `Inventory` | `items: Dictionary` (item id → qty), `hotbar: Array[StringName]` |
| `StripLayout` | `segments: Array[Dictionary]` (`biome`, `decor[]`), `capacity`, `incubators`, `nests`, `plots` |
| `VisitorSession` | `lure_item`, `lure_until`, `visitor_species`, `trust`, `leaves_at` |
| `WorldSnapshot` | `weather`, `weather_until`, `active_festival`, `last_moon_phase` |
| `BestiaryEntry` | `species_id`, `seen_stages`, `seen_elements`, `seen_aspects`, `seen_colors`, `combos_found`, `first_seen_unix`, `hatched_count` |
| `LegacyStar` | `record_id`, `perk_id`, `perk_value`, `sky_position` |
| `GameMeta` | `master_seed`, `rng_states`, `id_counters`, `first_run_done`, `starter_species`, `playtime_s`, `keeper_name` |

### 5.3 How they relate

```mermaid
classDiagram
    SpeciesData "1" <-- "*" CreatureInstance : species_id
    SpeciesData "1" <-- "*" EggInstance : species_id
    CreatureInstance *-- Genome
    CreatureInstance *-- Phenotype
    EggInstance *-- Genome
    CreatureInstance "1" -- "1" LineageRecord : same id
    LineageRecord --> "0..2" LineageRecord : parent_ids
    Genome ..> ElementData : alleles
    Genome ..> AspectData : alleles
    Genome ..> PaletteData : alleles
    Genome ..> MorphData : loci
    ComboData ..> SpeciesData : result
    NestSlot --> "2" CreatureInstance : pair
    NestSlot ..> EggInstance : lays
    PlotState ..> SeedData
    SeedData --|> ItemData
    FoodData --|> ItemData
    TreeData --|> ItemData
    FoodData *-- EffectData
    RecipeData ..> ItemData : inputs and output
```

### 5.4 Save file layout

```json
{
  "version": 1,
  "game_version": "0.1.0",
  "saved_at_unix": 1766059200.0,
  "sections": {
    "GameState":     { "master_seed": 123, "id_counters": {"cr": 42, "eg": 17}, "...": "..." },
    "SimClock":      { "sim_seconds": 51234.0, "speed": 1.0 },
    "WorldState":    { "...": "..." },
    "EconomyState":  { "gleam": 1200, "stardust": 3, "essence": {"fire": 40} },
    "InventoryState":{ "...": "..." },
    "CreatureState": { "creatures": [ { "id": "cr_000042", "genome": {}, "phenotype": {}, "...": "..." } ] },
    "EggState":      { "eggs": [] },
    "BreedingState": { "nests": [], "combos_found": [] },
    "LineageState":  { "records": [], "houses": {} },
    "GardenState":   { "plots": [], "trees": [], "cook_pot": {} },
    "...": "one section per stateful autoload"
  }
}
```

### 5.5 State machines

**Life stage** (`CreatureInstance.stage` and `status`)
```mermaid
stateDiagram-v2
    [*] --> Egg: laid, found, bought or reborn
    Egg --> Baby: hatched
    Baby --> Child: growth ≥ threshold
    Child --> Teen: growth ≥ threshold
    Teen --> Adult: growth ≥ threshold
    Adult --> Elder: adult hours ≥ threshold
    Elder --> Enshrined: player enshrines
    Elder --> Reborn: Rebirth Rite or Phoenix
    Reborn --> [*]: new EggInstance with the same genome
    Enshrined --> [*]: LineageRecord + LegacyStar
    Baby --> Released
    Child --> Released
    Teen --> Released
    Adult --> Released
    Elder --> Released
    Released --> [*]: LineageRecord kept
    note right of Adult
        Special evolutions and diet awakenings
        are applied on Teen → Adult
    end note
```
Being on the strip or in the hall (stasis) is a separate `location` field. A creature in the hall keeps its stage but nothing advances.

**Egg incubation** (`EggInstance.state`)
```mermaid
stateDiagram-v2
    [*] --> Stored: added to inventory
    Stored --> Incubating: placed in a free incubator
    Incubating --> Chilled: warmth reaches 0
    Chilled --> Incubating: warmed (click, Salamander, heater upgrade)
    Incubating --> Stored: taken out (progress kept)
    Incubating --> Ready: progress ≥ needed
    Ready --> Hatched: player clicks (or auto-hatch)
    Hatched --> [*]: CreatureInstance created
```
Chilled only pauses progress. An egg can never be lost.

**Creature activity** (sim level: `CreatureInstance.activity`)
```mermaid
stateDiagram-v2
    [*] --> Idle
    Idle --> Eat: hungry and food reachable
    Idle --> Sleep: tired, or night for sleepy traits
    Idle --> Play: toy or friend nearby
    Idle --> Work: Adult with a duty and a task waiting
    Idle --> Sulk: happiness < 15
    Idle --> Sick: health < 30
    Eat --> Idle: full or food gone
    Sleep --> Idle: rested, or morning
    Play --> Idle: timer done
    Work --> Idle: task done
    Sulk --> Idle: happiness ≥ 30
    Sick --> Idle: cured, or health ≥ 50
    Idle --> Held: player drags or pets
    Held --> Idle: let go
```
- **How it chooses:** every 10 s of sim time, an idle creature scores each option (`sim/ActivityAI.gd`): need urgency × trait weights × aspect modifiers, plus a little randomness. It picks the best.
- **Held** is triggered from the view, when you drag or pet a creature.
- **Wandering** isn't a sim state: the view animates walking around while the sim says `Idle`.

**Garden plot** (`PlotState.state`) and **tree**
```mermaid
stateDiagram-v2
    [*] --> Locked
    Locked --> Empty: upgrade bought
    Empty --> Growing: seed planted, ready_at = now + grow time
    Growing --> Growing: watered, ready_at moves earlier
    Growing --> Ready: now ≥ ready_at
    Growing --> Empty: uprooted (seed lost)
    Ready --> Empty: harvested by the player, a Gardener or a Kamaitachi
```
```mermaid
stateDiagram-v2
    [*] --> Sapling: planted
    Sapling --> Mature: now ≥ mature_at
    Mature --> Fruiting: now ≥ next_fruit_at
    Fruiting --> Mature: fruit picked, next_fruit_at = now + interval
```

**Breeding nest** (`NestSlot.state`)
```mermaid
stateDiagram-v2
    [*] --> Available
    Available --> Paired: two adults assigned
    Paired --> Available: cancelled, or no longer eligible
    Paired --> Courting: neither is sick or sulking
    Courting --> Nesting: courtship time done
    Nesting --> Available: egg laid (genome rolled, combos checked), no cooldown
```

**Wild visitor** (`VisitorSession`)
```mermaid
stateDiagram-v2
    [*] --> NoLure
    NoLure --> Waiting: lure placed
    Waiting --> Visiting: roll succeeds (every 10 min, conditions met)
    Waiting --> NoLure: lure used up
    Visiting --> Trusting: fed or petted
    Trusting --> Gift: trust is full
    Visiting --> Left: stay time over
    Trusting --> Left: stay time over
    Gift --> Left: gift dropped (egg, seeds, materials, Gleam)
    Left --> Waiting: lure still active
    Left --> NoLure: lure used up
```

**App and window modes** (`WindowManager`)
```mermaid
stateDiagram-v2
    [*] --> Boot
    Boot --> FirstRun: no save
    Boot --> Strip: save loaded, everything resumes as it was
    FirstRun --> Strip: setup done (starter, hemisphere, sensitive creatures)
    state Strip {
        [*] --> Interactive
        Interactive --> ClickThrough: menu toggle
        ClickThrough --> Interactive: handle clicked
    }
    Strip --> Hidden: minimised
    Hidden --> Strip: restored
    Strip --> Quitting: quit
    Quitting --> [*]: saved
```
The Journal window opens and closes on its own, from any Strip state. **Windowed mode** (a settings option, and the fallback if the strip fails) uses the same states with a normal decorated window.

---

## 6. Autoloads and signals

**Registration order:** the order below. It's written down only in README.md once the project starts.

| # | Autoload | Owns | Main signals | Saved |
|---|---|---|---|---|
| 1 | `ContentDB` | All definitions, looked up by id; builds them from `content/` at startup. Applies the **content filter**: `is_available(id)` is false for switched-off mythologies and, if that setting is off, sensitive content. Every system that offers species or items asks it | `filter_changed` | No |
| 2 | `SettingsState` | User settings in a separate `user://settings.cfg` (ConfigFile), so a broken save never resets them: content filters, day/night source, strip layout, sound. Player-edited **name lists** live in `user://names.json`, with a reset per list | `setting_changed(key)`, `name_list_changed(mythology)` | Own files |
| 3 | `GameState` | Meta: seed, RNG states, id counters, first run, starter | `first_run_completed` | Yes |
| 4 | `SimClock` | Tick accumulator, sim time (play time), speed; `advance_world(seconds)` | `sim_advanced(dt)` | Yes |
| 5 | `WorldState` | Day phase, moon phase, season, weather, festivals (real clock) | `day_phase_changed`, `weather_changed`, `festival_started/ended` | Yes |
| 6 | `EconomyState` | Wallet | `currency_changed(id, total)` | Yes |
| 7 | `InventoryState` | Items, hotbar | `items_changed(id, qty)` | Yes |
| 8 | `UpgradeState` | Bought upgrades and their effects | `upgrade_bought(id)` | Yes |
| 9 | `HabitatState` | Strip layout, biomes, decor, capacity | `layout_changed` | Yes |
| 10 | `LineageState` | Lineage records, houses, relatedness queries | `record_added(id)` | Yes |
| 11 | `CreatureState` | Creatures, needs, activities, growth, stage changes, duties, drops | `creature_added/removed`, `stage_changed(id, from, to)`, `needs_changed(id)`, `activity_changed(id, a)`, `sickness_changed(id, sick)`, `drop_spawned(id, item, qty)` | Yes |
| 12 | `EggState` | Eggs and incubators | `egg_added`, `egg_ready`, `egg_hatched(egg_id, creature_id)` | Yes |
| 13 | `BreedingState` | Nests, pairing, combo resolution | `pair_state_changed(nest)`, `egg_laid(egg_id)`, `combo_discovered(id)` | Yes |
| 14 | `GardenState` | Plots, trees, cook pot (play time) | `plot_changed(i)`, `harvested(item, qty)`, `recipe_discovered(id)` | Yes |
| 15 | `VisitorState` | Lure, current visitor, trust, gifts | `visitor_arrived/left`, `gift_given` | Yes |
| 16 | `PeddlerState` | Visit schedule, stock, buying and selling | `peddler_arrived/left` | Yes |
| 17 | `BestiaryState` | Discoveries | `discovered(species_id, kind, value)` | Yes |
| 18 | `AchievementState` | Progress, unlocks | `achievement_unlocked(id)` | Yes |
| 19 | `LegacyState` | Enshrined stars, perks, Rebirth Rite | `star_added(record_id)` | Yes |
| 20 | `QuestState` | Legendary quest lines | `quest_step_completed(quest, step)` | Yes |
| 21 | `NotificationState` | Toast/bubble queue, Do-not-disturb | `notice_posted(notice)` | No |
| 22 | `WindowManager` | Strip placement, passthrough polygon, fps policy, Journal window | `strip_mode_changed(mode)` | No (uses settings) |
| 23 | `SaveManager` | Load and save, migrations, autosave, backups | `saved`, `loaded` | — |

**Example flow: an egg hatches**

```mermaid
sequenceDiagram
    participant SC as SimClock
    participant ES as EggState
    participant CS as CreatureState
    participant LS as LineageState
    participant BS as BestiaryState
    participant NS as NotificationState
    participant V as Strip view
    SC->>ES: advance(dt)
    ES-->>V: egg_ready(egg_id) → egg wobbles
    V->>ES: hatch(egg_id) (player click)
    ES->>CS: create_from_egg(egg) → expresses the Phenotype
    CS->>LS: register(record)
    ES-->>V: egg_hatched → hatch animation
    CS-->>V: creature_added → spawn CreatureView
    CS-->>BS: creature_added → record species and colors seen
    CS-->>NS: creature_added → "A Griffin hatched!"
```

**Advance order on each `SimClock` tick** (fixed, as in your other project):
1. `WorldState`: day phase, weather
2. `CreatureState`: needs, then activity choice, growth, stage changes, duties, drops
3. `EggState`: incubation, then `HabitatState`: the pond's catch (M2)
4. `BreedingState`: courting and nesting timers
5. `GardenState`: plots, trees and cook pot whose `_at` time has passed
6. `VisitorState`: lure rolls, stays
7. `PeddlerState`: visits

Every timer compares against `SimClock.sim_seconds`, so nothing can move while the game is closed.

**When a content filter changes** (`ContentDB.filter_changed`):
1. `CreatureState` moves owned creatures that are no longer available to the hall and sets `hidden_by_filter`; switching the setting back reverses it.
2. `EggState` hides their eggs the same way.
3. `VisitorState`, `PeddlerState`, `BreedingState` (combos) and `QuestState` stop offering what's filtered out.
4. The Journal panels refresh.

---

## 7. The desktop strip window

### 7.1 Placement
- `WindowManager` reads the chosen screen and edge from settings, then gets `DisplayServer.screen_get_usable_rect(screen)`, which leaves out the dock and top bar where the desktop reports them.
- For the default **bottom** edge: `size = (usable.size.x × width_fraction, window_height)` and `position = (usable.position.x + offset, usable.end.y − window_height)`. The window is as tall as the **focus panel** (about twice the bar); the bar fills its bottom part, and the space above the bar beside the panel is transparent and lets clicks through (§7.2).
- **Top** edge mirrors this. **Left and right** edges become a vertical strip (Later: it needs a vertical layout).
- It re-runs when the screen count or resolution changes (checked on focus and every 10 s) and when settings change.
- **Fractional scaling (GNOME + XWayland):** XWayland windows may look blurry. M0 tests `screen_get_scale()`; a settings option forces an integer scale.

### 7.2 Click-through (mouse passthrough)
- `DisplayServer.window_set_mouse_passthrough(polygon)` takes **one** polygon: the area that **receives** clicks. Everything outside it passes through to the apps underneath.
- We build a **skyline polygon**: the ground band, plus a raised rectangle over the focus panel and over every creature, item and open HUD element, all traced as one outline. Flyers in the sky band get a thin column down to the ground band so the shape stays a single polygon.
- It's rebuilt **4 times a second** from the hitboxes, with every block snapped outwards to an **8 art px grid**, and only sent to the OS when it changed. M0 found each change costly (about 4% of a core at 10 changes a second), so a walking creature should only change it when it crosses a grid line.
- **Click-through mode** (toggled from the menu): the polygon shrinks to a small handle in one corner, so the whole strip is decoration until you click the handle.
- **Windows caveat:** there, the passthrough region also *clips drawing*; anything outside it isn't drawn. The skyline already covers every visible sprite, but particles can get cut off, so the polygon gets a small margin.

### 7.3 Always-on-top and focus
- `WINDOW_FLAG_ALWAYS_ON_TOP` is set at startup. Some users report it gets lost after clicks ([Godot forum](https://forum.godotengine.org/t/how-can-i-click-through-the-screen-while-keeping-a-transparent-screen/64195)), so `WindowManager` **sets it again** on focus changes and every 30 s.
- **Evaluate `WINDOW_FLAG_NO_FOCUS` in M0:** clicking a creature shouldn't steal keyboard focus from your editor. Typing (names, search) happens in the Journal window, which focuses normally.
- **Workspaces, dock and Alt-Tab (M0 finding):** on a single GNOME screen the strip stays on one workspace, and as a normal window it shows in the dock and Alt-Tab. GNOME accepts `_NET_WM_STATE_STICKY` (every workspace) and `_NET_WM_STATE_SKIP_TASKBAR` / `SKIP_PAGER`, but Godot can't send them. A small **Linux/X11 GDExtension** (`native/src/mythos_x11.c`, built in M1) does this, together with the ICCCM input hint set to False: Godot sets no `WM_HINTS`, so GNOME gives the strip focus on every click (found in M0). It's plain C against the header Godot exports (`--dump-gdextension-interface`) and registers no classes. A thread finds this process's window titled "Mytho's Nest" (Godot adds " (DEBUG)" in debug builds) and applies the strip fixes. It also listens for the game's new windows (CreateNotify) and marks each one "no keyboard focus" before Godot maps it: Godot sets no `WM_HINTS`, so GNOME focused the Journal every time it opened, and Godot recreates the Journal's OS window on every open. GDScript reaches the helper through a Callable stored as `Engine` meta `mythos_x11`, wrapped by `WindowManager.set_ui_focus(window, mode)`. GNOME Wayland refuses `_NET_ACTIVE_WINDOW` for an X11 window while a Wayland app has focus (M1 test), so a window that needs typing accepts focus only while the pointer is over the control that starts it (the Journal's Rename), and the click moves the focus. Finally the thread turns SIGTERM, SIGHUP and SIGINT into `WM_DELETE_WINDOW`, so a logout or `kill` saves first (§9). It skips headless, editor and `--windowed` runs, and the game runs without it. (Godot's own `unfocusable` flag isn't enough: set before a window opens it makes the window unmanaged, with no title bar; set afterwards it only stops Godot's focus call on clicks.)
- **Window guard (M0):** every 3 s `WindowManager` checks that the strip is still windowed, in place and the right size, and puts it back if not. Godot's minimise/maximise-disabled flags don't change what GNOME allows on X11, and un-minimising needs `window_move_to_foreground()` (an activation request), not just `window_set_mode()`.

### 7.4 Linux: X11 vs. Wayland (you're on GNOME Wayland)
| Feature | Native Wayland | X11 / XWayland |
|---|---|---|
| App places its own window | **No** (the compositor decides) | Yes |
| App sets always-on-top | **No** (GNOME only offers a manual toggle) | Yes, through window-manager hints that Mutter honours for X11 windows |
| Click-through region | Unreliable ([Godot forum](https://forum.godotengine.org/t/transparent-app-in-linux/115022)) | Yes (XShape input region) |
| Transparency | Works in principle; known issues | Works with a compositor (GNOME always has one) |

**Decision:** pin the X11 driver. **M0 checks** all four features on your machine under XWayland. **Fallback** if anything fails: **Windowed mode**, a normal decorated window you place yourself. That mode always works on every platform and is also offered in settings.

**Not possible on any platform without OS-specific code:** reacting to typing or mouse activity in other apps, sitting on top of other apps' windows, global hotkeys. The design avoids depending on them.

### 7.5 The Journal and garden windows
- Each is a `Window` node created when needed (`embed_subwindows=false`, so it's a real OS window).
- They open in the usable area above the strip and remember their size and position in settings.
- Neither takes keyboard focus (§7.3) except while you type a name. The Journal is never always-on-top; the garden window has a pin button that sets `WINDOW_FLAG_ALWAYS_ON_TOP`, so you can keep it beside your work.
- Closing one frees its UI. Their panels read from the State autoloads only, so the garden keeps growing (GardenState on SimClock) while its window is closed.

### 7.6 Frame rate and energy policy
| Situation | `Engine.max_fps` | Notes |
|---|---|---|
| Visible, mouse over the strip, or the Journal or garden open | 30 | Smooth interaction |
| Visible, idle | 12 | Pixel art animates at 6–12 fps anyway. M0: 4.4% of a core vs. 5.5% at 20 |
| Unfocused for more than 5 minutes with nothing happening | 10 | |
| Minimised or hidden | 5 | The strip's root `visible = false`; the sim keeps running through SimClock |

Also: `OS.low_processor_usage_mode = true` while minimised; no per-frame memory allocation in views; `CPUParticles2D` (only a few particles; widest renderer support).

---

## 8. Time and simulation

### 8.1 Clocks
| Clock | Used for | Source |
|---|---|---|
| **Sim time** (`SimClock.sim_seconds`) | **Every timer:** needs, growth, activities, incubation, nesting, garden, trees, cook pot, Peddler visits, visitors, weather | Frame delta × speed setting, only while the game runs |
| **Local calendar** | Day phase, moon phase, season, festival dates | `Time.get_datetime_dict_from_system()`; moon from the synodic month (29.530588853 days) counted from a known new moon. Day phase can come from the in-game cycle instead (F1) |
| **Real date** (Unix) | Display only: "hatched on…", lineage dates | `Time.get_unix_time_from_system()` |

- **Tick:** `TICK_INTERVAL = 1.0 s` of sim time (pets don't need more), with an accumulator and `MAX_TICKS_PER_FRAME`, the same as your other project. `advance_world(seconds)` stays a single entry point, so tests and the balance sim can jump ahead quickly.
- **In-game day cycle (F1 setting):** day phase = `fmod(sim_seconds, DAY_LENGTH) / DAY_LENGTH`, with `DAY_LENGTH` = 2 hours of play.

### 8.2 No offline progress (Q14, Q46)
- **Loading** restores every State exactly as it was saved, and `SimClock` continues from the saved `sim_seconds`. Nothing is calculated for the time in between. `saved_at_unix` is only kept for information.
- **The computer going to sleep counts as closed.** On wake, the first frame can carry a huge `delta`. `SimClock` clamps any frame delta above 5 s to 0 and drops the backlog (the `MAX_TICKS_PER_FRAME` guard already does this), so a sleeping laptop doesn't fast-forward the game.
- **Minimised counts as open** (F6): the sim keeps ticking; only rendering stops (§7.6).
- **Saving on quit** matters more than ever, since the save is the whole state. See §9.

### 8.3 Clock tampering
With no offline time, changing the system clock can't speed anything up. It only moves the day phase, moon phase and festival dates, and that's harmless (Q66).

### 8.4 Randomness
- `RngUtil` keeps named streams (`genetics`, `visitors`, `weather`, `drops`, `ai`), each a `RandomNumberGenerator` seeded from `GameState.master_seed`. Their `state` is saved.
- Tests seed everything, so genetics distributions and balance runs can be repeated exactly.

---

## 9. Saves
- **Path:** `user://save/save.json`, which is `~/.local/share/mythos-nest/save/save.json` with the custom user dir.
- **Format:** JSON (§5.4); each stateful autoload has `to_save()`, `from_save()` and `reset()`.
- **Writing:** write to `save.tmp`, flush, then rename over `save.json`, so a crash never leaves half a file. Every 10 minutes the backups `save.bak1..3` rotate.
- **Reading:** if `save.json` doesn't parse, try `bak1`, then `bak2`, then `bak3`, and tell the player which one was loaded.
- **When it saves:** every 60 s while live, on losing focus, on minimise, on hatching and stage changes, and on quit (`get_tree().auto_accept_quit = false`, saving on `NOTIFICATION_WM_CLOSE_REQUEST`). On Linux the window helper turns SIGTERM, SIGHUP and SIGINT into that close request too (M1). Backups rotate on the first save of each run, then at most every 10 minutes.
- **Versions:** `SAVE_VERSION` plus a `_migrate()` chain of `if version < N:` blocks, each with its own test, the same as your other project.
- **Transfer:** export or import the whole save as one string (base64 of the compressed JSON) from Settings.
- **Size:** the creature list is small (tens to hundreds of creatures). Lineage records grow forever, but 10,000 records is about 3 MB of JSON, which still loads in well under 100 ms.

---

## 10. Rendering creatures

### 10.1 Indexed sprites and the palette shader
- Sprites are painted with **16 fixed index colors**, stored in the red channel as `slot × 16 + 8`:
  - main ramp ×4, secondary ramp ×4, accent ramp ×4
  - eyes ×2, outline ×1, highlight ×1
- `shaders/palette_swap.gdshader` reads the slot and looks up the final color:
  - `species_palettes` (16×2 per species: default, shiny), or
  - `standard_palettes` (16×12, shared), chosen by `palette_row`.
- **Morph palettes** (albino, leucistic, melanistic) are **computed in the shader** from the base palette by remapping lightness, with an eye override for albino. A species can ship a hand-made row instead.
- **Post effects:**
  - Pastel and Vivid: a saturation uniform
  - Inverse: inverts RGB, except the outline slot
  - Gilded: maps lightness to a gold ramp and adds a moving glint
  - Prismatic: rotates the hue over time
- **Aspects:** `#include`d shader parts, switched by `aspect_id`:
  - Radiant: rim glow
  - Corrupted: noise-masked veins
  - Celestial: starfield texture in screen space, masked to the main ramp
  - Spectral: alpha and a sine wobble
  - Crystalline: a facet texture with a sweep
  - Primal: an overlay texture for the markings; the 15% scale is set on the node
  - Overgrown: a moss and vine overlay texture, plus a petal particle scene
  - Abyssal: a dark gradient on the main ramp, bioluminescent spots that pulse, and a small `PointLight2D`-style glow sprite
  - Dream: a pastel shift, a soft glow, and drifting motes
- **Elements:** a `CPUParticles2D` scene per element, plus the accent ramp. For dual-element creatures, the accent ramp alternates between both elements.
- **Batching:** each creature has its own `ShaderMaterial` (unique uniforms). With 16 creatures or fewer, that's about 40 draw calls in total, which is trivial.

### 10.2 Sprite pipeline
- **Tools:** Aseprite, LibreSprite or **Pixelorama** (free, made with Godot). Indexed mode with the 16-slot template palette.
- **Files:** one sheet per stage, with animation tags: `idle`, `walk`, `sleep`, `eat`, `happy`, `sad`, plus `fly` for flyers.
- **Build tool:** `tools/build_spriteframes.gd` turns each sheet and its JSON into `assets/creatures/<id>/<stage>.tres` (`SpriteFrames`).
- **Body-plan templates:** each body plan has reference timing and frame counts, so animations feel the same across species.
- **Placeholders:** for M1–M3, a tool generates colored silhouettes per body plan, so systems never wait for art.
- **Giants** (Roc, Kraken, Primordial Trio): special "partial" sprites (talons and eye, tentacles) anchored to the edge of the strip.

---

## 11. Adding content without code
| To add | Steps |
|---|---|
| **A species** | 1. Add an entry to `content/DefaultSpecies.gd`. 2. Add sprites and `palettes.png` to `assets/creatures/<id>/`. 3. Add lore to `content/lore/`. 4. Optionally add combos (`DefaultCombos.gd`) and visitor rules (`DefaultVisitors.gd`). 5. Run `tools/run_tests.sh`. Only a **new kind** of quirk needs code in `sim/quirks/`; existing quirks are reused by id |
| **A standard palette** | Add a row to `assets/palettes/standard.png` and an entry in `DefaultPalettes.gd` |
| **A morph** | Add an entry in `DefaultMorphs.gd` (inheritance, odds, stacking priority). A new shader flag only if it needs a new effect |
| **An aspect** | Add an entry in `DefaultAspects.gd` (modifiers, awaken food) and a shader part plus overlay texture |
| **A crop or tree** | Add entries in `DefaultCrops.gd` / `DefaultTrees.gd` and an icon |
| **A recipe** | Add an entry in `DefaultRecipes.gd` |
| **A festival** | Add an entry in `DefaultEvents.gd` (dates, visitors, decor) |
| **A mythology** | Add an entry in `DefaultMythologies.gd` and a default name list `content/names/<id>.txt`. The Settings toggle appears automatically |
| **Names** | Edit `content/names/<id>.txt` (one name per line). These are the defaults behind each list's **Reset** button; players' own edits live in `user://names.json` |

**The content validation test** checks that every species has:
- sprites for every stage and animation
- a palette file
- valid elements, aspects and families
- at least one known mythology tag
- lore text
- at least one way to obtain it **without breeding** (Q36)

It also checks that:
- every combo, recipe and visitor rule points at ids that exist
- every `phase = mvp` species is complete
- every mythology has a name list
- every combo's result has another route, so switching a mythology off never strands a species

Failing content can't ship by accident.

---

## 12. Performance budget
| Metric | Target (idle, strip visible, 12 creatures) |
|---|---|
| CPU | **At most 1.5 points above an empty Godot window** of the same size (M0: an empty window costs 3–5% of one core on X11, so the original "< 2%" isn't reachable). M0 result: 4.4% at the 12 fps idle cap |
| RAM | < 150 MB proportional (PSS); M0: 126 MB, of which 54 MB is the game's own |
| VRAM | < 100 MB |
| Startup to strip visible | < 2 s |
| Save | < 50 ms, off the frame where possible |
| Draw calls | < 60 |

M0 measured the baseline on your machine (DECISIONS.md, "M0"); M2 and M6 check against these targets with `tools/m0_measure.sh`. Two M0 lessons: hidden UI must not query the window system, and the click polygon must only change when something crosses its 8 px grid.

---

## 13. Tests and tools
**Test suites**, run headless with `tools/run_tests.sh` (`GODOT` defaults to `../Godot_v4.7.2-stable_linux.x86_64`, as in your other project):
- `test_01_growth`: stage thresholds, rarity and care multipliers, speed setting
- `test_02_needs`: drain, sickness, care multiplier
- `test_03_genetics`: 10,000-sample distributions for alleles, recessives, mutations, shinies (within ±2% of the design odds)
- `test_04_combos`: every combo is reachable; conditions are respected; no cooldown
- `test_05_pause`: saving, then loading after any amount of real time, changes nothing; a huge frame delta (sleep/wake) is dropped; the speed setting
- `test_06_save`: round trip, atomic write, falling back to a backup, every migration
- `test_07_content`: content validation (§11)
- `test_08_garden`: play-time growth, day/night/rain bonuses, watering, trees, cook pot
- `test_09_lineage`: generations, relatedness blocks, a 10,000-record stress test
- `test_10_strip_math`: strip placement and the skyline polygon (pure functions)
- `test_11_filters`: switching a mythology or the sensitive setting off removes its species and items from every source, hides owned ones in the hall, and restores them when switched back on
- `test_12_names`: default lists load; player edits persist; reset brings back the default list

**Tools:**
- `tools/balance_sim.gd` + `run_balance.sh`: simulates player profiles ("office worker: on 8 h a day, a check every 45 min", "evening player: 2 h", "always on: 16 h", "weekend only"). Only the hours the game is open count. It reports time to the first Adult, the first breeding, the first awakening and the first rare color. It also checks the rare routes (Q36, F5): for each of the 25 species that would otherwise need breeding, the rare route should take about 3× as long as breeding it.
- `tools/VariantGallery.tscn`: every element × aspect × color for one species on one screen.
- Screenshot tools for the strip and the Journal, the same idea as your `ui_screenshots`.

---

## 14. Risks
| # | Risk | Likelihood / impact | How to reduce it |
|---|---|---|---|
| 1 | GNOME Wayland window behaviour (always-on-top, click-through, placement) fails or is flaky | High / High | **M0 spike first**; pin X11/XWayland; set flags again regularly; Windowed mode as a fallback that's always there; write the results in DECISIONS.md |
| 2 | **Art volume:** about 48 species × 5 stages × 6 animations | High / High | Palette pipeline (no sprites per variant); body-plan templates; small sprites; placeholders until M6; MVP of 12; decide early who makes the art (Q43) |
| 3 | Timers feel grindy or too fast | Medium / High | Balance sim tool, speed setting, PLAYTEST.md after every milestone, all numbers in one constants table |
| 4 | Scope creep (85+ species, many systems) | High / Medium | MVP / 1.0 / Later phases in the content (`phase` field); a cut list in DECISIONS.md; the "Later" items are explicitly optional |
| 5 | Genetics confuse players | Medium / Medium | Gene Lens, predicted odds in the Breeding panel, bestiary tips, only a few genes |
| 6 | Lost or corrupted saves | Low / High | Atomic writes, 3 backups, migration tests, export string |
| 7 | CPU or battery drain in the background | Medium / Medium | fps policy (§7.6), Compatibility renderer, measured in M0, M2 and M6 |
| 8 | Sacred or sensitive content upsets players | Medium / Medium | First-launch choice plus per-mythology toggles (game design §5.5), the `sensitive` flag and `sensitivity_note` on every such entry, respectful lore, a review pass before release |
| 8b | Content filters strand things (a quest or combo with no available creatures) | Medium / Low | Quests and combos hide with their creatures; every species has a non-breeding route; `test_11_filters` |
| 8c | Day-only players never see night content (no offline time + real clock) | High / Medium | Night-favoured, never night-only; the Moon Lantern; an in-game day cycle setting (F1) |
| 9 | Blurry rendering under XWayland with fractional scaling | Medium / Low | Integer scale option; test in M0 |
| 10 | Windows: the click-through region also clips drawing | Certain / Low | The skyline covers all sprites, with a margin; tested on Windows in M8 (or earlier, Q10) |
| 11 | The desktop pet annoys you (steals focus, pings too much) | Medium / Medium | No-focus flag, Do-not-disturb, no pop-ups, gentle sounds that are off by default |
| 12 | Godot upgrades (4.7 → 4.8+) change window or display-server behaviour | Low / Medium | Pin the version in README; the M0 checklist doubles as a regression list |
