# DECISIONS

The decision log for Mytho's Nest. Newest sections go at the bottom. The design itself is in [docs/game-design.md](docs/game-design.md) and [docs/technical-design.md](docs/technical-design.md); the original questions are in [docs/questions.md](docs/questions.md).

## Planning answers (2026-12-18)

"You" = your answer. "Default" = you skipped it, so the recommended default from questions.md applies.

### Your answers
| Q | Decision | What it changed in the design |
|---|---|---|
| 1 | Working title **Mytho's Nest** (may change later) | Docs and `project.godot` renamed. The repo folder stays `pet-game` |
| 8 | Pillar order: **Out of the way → Gentle → Collection → Individual → Respect** | Pillars reordered in game design §1.2 |
| 14, 46, 66 | **Nothing happens while the game is closed.** No offline progress at all, the garden included | Every timer runs on play time (SimClock). The offline catch-up, needs floors and the "while you were away" card are gone. A computer going to sleep counts as closed. The Baku is redesigned. Pacing is rescaled to play time: Adult is 100 growth hours, and garden and tree timers are shorter |
| 21 | **Every creature stays as its original** (no "inspired by" replacements). A **first-launch setting** decides whether sensitive or sacred creatures are included, and there's **a toggle per mythology** (all on by default) | Game design §5.5 rewritten; ⚠ now means "hidden when the sensitive setting is off". The content filter goes in `ContentDB`; `SpeciesData` gets `mythologies` and `sensitive` |
| 27 | Aspects: add **Overgrown, Abyssal and Dream** (not Clockwork) | 9 aspects plus Normal; new aspect crops and shader parts; about 32,000 visual combinations |
| 36 | **Breed as often as you like; breeding is optional.** It's a way to target specific traits, never a requirement | No cooldown, no friendship or mood gate. Every breedable species also has a non-breeding route (a rare visitor or a Peddler egg). The content test checks this |
| 49 | **Don't avoid sacred plants** | Soma, Haoma, Sacred Lotus, Tulsi, Bodhi tree, Mistletoe, Ash of Yggdrasil and Ceiba added. They follow the same sensitive and mythology settings (follow-up F4) |
| 58 | Auto-suggested names plus your own naming, and **the name lists can be edited by players, with a reset button** | Default lists per mythology in `content/names/`; player edits in `user://names.json`; an editor in Settings |
| 61 | Reuse `incremental-cultivation` conventions **only where they make sense** (for example, no offline progress) | Technical design §2.2 notes what is and isn't carried over |
| 62 | **Claude commits and pushes when appropriate** | Work goes on a branch per milestone (this planning work is on `design-plan`) and is pushed to `origin` |
| 66 | No offline time; otherwise the default (don't fight clock changes) | Changing the clock can't speed anything up; it only moves day/night and festival dates |

### Defaults (you skipped these)
| Q | Decision |
|---|---|
| 2 | You're the Keeper of a Sanctuary, with a Keeper's Journal; a light "fading myths" premise |
| 3 | Currencies: Gleam, Essence and Stardust |
| 4 | Cozy and whimsical, gently humorous, quietly mythic at night |
| 5 | All ages; spooky at most |
| 6 | Personal-first, but built release-ready; decide on a release after M6 |
| 7 | Bestiary lore, legendary quest lines, a Peddler with some personality; no cutscenes |
| 9 | Bottom of the primary monitor, full width, about 160 px at 2×; configurable |
| 10 | Linux first; Windows tested from M6; no macOS for now |
| 11 | Run under XWayland (pinned X11 driver); Windowed mode as the fallback; M0 checks it first |
| 12 | Empty areas pass clicks through, plus a full click-through mode with a handle |
| 13 | No tray icon, taskbar hiding or hotkeys for the MVP |
| 15 | Pacing: first Adult after about 1–1.5 working days, Adult lasts 2–3 weeks; speed setting 0.5× / 1× / 2× (rescaled for play time only) |
| 16 | Click to hatch; auto-hatch is an option |
| 17 | No death: elders stay, or you Enshrine them or perform a Rebirth |
| 18 | Neglect leaves no lasting mark |
| 19 | Follow the real clock (day and night, moon, festivals). See follow-up F1 about night content |
| 20 | Ask for the hemisphere on first launch |
| 22 | 12 species for the MVP, about 48 for 1.0 |
| 23 | Starters: Western Dragon, Griffin, Kelpie, each with a clutch-mate egg |
| 24 | Skip human-faced creatures for 1.0; animal-headed versions later |
| 25 | Giants that only partly fit on screen: yes |
| 26 | MVP roster as listed |
| 28 | Elements: Fire, Water, Earth, Air, Storm, Frost, Nature, Metal |
| 29 | Shiny odds 1/1024, boostable up to 1/64, odds shown |
| 30 | Morph stacking as in game design §7.3 |
| 31 | Eggs show their family and an element tint; colors are a surprise; a faint shimmer on shiny eggs |
| 32 | No sexes; cosmetic pair forms (feng and huang, komainu) |
| 33 | Elders can't breed |
| 34 | Block parent × child and full siblings; no other penalty |
| 35 | Genes visible after an early Gene Lens upgrade |
| 37 | Combos hidden, with hints |
| 38 | No trading for 1.0 |
| 39 | All needs kept; mild sickness; the auto-feeder comes early |
| 40 | Adults automate most chores through duties |
| 41 | Pixel art, frame by frame, 32–64 px, 2–3× scale |
| 42 | A 48-color master palette with dark colored outlines |
| 43 | Placeholder silhouettes until M6; decide the real art source by M3 |
| 44 | Soft ambience and creature chirps; music off by default |
| 45 | Quiet sounds; a chime only for hatching and rare events |
| 47 | Pests: Later, and gentle |
| 48 | Cooking: timers plus recipe discovery |
| 50 | No monetisation in-game |
| 51 | The MVP has Gleam only; Essences and Stardust come in 1.0 |
| 52 | The Peddler sells Common and Uncommon eggs, plus a rare one now and then; never legendaries |
| 53 | In-game achievements only, kept Steam-ready |
| 54 | Management happens in a separate Journal window |
| 55 | Quiet notifications: no pop-ups; Do-not-disturb hours |
| 56 | Radial menu plus a 6-slot hotbar |
| 57 | Morphs get text labels and icons; reduced-motion mode |
| 59 | No deadline; milestones of about 1–2 weeks each |
| 60 | Milestones M0–M8, starting with the M0 window spike |
| 63 | Commit the restructure and write a new README (done on `design-plan`) |
| 64 | Switch to the Compatibility renderer if M0 confirms that transparency works |
| 65 | Content as GDScript tables |
| 67 | No modding support planned |
| 68 | No telemetry; local logs only |

### Follow-ups raised by these answers
These are in [docs/questions.md](docs/questions.md) (F1–F6). F5 is answered; for the rest, the defaults apply until you answer:
- **F1:** Day/night follows the real clock, so a day-only player never sees night. Night-favoured content is never night-only, a Moon Lantern makes the strip count as night, and a setting offers an in-game day cycle instead.
- **F2:** If you switch off a mythology (or sensitive creatures) after you already own those creatures, they move to the hall and are hidden. They're never deleted, and they come back when you switch it on again.
- **F3:** A species from several mythologies (such as the Nine-tailed Fox) stays available if *any* of its mythologies is on.
- **F4:** Sacred plants follow the same sensitive and mythology settings as creatures.
- **F5 (answered 2026-12-18):** All 25 species that could only be bred now also come as a rare visitor or a rare Peddler egg, at lower odds than breeding (about 3× as long on average; game design §11.1, "Rare routes").
- **F6:** Time keeps running while the game is minimised (it's still open), but not while the computer is asleep.

## M0: strip window test (2026-12-18)

**Machine:** Ubuntu with GNOME Shell 50.1 on Wayland; Intel Arc (Meteor Lake) graphics, Mesa 26.2; one 2880×1800 laptop screen at 200%, with XWayland native scaling on; 22 CPU threads. Godot 4.7.2.
**How it was measured:** `tools/m0_measure.sh` launched the strip once per driver and renderer. Window facts were read back from the X server (`xprop`, `xwininfo`, `tools/m0_x11_probe.py`). CPU came from `/proc` over 10 s, after 9 s of warm-up. Numbers are % of **one** core.

### What works (checked automatically)
| Check | Result |
|---|---|
| Placement | ✅ Asked for 0,1480 at 2880×320; got exactly that. The usable area leaves out the 64 px top bar. The dock doesn't reserve space at the bottom, so the strip sits on the screen edge |
| Pixel scale | ✅ X11 reports screen scale 1.0 but 242 DPI, so the strip picks 4 physical px per art px (2× art on a 200% screen). Because of XWayland native scaling, it's crisp, not blurry |
| Transparency, borderless | ✅ With both renderers |
| Always on top | ✅ The window is marked `_NET_WM_STATE_ABOVE`, and it stayed on top in your hands-on check |
| Click-through | ✅ The click region the X server holds matches the plan: empty sky passes clicks through; the ground band, creatures and the egg handle take them |

### What needs fixing
| Issue | Finding | Decision |
|---|---|---|
| **Workspaces** | GNOME keeps windows on one workspace (`workspaces-only-on-primary`), so switching workspaces leaves the strip behind | GNOME accepts a request to show it on every workspace (`_NET_WM_STATE_STICKY`), but Godot can't send one. **Add a small Linux/X11 helper** (a GDExtension, in M1), and **apply it from `tools/m0_try.sh`** until then |
| **Dock and Alt-Tab** | The strip is a normal window, so it shows in the dock and Alt-Tab | GNOME accepts `_NET_WM_STATE_SKIP_TASKBAR` and `SKIP_PAGER`; the same helper sends them |
| **Keyboard focus** | Godot reports its no-focus flag as set, but sets no `WM_HINTS`, which X11 reads as "accepts focus". GNOME gave the strip focus when it opened, and **clicking it took focus from what you were typing (your check 3)** | The helper sets the ICCCM input hint to False. GNOME accepts it, and your re-check passed: typing continues after clicking a creature |
| **Strip vanished once (your check 4)** | Most likely minimised: with keyboard focus, a shortcut like Super+H minimises it, and with no dock or Alt-Tab entry nothing brings it back. Godot's "minimise/maximise disabled" flags don't change what GNOME allows on X11, and Godot's un-minimise call alone doesn't work either | 1. Without focus, shortcuts never reach the strip. 2. **A guard in `WindowManager`** checks every 3 s and puts the strip back if it's minimised, maximised, moved or resized. Un-minimising needs an activation request (`window_move_to_foreground()`); tested: back within about a second, without taking focus |
| **Native Wayland** | Runs and draws, but GNOME ignores the requested position, and nothing can keep it on top | Keep **pinning X11** (decided in planning; now confirmed) |

### CPU and memory
| Configuration (strip idle, 20 fps unless noted) | Godot CPU |
|---|---|
| First version: audio on, hidden panel polling the window, click region sent ~10×/s | 11–12% |
| Silent audio driver | −2 points (Godot mixes silence non-stop) |
| Hidden M0 panel no longer asking the window system for its state | −3.5 points |
| Click region snapped to an 8 art px grid, rebuilt 4×/s, sent only when changed | −1 point (it was ~4 points at 10 updates a second) |
| **Final, 20 fps** | **5.5%** |
| **Final, 12 fps (new idle default)** | **4.4%** |
| An *empty* Godot window of the same size, 20 fps | 5.1% |
| An empty Godot window, 1 fps | 3.0% (Godot's X11 input thread checks for events 100×/s) |
| Native Wayland, 20 fps (unusable for the strip; for comparison) | 5.2% |
| GNOME Shell + XWayland, with vs. without the strip | no measurable difference (their idle use varies 15–20% from run to run) |

| Renderer | Memory, proportional (PSS) | Godot's own memory | CPU |
|---|---|---|---|
| **Compatibility** | **126 MB** | **54 MB** | ~same |
| Forward+ | 165 MB | 89 MB | ~same |

RSS reads 181 MB for Compatibility, but that counts shared graphics-driver libraries in full.

### Decisions
1. **Renderer: Compatibility** (Q64). Same CPU, about 35 MB less memory.
2. **Display server: X11 through XWayland**, as planned.
3. **CPU budget revised.** "< 2% of one core" isn't reachable with Godot on X11: an empty Godot window already uses 3–5%. **New target: at most 1.5 points above an empty Godot window of the same size.** Today it's +0.4 at 20 fps, and 4.4% in absolute terms at the 12 fps idle cap (about 0.2% of this laptop's whole CPU).
4. **Idle frame cap 12** (was 20), 30 while the mouse is over the strip.
5. **Audio driver set to Dummy** until the game has sound. When sound is added (sounds are off by default), audio only starts when you switch it on.
6. **The click region is snapped to an 8 art px grid** and only sent when it changes.
7. **Anything hidden must not poll the window system.** `WindowManager.report()` is a round trip to the X server.
8. **A Linux/X11 helper (GDExtension) is needed** for: all workspaces (`_NET_WM_STATE_STICKY`), staying out of the dock and Alt-Tab (`SKIP_TASKBAR`, `SKIP_PAGER`) and never taking focus (input hint False). It's planned for M1. Until then `tools/m0_try.sh` applies all three from outside.
9. **The window guard** (every 3 s, in GDScript) puts the strip back if anything minimises, maximises, moves or resizes it.

### Your hands-on checks (2026-12-18, with `tools/m0_try.sh`)
| # | Check | Result |
|---|---|---|
| 1 | Stays on top while you click and maximise other windows | ✅ |
| 2 | Empty area above the grass passes clicks through; grass and creatures catch them | ✅ |
| 3 | Clicking a creature leaves keyboard focus where it was | ❌ at first: you couldn't keep typing. ✅ after the input-hint fix (re-checked) |
| 4 | Comes along when you switch workspace | ✅ It also vanished once and you couldn't reproduce it; most likely a minimise (above), now guarded |
| 5 | Absent from the dock and Alt-Tab | ✅ Absent from the dock (Alt-Tab not reported) |
| 6 | Crisp pixels | ✅ |
| 7 | Click-through mode: only the egg takes clicks; clicking it switches back | ✅ |
| 8 | Fullscreen video | The strip doesn't cover the video; the video shrinks so both stay visible. Fine as it is |

**M0 is done (2026-12-18).** Every check passes on this machine, with the three X11 fixes applied from outside; M1 builds them into the game as a GDExtension.

---

## M1: vertical slice (2026-12-18)

Built on branch `m1-vertical-slice`: one species (Western Dragon) from egg to Adult, Hunger and Happiness, feed and pet, SimClock, JSON saves, nothing happening while the game is closed, a minimal Journal, and the Linux window helper.

### Rules settled while building it
Where the design left a number or a detail open, this is what M1 uses. All of it is easy to tune.

| # | Topic | Decision |
|---|---|---|
| 1 | Need drain | The design's drain times (Hunger 4 h, Happiness 6 h) are for an **Adult**. Other stages drain faster or slower by their multiplier relative to the Adult's ×0.8: a Baby gets hungry in about 2.1 h, a Teen in 3.2 h |
| 2 | Care multiplier | 0.5–1.25 from the average of the active needs. **Hunger at 0 halves growth on top of that**, as the needs table says. A creature is never harmed (Q17) |
| 3 | Numbers | Needs start at 80 when a creature hatches. Pond fish +40 Hunger, Sunwheat +30. Liked food (a dragon likes fish, meat, spice) adds +8 Happiness. A creature turns food down above 95 Hunger. A pet adds +12 Happiness, counting once per 30 s of play (it always shows a heart). Bond grows with petting (+1) and feeding (+0.5) but doesn't do anything yet |
| 4 | Food supply | Unlimited in M1. Inventory and the economy come in M2, and the garden in M5 |
| 5 | First run | The starter egg goes straight into the incubator. The first-launch setup screen (starter choice, content filters, Q21) comes in M6 |
| 6 | Where you feed | The strip never takes keyboard focus. So feeding happens in a small **care bar** above the creature you click, and renaming happens in the Journal, which is a normal window |
| 7 | Hatching | Click the egg (Q16). The auto-hatch option exists as `-- --auto-hatch` until the settings screen (M7) |
| 8 | Saves | `user://save/save.json`. The backups (`bak1..3`) rotate on the first save of each run, then at most every 10 min. Besides the 60 s autosave, the game saves on hatching, on every stage change, when the Journal loses focus, and on quit |
| 9 | Logout and `kill` | The helper turns SIGTERM, SIGHUP and SIGINT into a normal close request, so the game saves first. A second signal, or 5 s without exiting, ends it the default way |
| 10 | The helper | Plain C against Godot's own `gdextension_interface.h`: no godot-cpp, no scons, nothing downloaded. It's built by `tools/build_native.sh` and isn't in git. Without it the game still runs, just without the window fixes |
| 11 | Random numbers | The 64-bit RNG state is saved as a string, because JSON numbers are doubles and would round it |
| 12 | Journal and the keyboard | From your hands-on check: the name is plain text with a **Rename** button. The text field only exists while you rename: Enter saves, Escape cancels, and switching away or closing the Journal saves what you typed. The Journal's buttons ignore the keyboard, so stray typing never feeds, pets or renames |
| 13 | The Journal never takes focus | Also from your check: opening the Journal took your keyboard focus. Now the helper gives every window of the game "no keyboard focus" before it appears, so opening the Journal and clicking its buttons leave your typing where it was. Only renaming needs the keyboard. GNOME Wayland won't move focus to an X11 window on request while a Wayland app has it (tested), but a click does. So the Journal accepts focus only while the pointer is over **Rename** and while the name field is open |

### Checked automatically
| Check | Result |
|---|---|
| Headless tests | ✅ 44 passed, 210 checks (growth table, care multiplier, drain times, clock, hatching, feeding, petting, saves, backups, old or broken files, the Journal and the keyboard) |
| Egg to Adult with the needs kept around 77% | ✅ 9.3 h of play after hatching (plus 30 min of incubation) |
| A neglected dragon | ✅ Still a Child after 10 h of play; reaches Adult in the end and is never harmed |
| Save round trip | ✅ Every saved field comes back exactly, including the RNG sequence |
| Nothing changes while closed | ✅ A save made "three days ago" loads unchanged. Live: closed at 4439 s of play, reopened at 4439 s |
| A broken save.json | ✅ The newest backup loads, and the Journal says so |
| Helper on the live strip | ✅ Every workspace, no dock or Alt-Tab, input hint False |
| Journal opening | ✅ The helper marks it "no keyboard focus" before it appears, and the focused window stays the same while it's open and after it closes |
| `kill` (SIGTERM) | ✅ Saves, then exits with code 0 within 1 s. Before the fix, up to 60 s of play was lost |
| CPU at idle (12 fps), measured side by side, twice each | Empty Godot window 4.4%, M1 strip **5.0%** (+0.6, budget +1.5) |

### Your hands-on checks (with `tools/m1_try.sh`, 60× speed)
| # | Check | Result |
|---|---|---|
| 1 | The egg wobbles in the nest when it's ready; clicking it hatches a dragon with a name | ✅ Bramble hatched |
| 2 | Clicking the dragon shows a heart and the care bar; feeding plays a little hop | ✅ No problems noticed |
| 3 | Typing elsewhere isn't interrupted by clicking on the strip | ✅ No problems noticed |
| 4 | The book opens the Journal; renaming there shows on the strip when you hover the dragon | ✅ after two fixes. First the always-open name field caught your typing (rule 12); then opening the Journal still took focus (rule 13). Re-checked: focus stays where it was when the Journal opens, and renaming works (Bramble → Flame) |
| 5 | The dragon grows Baby → Child → Teen → Adult in about 10 min at 60× (if you keep it fed) | Not reached yet: your runs got Bramble to Child (the automatic test covers the full growth) |
| 6 | **Quit game** in the Journal, then start again: everything is where you left it | ✅ Three restarts; the save shows growth and the play clock carrying on exactly, and the backups rotating |
| 7 | The strip is on every workspace and not in the dock or Alt-Tab, without `m0_try.sh` | ✅ No problems noticed |

**M1 is done (2026-12-18).** Six of the seven hands-on checks pass. Growing all the way to Adult was left to the automatic test (about 9.3 h of play with good care), by your call.

## The look, decided after M1 (2026-12-18)
Your input: more like a tamagotchi, with a small area in the right corner for the focused creature; keep the bar underneath for the group, like Twitch Stream Avatars; and a garden that looks like a mix of Rusty's Retirement and Stardew Valley. Written into the game design §2 and §3.

| # | Decision | What it means |
|---|---|---|
| 1 | **Focus panel** | A tamagotchi-style handheld at the right end of the bar, rising to about twice the bar's height. It shows the focused creature large, with its needs and care buttons, and holds the hotbar. It replaces M1's care bar (game design §3.2) |
| 2 | **Its look** | A device in our own rounded shape with rune-stone buttons and a full-colour pixel screen, so color variants still show. Not egg-shaped, since that's Bandai's Tamagotchi look |
| 3 | **The bar** | Stays the home of the whole group. Creatures walk along it like Stream Avatars, each with a small **name tag** always shown (a setting switches to hover-only) |
| 4 | **Garden** | Its own window: a small farm seen slightly from above, in our own art. From Rusty's Retirement: leave it open beside your work while creatures on garden duty tend it. From Stardew Valley: tilled plots, crops readable at every stage. A garden gate on the bar opens it and shows when something is ripe; a pin keeps the window on top (§3.3) |
| 5 | **Which creature is focused** (my default) | The last one you clicked on the bar or picked in the Journal; a fresh game shows the egg. Easy to change |
| 6 | **When** | The focus panel and name tags come with M2 (core care, which adds the other needs and their buttons); the garden window with M5 |

## M2: core care (2026-12-18)

Built on branch `m2-core-care`: four species from egg to Elder, all five needs, sickness, personalities, activities (sleep, play, bathing, sulking, eating at the feeder), two habitats, the pond, the auto-feeder, Gleam, the Peddler, the focus panel and name tags, and a balance sim. Your two choices: **Starters + Salamander** as the species, and **limited food with gentle sources**.

### Rules settled while building it
Where the design left a number or a detail open, this is what M2 uses. All of it is easy to tune.

| # | Topic | Decision |
|---|---|---|
| 1 | Needs | Five needs. Energy falls over about 6 h awake and is refilled by sleep, which is automatic, so it isn't part of the care multiplier. Cleanliness falls over 8 h. Health falls only after an hour at 0 Hunger (or two at 0 Cleanliness), taking 8 h to empty, and recovers otherwise |
| 2 | Sickness | Below 30 Health a creature is sick: it rests and grows at half speed until Health is back to 50. A healing herb gives +40 Health. Never death (Q17) |
| 3 | Growth floor | The care multiplier (0.5 to 1.25, plus up to 0.1 for bond) is halved when starving and again when sick, but **never below ×0.25**. Added after the balance sim: with no care at all, stacking took 53 h to reach Adult. Now it takes about 30 h, and nothing is ever lost |
| 4 | Personalities | One trait at hatch, a second 40% of the time, never two opposites. Twelve traits, each nudging a few numbers (Lazy tires slower, Neat stays clean, Curious finds more Gleam…; the table is in `sim/Traits.gd`). Creatures from an M1 save get theirs when it loads |
| 5 | Activities | Every 10 s of play an idle creature picks what to do. **Sleep:** naps below 20 Energy by day (60 at night), falls asleep where it stands at 0, wakes at 95 (100 at night). **Sulk:** below 15 Happiness until 30. **Play:** with an awake friend in the same habitat, 30 to 60 s, both lift their mood. **Bathe** at the pond below 35 Cleanliness (60 for water lovers); the water counts after a 30 s walk. **Eat** at the feeder below 40 Hunger |
| 6 | Night | 21:00 to 06:00 by your computer's clock. `--night=on/off` pins it for testing. Weather and the moon come later |
| 7 | Care actions | **Feed** takes food from your pantry, wakes a sleeper, and is refused above 95 Hunger. **Pet**: +12 Happiness once per 30 s, never wakes. **Play**: +15 Happiness for 8 Energy and 3 Hunger; refused when tired (below 10), sick, or within a minute of the last game. **Clean**: +40 Cleanliness, +3 Happiness. A refusal shows why ("Too tired") |
| 8 | Bond | Pet +1, play +1, feed +0.5, clean +0.5. It fades by one point per 12 h of play |
| 9 | Elders | After 100 Adult hours. They sleep more, and the young (Teen and younger) in the same habitat grow 15% faster |
| 10 | Species | Western Dragon, Griffin and Kelpie (Uncommon) and the Salamander (Common, so it grows up in three quarters of the time). The Salamander's quirk is in: while it's awake on the strip, the incubator works 25% faster. The others' quirks come in M6 |
| 11 | Habitats | Two segments, **Meadow** (air, earth, nature) and **Volcano** (fire, metal). A creature whose element belongs there feels at home: its Happiness falls 25% slower. Newborns go to a habitat that suits them, else to the emptier one. The Kelpie's Lake shore comes later; until then it lives wherever you put it |
| 12 | Strip capacity | 4 creatures. More rest in the **hall** (nothing drains, nothing grows) until you swap them in from the Journal |
| 13 | Food | Your choice: limited, with gentle sources. A new game starts with 8 pond fish, 8 sunwheat, 2 ember peppers and a healing herb. The pond catches a fish every 20 min of play, with up to 4 waiting (click the pond). Running out only slows growth |
| 14 | Auto-feeder | An upgrade for 40 Gleam, bought in the Journal **any time**. I first had the Peddler sell it, but the balance sim showed that people who check in rarely kept missing the visits. It holds 8 servings: click it (or drop food on it) to fill it from the pantry, staples first. Hungry creatures walk over and eat, choosing food they like |
| 15 | Gleam | You start with 30. An awake, healthy creature drops Gleam about every 10 min of play (×1.5 at 70+ Happiness, ×0.5 below 30): 1 from Babies and Children, 2 from Teens, 3 from Adults and Elders. Click a drop to pick it up; past 8 on the ground, the oldest is picked up for you |
| 16 | The Peddler | First visit 20 min into a game, then every 3 to 6 h of play, staying 45 min. Sells fish (4 Gleam), sunwheat (3), ember pepper (6), healing herb (10) and one egg of a species you can have (Common 80, Uncommon 120). Buys staples at half price. A bought egg waits in storage until the incubator is free |
| 17 | Strip layout | Nest, Meadow, Volcano, pond, focus panel, left to right. The feeder sits where the two habitats meet; the Peddler's cart stops at the start of the Meadow (the Wild Edge comes with visitors) |
| 18 | The Journal | Still the minimal one (the full redesign is M4), now with personality, habitat, Play and Clean, the pantry, upgrades and the Peddler's stall |

### Checked automatically
| Check | Result |
|---|---|
| Headless tests | ✅ 74 passed, 372 checks (new: care, sleep, play, cleaning, sickness, sulking, elders, bond, habitats, the hall, the pantry, the pond, the feeder, Gleam, upgrades, the Peddler, the egg queue, the Salamander, saving all of it) |
| Balance sim (`tools/run_balance.sh`, [report](docs/balance-m2.md)) | ✅ With care, Uncommon species reach Adult in 8 to 11 h of play and the Salamander in 7 to 9 h; hungry less than 10% of the time even with checks only every 2 h, never sick. With no care at all: 20 to 31 h, and nothing is lost |
| Screenshots | ✅ The panel with each species (tall ones scale to fit), habitats, pond fish, the feeder, Gleam, the Peddler's cart, sleeping and bathing; the Journal's cards, pantry, upgrades and stall |
| CPU at idle (12 fps), with the screen locked | Empty Godot window 5.35%, M2 strip **6.45%** with one creature and **6.65%** with four (+1.1 and +1.3; the budget is +1.5) |

### Your hands-on checks (with `tools/m2_try.sh`, 60× speed)
| # | Check | Result |
|---|---|---|
| 1 | The focus panel shows the creature you clicked last; Feed, Pet, Play, Clean and the book work, and a refusal says why | |
| 2 | Pick a food on the hotbar and drag it onto a creature (on the strip or the panel's screen): it eats, and the number goes down | |
| 3 | Creatures nap with z's, hop when they play together, walk to the pond to bathe, and walk to the feeder once you've bought it | |
| 4 | Clicking Gleam and the pond collects them (a "+3 Gleam" or "+2 fish" rises) | |
| 5 | The Peddler's cart appears at the left; clicking it opens the stall in the Journal. Buy an egg (the debug panel's **+50 Gleam** helps): it waits its turn, then hatches into a new species | |
| 6 | In the Journal, move a creature to the other habitat, and send one to the hall and back | |
| 7 | Name tags are always shown; with `--name-tags=hover` only on hover | |
| 8 | Typing elsewhere is still never interrupted by the strip or the Journal | |
