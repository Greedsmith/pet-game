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
