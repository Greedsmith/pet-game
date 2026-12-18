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
