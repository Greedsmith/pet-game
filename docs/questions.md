# Questions for you

> **Status (2026-12-18):** questions 1–68 are answered. Your answers and the defaults you accepted are in [DECISIONS.md](../DECISIONS.md). **New: follow-ups F1–F6** at the [bottom of this page](#follow-ups-from-your-answers), each with a default that applies until you answer.

> **How to answer:** reply by number, for example `1: default · 6: personal only · 14: frozen when closed · 17: natural death, but rare`. "Default" means you accept my recommendation. Anything you skip I'll treat as "default".
> Section references (§) point to [game-design.md](game-design.md) unless they say "technical design" ([technical-design.md](technical-design.md)).

## The 5 that block the most decisions
| # | Question | Blocks |
|---|---|---|
| **6** | Personal project or a public release? | Platforms, polish level, cultural review, monetisation, how much content |
| **11** | OK to run under XWayland (pinned X11 driver), with a Windowed-mode fallback? | The M0 window spike and everything built on the strip |
| **14** | What happens while the game is closed? | SimClock design, pacing, needs floors, the "while you were away" card (M1) |
| **17** | What happens after Elder: death, or no death? | Tone, Legacy, Rebirth, lineage design |
| **43** | Who makes the art, and in what style (with 41)? | Sprite size, the palette pipeline, animation count, roster size |

---

## A. Vision and tone

**1. What's the game called?**
- *Why:* it's the window title, the save folder and the name you'll use for the repo.
- *Default:* keep "Pet-game" as the working title and decide before 1.0. Ideas: *Myth Nest*, *Legend Hatchery*, *Nestlings of Myth*, *The Keeper's Sanctuary*. Any name needs a store and trademark search first.

**2. Do you like the framing: you're the "Keeper" of a "Sanctuary", with a "Keeper's Journal"?** And is there a premise, for example "myths are fading from the world and their last eggs find their way to you"?
- *Why:* it decides the names throughout the UI and the bestiary's voice.
- *Default:* yes. Keep a light premise, told only in bestiary text and quest flavour.

**3. Currency names: Gleam (soft currency), Essence (per element), Stardust (rare).** Keep them, rename them, or use fewer?
- *Why:* they appear in the UI, the economy tables and saves.
- *Default:* keep all three (see also Q51).

**4. Tone?** Cozy and whimsical, mythic and atmospheric, funny, or a mix?
- *Why:* art, writing and how "Corrupted" looks all depend on it.
- *Default:* cozy and whimsical with gentle humour (the Bicorn, the Squonk), and quietly mythic at night (the star sky).

**5. Audience and age rating?**
- *Why:* it decides how dark Corrupted can look and whether any creature is scary (Ammit, Nue).
- *Default:* all ages: no gore, spooky at most.

**6. Is this a personal project, a free release (itch.io), or a paid release (Steam)?**
- *Why:* it changes platforms, polish, the cultural review, saves (cloud?) and how much content is needed.
- *Default:* build it personal-first, but release-ready (clean architecture, Windows build possible). Decide about a release after M6.

**7. How much story?** Only bestiary lore and legendary quests, or a quest log with characters such as the Peddler?
- *Default:* bestiary lore, legendary quest lines and a Peddler with a little personality. No cutscenes.

**8. If the pillars conflict, which wins?** (Out of the way / Individual creatures / Collection depth / Gentle / Respect for myths)
- *Default:* **Out of the way** first, then Gentle, then the rest.

## B. Platform and window

**9. Where does the strip sit, and how big is it?** Bottom / top / side; full width / half / custom; height.
- *Default:* bottom of the primary monitor, full width, about 160 px tall at 2× scale, all changeable in settings. Side strips come Later.

**10. Which platforms?** Linux only, Linux plus Windows, macOS too?
- *Why:* each OS behaves differently with transparency and click-through (on Windows the click-through region also clips drawing).
- *Default:* Linux first (your machine), Windows tested from M6, macOS not planned.

**11. Your session is GNOME on Wayland. Is it OK to run the game under XWayland (pinning Godot's X11 driver) so always-on-top, placement and click-through work?** With a Windowed mode as the fallback?
- *Default:* yes. M0 checks it on your machine before anything else gets built.

**12. How should click-through work?** Empty areas always pass clicks to the apps underneath (creatures and items stay clickable), plus a "full click-through" mode with a small handle to come back?
- *Default:* yes to both.

**13. Should it have a tray icon, hide from the taskbar, or have hotkeys?**
- *Why:* Godot doesn't give us these on Linux out of the box (technical design §7.3), so each one costs extra work.
- *Default:* not for the MVP. A right-click menu on the strip covers everything; revisit after M6.

## C. Time and life cycle

**14. What happens while the game is closed?**
- (a) The world continues at 50% speed for up to 24 h; needs never drop below 30%; the garden grows in full real time.
- (b) Everything is frozen while it's closed (a pure desktop buddy).
- (c) Everything continues at full speed.
- *Default:* **(a)**.

**15. Pacing:** the first Adult after about 1–1.5 working days, Adult lasting 2–3 weeks, and a speed setting (0.5× / 1× / 2×). Too slow, too fast, or about right?
- *Default:* as proposed (§6), then tuned with the balance sim.

**16. Do eggs hatch automatically, or do you click to hatch?**
- *Default:* you click, so you see the moment; auto-hatch is an option in settings.

**17. After Elder: what's the end of a creature's life?**
- (a) **No death.** Elders stay as long as you like, or you choose to Enshrine them (they become a star plus a perk) or perform a Rebirth (back to an egg).
- (b) Natural death after a long elder life, with a memorial.
- (c) A setting so you choose.
- *Default:* **(a)**.

**18. Should neglect leave any lasting mark** (for example a creature turns Corrupted, or loses bond for good)?
- *Default:* no. Neglect only slows growth and lowers mood.

**19. Should the game follow your real clock** (day and night, moon phases, real festivals and eclipses)?
- *Default:* yes.

**20. How should seasons work?** Ask for your hemisphere on first run, use your locale, or ignore seasons?
- *Default:* ask once on first run and keep it in settings.

## D. Creatures and lore

**21. Creatures that are sacred in living cultures (Thunderbird, Garuda, Naga, Makara, Taniwha, …): use them by name, replace them with original creatures "inspired by" them (for example a "Stormwing"), or leave them out?**
- *Default:* replace the ⚠ ones with original creatures and leave out the ⛔ ones (§5.5). Since you liked the Thunderbird, it becomes an original "Stormwing" in the Later phase unless you say otherwise.

**22. Roster size: 12 for the MVP, about 48 for 1.0, more in updates.** Is that OK?
- *Why:* art is the biggest cost (technical design, risk 2).
- *Default:* yes.

**23. Starters: Western Dragon (Fire), Griffin (Air) and Kelpie (Water), each with a clutch-mate egg on day 1.** Is that OK?
- *Default:* yes.

**24. Creatures with human faces (Sphinx, Manticore, Lamassu, Alkonost and Sirin): skip them, or stylise them as animals** (a falcon-headed Hieracosphinx, a lion-faced Manticore)?
- *Default:* skip them for 1.0, and use the animal-headed versions later.

**25. Giants that only partly fit on screen (the Roc's talons, Kraken tentacles, the Primordial Trio): fun or annoying?**
- *Default:* fun. They're the showpieces.

**26. Anything to add, remove or move up in priority?** Favourite creatures you want in the MVP?
- *Default:* the MVP list in §5.2.

## E. Variants and rarity

**27. Aspects: Radiant, Corrupted, Celestial, Spectral, Crystalline, Primal.** Add any (Clockwork, Overgrown, Abyssal, Dream), drop any, or rename "Corrupted" (Shadow, Umbral)?
- *Default:* keep these six; call it "Corrupted" in the UI.

**28. Elements: Fire, Water, Earth, Air, Storm, Frost, Nature, Metal.** Should Light and Dark be elements too (they're aspects now)? Add Poison?
- *Default:* keep these eight; Light and Dark stay aspects; no Poison.

**29. Shiny odds of 1/1024, boostable up to 1/64, with the odds shown openly in the Breeding panel.** OK?
- *Default:* yes.

**30. How morphs stack** (Albino > Melanistic > Leucistic > Shiny palette > standard palette, then Pastel/Vivid, then Inverse/Gilded/Prismatic): for example, a shiny albino is albino with the shiny sparkle. OK?
- *Default:* yes.

**31. Should eggs give away what's inside?**
- *Default:* the egg shows its family pattern and an element tint. Color and morphs are a surprise at hatch; shiny eggs give off a faint shimmer you might notice.

## F. Breeding and genetics

**32. Sexes?** (a) none: any compatible pair can breed; (b) male and female; (c) cosmetic forms only (feng and huang, open and closed-mouth komainu).
- *Default:* **(a) + (c)**.

**33. Can Elders breed?**
- *Default:* no. Elders teach.

**34. Inbreeding:** block parent × child and full siblings? Any penalty for cousins?
- *Default:* block those two; no penalty otherwise.

**35. How visible should genes be?** Fully visible from the start, visible after an early "Gene Lens" upgrade, or always hidden?
- *Default:* the Gene Lens, an early and cheap upgrade.

**36. How often should breeding happen?** Daily (12 h cooldown, 1–3 nests) or rarer?
- *Default:* about daily.

**37. Hybrid combos: hidden until discovered (with riddle hints), or a visible chart?**
- *Default:* hidden with hints; found combos go into the bestiary.

**38. Trading or sharing creatures** (for example an "egg code" a friend can import)?
- *Default:* not for 1.0. Egg codes are a nice Later feature.

## G. Care

**39. Needs: Hunger (~4 h to empty), Happiness, Energy, Cleanliness, a derived Health with mild sickness, and Bond.** Too many? Should sickness exist at all?
- *Default:* keep all of them. Sickness is mild (slower growth, never death), and the auto-feeder comes early.

**40. How much should adults automate (duties: Gardener, Forager, Guardian, Nanny, Entertainer)?** Could a late-game Sanctuary run itself?
- *Default:* yes, mostly. Your clicks are for fun, not upkeep. Rare things (hatching, combos, awakenings) still need you.

## H. Art and audio

**41. Art style and animation approach?**
- (a) Pixel art, frame-by-frame (like Rusty's Retirement)
- (b) Hand-drawn or vector with skeletal/cutout animation
- (c) Chunky low-res "chibi" pixel art
- *Default:* **(a)** pixel art: 32 px babies up to 64 px adults, 2–3× scale, 6 animations per stage.

**42. Color palette and outline style?** A limited master palette (for example 32–64 colors) with dark outlines?
- *Default:* yes: a 48-color master palette, dark colored outlines.

**43. Who makes the art?** You, a commissioned artist, an asset pack, or placeholders for now?
- *Why:* it's the biggest cost and schedule risk.
- *Default:* generated placeholder silhouettes until M6; decide on the real art source by M3. (A commissioned artist or your own pixel art would both work with the 16-slot palette template.)

**44. Music and sound?** Ambient lo-fi or folk music, nature ambience, creature sounds?
- *Default:* soft ambience and gentle creature chirps. Music is off by default, since you'll have your own playing while you work.

**45. Sound defaults?**
- *Default:* everything quiet. A soft chime only for hatching and for rare things (shiny, combo found). Nothing for routine needs.

## I. Garden and food

**46. Garden size and timing:** 3 → 12 plots, 3 tree spots, crops of 10 min to 24 h on real time, growing at full speed while closed. OK?
- *Default:* yes.

**47. Pests that take part of a harvest unless a guard is on duty?**
- *Default:* Later, and gentle.

**48. Cooking:** real-time cook timers (1–30 min) and discovering recipes by experimenting, or instant cooking from a known recipe list?
- *Default:* timers plus discovery, with already-known recipes shown in a list.

**49. Mythic plants** (Golden Apple, Peach of Immortality, Wutong, Cinnamon, Tree of All Seeds, Mandrake, Moly, Ambrosia): good? Avoid sacred plants (soma, the Bodhi tree)?
- *Default:* yes to the list; avoid sacred plants.

## J. Economy and business model

**50. Monetisation?**
- *Default:* none in-game. If you ever sell it, a one-time purchase. No microtransactions, no ads.

**51. Currencies:** Gleam, 8 Essences, Stardust, plus materials. Too many?
- *Default:* the MVP has Gleam only; Essences and Stardust arrive in 1.0.

**52. Can the Peddler sell eggs?**
- *Default:* only Common and Uncommon species, plus one rare egg in a while (for example the Roc). Never legendaries.

**53. Achievements:** in-game only, or also platform achievements later (Steam)?
- *Default:* in-game; the data is kept so it can map to Steam later.

## K. UI and UX

**54. Management happens in a separate "Journal" window, not by expanding the strip.** OK?
- *Default:* yes (technical design §7.5).

**55. How chatty should notifications be?**
- *Default:* small icons and speech bubbles on the strip, no pop-ups, Do-not-disturb hours. The window's attention flag only for "egg ready" and "rare thing".

**56. Interaction model on the strip:** a radial menu when you click a creature, plus dragging items from a 6-slot hotbar. OK?
- *Default:* yes.

**57. Accessibility:** colors are a core collectible, so should morphs also get a text label and icon (for color-blind players)? Reduced-motion mode?
- *Default:* yes to both.

**58. Names:** you name each creature, auto-names from mythology-themed lists, or both?
- *Default:* both. An auto-name is suggested and you can rename at any time. House names are optional (§8.4).

## L. Scope, timeline and workflow

**59. How much time per week do you expect to spend on this, and is there a target date?**
- *Why:* it sets milestone sizes.
- *Default:* no deadline; milestones are sized to about 1–2 weeks each.

**60. Do the milestones M0–M8 (§13) make sense? Should M0 (window spike) come first?**
- *Default:* yes.

**61. Should I reuse the conventions from `incremental-cultivation`** (State autoloads, content tables, JSON saves with migrations, headless tests, DECISIONS.md and PLAYTEST.md)?
- *Default:* yes (technical design §2.2).

**62. Git workflow:** one branch per milestone with commits per step, or straight to `main`?
- *Default:* a branch per milestone, merged when its "done when" is met. Commits only when you ask.

**63. Note:** your restructure is uncommitted, and `README.md` shows as deleted in git. Should the next step commit the new layout (including these docs) and create a new README?
- *Default:* yes, after you've read the docs.

## M. Technical

**64. Renderer: switch to Compatibility?**
- *Default:* yes, if M0 confirms that transparency works with it; otherwise stay on Forward+.

**65. Content format:** GDScript tables (like your other project), `.tres` files edited in the Godot inspector, or JSON/CSV?
- *Default:* GDScript tables. Easy to diff and edit, and checked by the content test.

**66. Clock tampering:** ignore it (single-player), or guard against it?
- *Default:* ignore it, except for ignoring negative time and capping offline time.

**67. Modding support** (loading extra species from a user folder)?
- *Default:* not planned. The data-driven content makes it possible later.

**68. Telemetry or crash reports?**
- *Default:* none. Only local logs in `user://logs/`.

---

## Follow-ups from your answers
Your answers (no offline time, original creatures with settings, optional breeding) raised a few small questions. The defaults are already written into the design docs.

**F1. Day-only players never see night.** Nothing runs while the game is closed, and day/night follows the real clock (Q19). So someone who only plays 9 to 5 would miss night crops, the Celestial bonus and night visitors.
- (a) Night things are only *favoured* at night, never night-only, and a **Moon Lantern** decor item makes a strip segment count as night.
- (b) Switch to an in-game day cycle (for example one day per 2 hours of play) instead of the real clock.
- (c) Both: (a) by default, and (b) as a setting.
- *Default:* **(c)**.

**F2. What happens to creatures you own when you switch their mythology off (or switch sensitive creatures off)?**
- (a) They stay where they are; only new ones stop appearing.
- (b) They move to the hall and are hidden, never deleted, and come back when you switch the setting on again.
- *Default:* **(b)**, with a confirmation that says how many creatures will be hidden.

**F3. Creatures from several mythologies** (the Nine-tailed Fox is Japanese, Chinese and Korean): available when *any* of their mythologies is on, or only when *all* are?
- *Default:* **any**.

**F4. Should sacred plants (Soma, Haoma, Bodhi tree, …) follow the same sensitive and mythology settings as creatures?**
- *Default:* **yes**.

**F5. Since breeding is optional, should every breedable species also have a non-breeding route** (a rare wild visitor or a Peddler egg, at lower odds than breeding)?
- *Why:* without it, Hippogriff, Phoenix, Zmey and other combo species could only be bred, which would make breeding necessary after all.
- *Default:* **yes**.
- ✅ **Answered 2026-12-18:** yes, for all 25, at lower odds than breeding. See [DECISIONS.md](../DECISIONS.md).

**F6. Should time keep running while the game is minimised** (it's still open), and stop while the computer sleeps?
- *Default:* **yes, and yes**.
