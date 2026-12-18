# Game design: Mytho's Nest (draft v0.2)

> **Status:** updated with your answers from 2026-12-18; every decision is listed in [DECISIONS.md](../DECISIONS.md). Every number here is a starting point for balancing. The technical side is in [technical-design.md](technical-design.md).
>
> **Names:** *Mytho's Nest* is the working title (Q1). The player is the **Keeper**, the strip on the desktop is the **Sanctuary**, the big management window is the **Keeper's Journal**, and the soft currency is **Gleam**.

---

## 1. Pitch, pillars and play style

### 1.1 Pitch
A small sanctuary of mythological creatures lives along the bottom of your screen while you work. You hatch eggs, raise each creature from egg to elder, and grow mythic plants in a tiny garden to feed them. You lure wild visitors from the world's legends, and over weeks you breed lineages with rare elements, aspects and colors. Grown creatures pitch in: they tend the garden, guard the nest and look after the young. Elders can become stars in the Sanctuary's night sky and leave a lasting blessing. When you close the game, everything waits for you exactly as it was.

### 1.2 Design pillars
In priority order (Q8). When two pillars conflict, the higher one wins.
1. **Lives on your desktop and stays out of the way.** It's small, quiet, click-through where it's empty, and light on CPU. Glancing at it should be a pleasure, and you should never *have* to.
2. **Gentle, never punishing.** Neglect slows growth and lowers mood. It never kills. Closing the game pauses it completely, so real life (sleep, a weekend away) is never punished.
3. **Collection with depth.** Species × element × aspect × color × lineage. There's always another combination to chase, and the odds are shown openly.
4. **Every creature is an individual.** Each one has a name, personality, parents, quirks and a family tree you can trace back.
5. **Respect for the myths.** Each creature's bestiary entry names where it comes from, sensitive or sacred creatures and whole mythologies can be switched off (§5.5), and no design copies a modern franchise's look.

### 1.3 Play style
- **Primary: always-on background.** The game runs all day in the strip. Most actions take a few seconds: drag food onto a creature, click a ready egg, harvest a plot.
- **Secondary: check-ins.** Open the Journal for 5–15 minutes to plan breeding, cook, browse family trees and spend Gleam.
- **Session targets** (live play, default speed): the first hatch within 30 minutes, the first creature reaches Adult in about 1–1.5 working days, the first breeding by day 3, and the first rare color within about 2 weeks of focused breeding.

### 1.4 Goals by timescale
| Timescale | Goals |
|---|---|
| Seconds–minutes | Pet, feed and watch creatures; collect Gleam drops; hatch eggs; harvest plots. |
| Hours | Grow a creature through a stage, cook special food, befriend a wild visitor, unlock an upgrade. |
| Days | Raise to Adult, breed a target pair, discover a hybrid combo, fill bestiary pages, expand the strip. |
| Weeks–months | Fix a recessive color into a lineage, collect every aspect of a favorite species, assemble the **Four Symbols** (which unlock the **Yellow Dragon**) and the **Primordial Trio**, and fill the night sky with enshrined elders. |

### 1.5 Behaviour by app state
| App state | Simulation | Rendering | Notes |
|---|---|---|---|
| Visible and focused | Full speed | 30 fps cap | All interactions. |
| Visible, not focused | Full speed | 20 fps, 10 fps when nothing is happening | Clicks still land on creatures; empty areas are click-through. |
| Hidden / minimised | Full speed (the game is still open, F6) | Paused | Notifications queue as a badge for when you return. |
| Closed | **Nothing** | — | Everything resumes exactly where it stopped. |

**Closed means paused (Q14, Q46, Q66).** Nothing happens while the game is closed: not needs, not growth, not eggs, not the garden. A computer that goes to sleep counts as closed too. That means:
- There's no offline catch-up and no "while you were away" card.
- Every timer in the game (growth, incubation, crops, trees, cooking, the Peddler, visitors, weather) counts **play time**: the time the game has been open.
- Timers are sized for a work day (crops take 10 minutes to 8 hours), so the game rewards leaving it running, not coming back later.

---

## 2. Genre research

What each reference does well that matters to us, and what to avoid. We borrow conventions only; our names, art and mechanics are our own.

| Game | Worth learning from | Avoid |
|---|---|---|
| **Rusty's Retirement** (2024) | Lives in a strip at the bottom of the screen while you work, and you can leave it open for hours without consequences ([Steam](https://store.steampowered.com/app/2666510/Rustys_Retirement/), [PC Gamer](https://www.pcgamer.com/games/sim/idle-farming-sim-rustys-retirement-allows-you-to-pour-hours-into-farmwork-whilst-still-doing-other-things)). Automation grows over time: helper bots and longer-growing crops slowly free you from constant attention ([AIPT review](https://aiptcomics.com/2024/05/13/rustys-retirement-idle-game-review)). Pixel art stays readable at a small size. It's deliberately simple, and reviewers note a few rough edges ([Siliconera review](https://www.siliconera.com/?p=1031256)). Our risk is "more of the same" running out, so we add long-term goals (lineages, legendaries). |
| **Tiny Pasture, Bongo Cat, Desktop Mate** and the 2024–25 "desktop pet" wave ([PC Gamer](https://www.pcgamer.com/games/the-most-surprising-cozy-game-trend-this-year-was-the-desktop-pet-renaissance), [GamePressure](https://www.gamepressure.com/newsroom/from-rustys-retirement-to-tiny-pasture-the-new-wave-of-desktop-bu/z679b4)) | Proves the market. Pure collection joy, cursor interaction (pats, reactions), and almost no UI in the main view. | Features that need global keyboard/mouse hooks or other apps' window positions. These are impossible on Wayland (see the technical design §7). |
| **Tamagotchi** | Short life stages, needs that pull you back, and care quality shaping the adult. One pet on a small screen with a few buttons: the focus panel (§3.2) borrows that idea. | Death from neglect and attention demands while you sleep. The egg-shaped toy is Bandai's own look, so our device has a shape of its own. |
| **Twitch Stream Avatars** | A crowd of small characters walking along the bottom edge, each with a name tag over its head; simple behaviours (walk, idle, jump, sit) that read well at a tiny size. Our bar works the same way (§3.1). | Clutter when many are on screen. The bar has a capacity (§3.5) and the tags stay small. |
| **Stardew Valley** | A farm seen slightly from above: tilled plots in a grid, crops you can read at every growth stage, paths and fences, a warm pixel-art palette. The garden window (§3.3) aims for that feel in our own art. | Stamina, crops dying when the season changes, and a daily routine you have to keep. Our crops never wither and tending costs no energy. |
| **Neko Atsume** | Visitors drawn by the food and toys you set out; a collection log; no punishment. | Leaving the player with nothing to do: visits are pure RNG with no agency. We add trust-building and conditions. |
| **DragonVale / Dragon City** | Element-based breeding, hybrid discovery, habitats matched to elements, a breeding-combo chart as a long-term puzzle. | Pay-to-skip timers, energy systems, hidden odds and a "wiki required" level of opacity. |
| **Pokémon** (egg groups, shinies) | Egg groups as an easy compatibility rule, tiny shiny odds with known ways to raise them, and hidden inherited genes that reward planned breeding. | Hidden stats so opaque that players need external calculators. We show genetics in the Journal once unlocked. |
| **Chao Garden** (Sonic Adventure) | Diet and companions visibly shape a creature; well-loved creatures are reborn instead of dying. | Unclear rules about what changes a creature. Our Journal shows the progress of any diet "awakening". |

---

## 3. The Sanctuary strip and its windows

The look, decided after M1: a **bar** along the bottom of the screen where the whole group lives, like a crowd of Twitch Stream Avatars; a tamagotchi-style **focus panel** in the bottom-right corner for the one creature you're looking after; and the **garden** in a window of its own, a small farm in the spirit of Rusty's Retirement and Stardew Valley (all in our own art).

### 3.1 The strip (main window)
A borderless, always-on-top, transparent window placed along the bottom of a chosen monitor, above the taskbar or dock. The **bar** is about **160 px** tall by default (2× scaled pixel art); its width is the full monitor, half, or custom (Q9). At the bar's right end the **focus panel** rises to about twice the bar's height (§3.2). Everything that isn't the bar, the panel or a creature lets clicks through.

```
                                                                                  .--------------.
 ☾ night sky band (stars = enshrined elders, only visible at night; click-through) | focus panel  |
 ───────────────────────────────────────────────────────────────────────────────── | (handheld,   |
 [Wild Edge 🍎]  [Nest: 🥚🥚]  [Habitat: Meadow]  [Habitat: Volcano]  [Pond]  [Gate] |  §3.2)       |
 ═══════════════════════════ ground band (interactive) ═══════════════════════════ +--------------+
```

- **Wild Edge:** at the left end. Place a lure here and wild visitors arrive from the screen edge (§11).
- **Nest:** incubators (1 at start, up to 4) and breeding nests (1 at start, up to 3).
- **Habitat segments:** each is set to a biome (Meadow, Volcano, Lake shore, Sky cliffs, Grove, Snowfield, Ruins, Night garden). Creatures prefer biomes that match their element.
- **Pond:** water creatures and fishing (stretch).
- **Garden gate:** opens the garden window (§3.3). A small icon on it shows when a crop is ripe or a plot is dry.
- Creatures **wander** the ground band like a crowd of stream avatars; flyers also use the sky band above it. Each one has a small **name tag** above its head (a setting switches tags to hover-only). **Hovering** a creature adds its need icons.
- **Clicking** a creature pets it and makes it the **focused** creature in the panel. You can **drag** items from the hotbar onto creatures, on the bar or on the panel's screen.
- **Right-clicking** empty ground opens the strip menu: open Journal, toggle click-through mode, settings, quit.

### 3.2 The focus panel
A tamagotchi-style handheld at the right end of the bar, for the one creature you're looking after right now. It's part of the strip window, so it stays on top with the bar, and like the rest of the strip it never takes keyboard focus.
- **Look:** a chunky little device in our own rounded shape, with rune-stone buttons. It's deliberately **not egg-shaped**: that's the look of Bandai's Tamagotchi toy. The screen is full-colour pixel art, so elements, aspects and colors show. The panel is about twice the bar's height and follows the strip's size setting. Other shells (stone, brass, coral and so on) can be unlocked as decor (Planned).
- **Screen:** the focused creature, larger than on the bar, with its name, stage, need meters and mood. It shows what the creature is doing (eating, sleeping, playing) and reacts to your care. When an egg is focused, the screen shows it wobbling, with the time left to hatch.
- **Buttons:** Feed (with the food selected in the hotbar), Pet, Play, Clean, and Info (opens the creature's page in the Journal). A button appears in the milestone that adds its need.
- **Hotbar:** the 6 hotbar slots sit along the panel's base.
- **Which creature:** the last one you clicked on the bar or picked in the Journal. It stays until you pick another. In a fresh game, the panel shows the egg in the incubator.
- **The others:** small icons along the screen's edge show when another creature needs something; clicking one focuses it. Nothing beeps unless you turn the chime on (§12, Notifications).

### 3.3 The garden window
The garden lives in its own window, opened from the garden gate on the bar, so the bar stays the creatures' place. It's a little farm seen slightly from above, in the spirit of Rusty's Retirement and Stardew Valley, drawn in our own art: a grid of tilled plots with crops you can read at every growth stage, tree spots, a well, paths and a fence (§10.1).
- **From Rusty's Retirement:** it's small enough to leave open beside your work, and creatures on garden duty (§9.4) water, weed and harvest on their own while you watch. A creature on garden duty leaves the bar for the garden while it works.
- **From Stardew Valley:** you plant, water and harvest by hand with single clicks or by dragging from the hotbar, and the garden follows the time of day and the weather (§11.2).
- **Window:** it never takes keyboard focus. A pin button keeps it on top of other windows while you work; unpinned, it behaves like the Journal. While it's closed it isn't drawn, but crops keep growing on play time like everything else (§1.5), and the gate on the bar tells you when something is ripe.

### 3.4 The Keeper's Journal (window)
A decorated window you open from the strip. Its tabs:
- **Creatures:** roster, filters, the detail page for each creature
- **Family tree**
- **Breeding:** pick a pair, see predicted odds
- **Kitchen** (the garden itself has its own window, §3.3)
- **Inventory**
- **Bestiary**
- **Peddler & upgrades**
- **Achievements**
- **Settings**

### 3.5 Capacity
- The strip shows up to **N active creatures**: 4 at start, rising to about 16 with upgrades, depending on strip width.
- Every other creature rests in the **Sanctuary hall** (stasis): its needs don't decay and it doesn't grow, so you can own many without micromanaging. You can swap creatures in or out at any time from the Journal.

---

## 4. Core loop

```mermaid
flowchart LR
    Lure[Set a lure / receive egg] --> Egg[Incubate egg]
    Egg --> Raise[Raise: feed · pet · play · train]
    Raise --> Adult[Adult: duties + breeding]
    Adult --> Breed[Breed for traits]
    Breed --> Egg
    Adult --> Duties[Duties: garden · guard · forage · nanny]
    Duties --> Garden[Garden & kitchen]
    Garden --> Raise
    Garden --> Lure
    Adult --> Elder[Elder: teach]
    Elder --> Legacy[Enshrine → star + legacy perk]
    Elder --> Rebirth[Rebirth Rite → new egg, same soul]
    Legacy --> Raise
```

- **Creatures are the automation.** In Rusty's Retirement, bots take over chores. Here your own adults do it: an adult on Gardener duty waters and harvests, a Nanny keeps babies fed, a Guardian stops pranks. A sanctuary full of grown helpers needs less clicking, so the late game feels idle.
- Babies are needy, adults work, elders teach. Each stage changes what a creature gives back.

---

## 5. Creature roster

### 5.1 Families (egg groups)
Two creatures can breed if they share at least one family. A few special combos cross families (§8.3).

| Family | Theme | Body plans (shared animation rigs) |
|---|---|---|
| **Dragonkin** | Dragons, wyrms, great serpents | quadruped-winged, biped-winged, serpent |
| **Skyborne** | Firebirds and great birds | bird |
| **Chimerae** | Griffins and composite beasts | quadruped-winged, quadruped |
| **Hoofed** | Unicorns, qilin, sacred deer and horses | quadruped-hoofed |
| **Guardians** | Lion-dogs, foxes, hounds, great cats | quadruped |
| **Deepborn** | Water horses, sea serpents, shelled and finned creatures | aquatic, quadruped |
| **Sprites** | Small spirits and critters | small |
| **Legendary** | The Four Symbols, Yellow Dragon, Primordial Trio and others | unique; can't breed |

**Rarity tiers:** Common, Uncommon, Rare, Epic, Legendary.

**How creatures are obtained:**
- **Starter:** you pick one of three at the start.
- **Clutch-mate:** a free egg of your starter's species on day 1, so your first breeding is guaranteed.
- **Found egg:** a gift from quests, achievements or the Peddler.
- **Wild visitor:** drawn by a lure, it may leave an egg once it trusts you.
- **Breeding** (including hybrid combos).
- **Event:** calendar, moon or weather.
- **Quest:** the legendaries.

**Breeding is never required (Q36).** Every breedable species can also arrive without breeding: as a rare wild visitor or as a rare Peddler egg, always at **lower odds** than breeding (§11.1, "Rare routes"). The "Obtained" column below lists every route; for species you'd otherwise have to breed, the rare route comes after the combo. Breeding is the reliable way to get a *specific* creature: a chosen element, aspect or color.

**Phase:** **MVP** (first playable release, 12 species), **1.0** (launch roster, about 48), **Later** (updates).
⚠ marks a sensitive or sacred creature: it's hidden when that setting is off (§5.5).

### 5.2 Core roster

**Elements:** Fire, Water, Earth, Air, Storm, Frost, Nature, Metal (§7.1). The default element is listed first.

#### Dragonkin
| Species | Mythology | Families | Elements | Rarity | Obtained | Quirk | Look | Phase |
|---|---|---|---|---|---|---|---|---|
| Western Dragon | European (Welsh, Germanic, heraldic) | Dragonkin | Fire, Earth, Storm, Frost | Uncommon | **Starter** | Hoarder: drags dropped Gleam into a pile and sleeps on it | Four legs, bat wings, horns; spined back from Teen | MVP |
| Wyvern | English heraldry | Dragonkin, Skyborne | Air, Fire, Frost | Common | Wild (meat lure), breeding | Perches on the strip's top edge and dives at dropped food | Two legs, wing-arms, barbed tail | MVP |
| Lindworm | Norse and Germanic | Dragonkin | Earth, Frost, Nature | Common | Found egg, wild | Burrows and naps under the ground line, only its head poking out | Wingless serpent, two forelegs | MVP |
| Lóng (Eastern Dragon); regional forms Ryū (Japan), Yong (Korea) | Chinese, Japanese, Korean | Dragonkin, Deepborn | Water, Storm, Air, Nature | Rare | Imugi ascension; Lóng × Lóng | Floats instead of walking; chases its pearl toy | Long serpentine body, antlers, whiskers, cloud wisps, no wings | 1.0 |
| Imugi | Korean | Dragonkin, Deepborn | Water, Earth | Uncommon | Wild (pond lure) | A would-be dragon: if it holds a **Yeouiju pearl** when it becomes Adult, it ascends into a Yong | Plain hornless serpent that gazes at the sky | 1.0 |
| Zmey | Slavic | Dragonkin | Fire, Earth, Storm | Rare | Combo: Western Dragon × Lindworm (§8.3); rare visitor (Ember Pepper lure, Volcano habitat) | Grows a head per stage (1 → 3 at Adult); the heads squabble over food | Green-gold scales, several heads | 1.0 |
| Amphisbaena | Greek and Roman | Dragonkin | Earth, Fire, Frost | Common | Found egg | Can go either direction; the two heads disagree about which way | Serpent with a head at each end | 1.0 |
| Feathered Serpent | Mesoamerican (a generic creature, not the deity Quetzalcoatl) | Dragonkin, Skyborne | Air, Nature, Fire | Rare | Combo: Wyvern × any Skyborne at dawn; rare visitor (Wildbloom lure), most often at dawn | Sings at sunrise (real clock) | Emerald plumage along a serpent body, feathered wings | 1.0 |
| Mušḫuššu | Mesopotamian (Babylon, the Ishtar Gate) | Dragonkin, Guardians | Earth, Fire | Rare | Combo: Lindworm × Guardians in a Ruins habitat; rare Peddler egg | Stands sentry at the Nest gate | Slim scaly body, lion forelegs, eagle hind legs, horned crest | 1.0 |
| Aitvaras | Lithuanian | Dragonkin, Skyborne | Fire, Air | Uncommon | Wild (grain lure) | Brings its Keeper small Gleam gifts | A rooster with a fiery dragon tail | 1.0 |
| Bakunawa | Philippine (Visayan) | Dragonkin, Deepborn | Water, Storm, Frost | Rare | Event: full moon | Stares at the moon; at full moon it tries to swallow it (a gag animation) | Sea serpent with gills, huge mouth, moon-silver belly | Later |
| Tatzelwurm | Alpine folklore | Dragonkin, Guardians | Frost, Earth | Common | Wild (rock-pile lure) | Hisses at the cursor; hides in rock piles | Cat head on a stubby lizard body | Later |
| Tarasque | Occitan (Provence) | Dragonkin, Deepborn | Earth, Water | Rare | Combo: Lindworm × Deepborn at a riverbank; rare visitor (Stoneroot lure, Lake shore habitat) | Slow and immovable; others nap on its shell | Six stubby legs, spiked shell, lion-like face | Later |
| Boitatá | Brazilian (Tupi-Guarani) | Dragonkin, Sprites | Fire, Nature | Uncommon | Wild (night, near the garden) | Protects the garden from fire and pests | Glowing serpent of living flame with huge bright eyes | Later |

#### Skyborne
| Species | Mythology | Families | Elements | Rarity | Obtained | Quirk | Look | Phase |
|---|---|---|---|---|---|---|---|---|
| Phoenix | Greek and Egyptian | Skyborne | Fire, Air | Epic | Combo: Firebird × Firebird/Bennu with a Cinnamon Nest; rare visitor (Cinnamon Nest as lure), most often at sunrise | **Rebirth:** when enshrined, it leaves an egg of itself (next generation, keeps one trait) | Crimson-gold plumage that trails embers | MVP |
| Firebird (Zhar-ptitsa) | Slavic | Skyborne | Fire, Air | Uncommon | Wild (Golden Apple lure) | Shed feathers glow and light up the strip at night | Peacock-like, glowing gold and orange | MVP |
| Fenghuang (Hō-ō, Bonghwang) | Chinese, Japanese, Korean | Skyborne | Fire, Nature, Air | Rare | Combo: Phoenix × Skyborne once a Wutong tree is grown; rare visitor that perches on a grown Wutong tree | Perches only on Wutong trees; forms strong pair bonds | Long five-colored tail plumes | 1.0 |
| Roc | Arabian and Persian (*One Thousand and One Nights*) | Skyborne | Air, Earth, Storm | Epic | Combo: Griffin × Wyvern on Sky cliffs; rare Peddler egg | **Outgrows the strip:** from Teen on, only its talons and one eye fit on screen | A colossal eagle; its egg is the largest item in the game | 1.0 |
| Simurgh | Persian | Skyborne, Chimerae | Nature, Air, Water | Epic | Combo: Chamrosh × Phoenix/Fenghuang once a Tree of All Seeds is grown; rare visitor once a Tree of All Seeds is grown, more often at Nowruz | Healer and sage: young creatures nearby grow faster and stay happier | Peacock tail, dog-like head, lion claws | 1.0 |
| Bennu | Egyptian | Skyborne, Deepborn | Fire, Water | Uncommon | Found egg; sunrise visitor at the pond | Most active at sunrise; wades in the pond | Grey heron with two long head plumes and a sunlit crest | 1.0 |
| Three-legged Crow (Yatagarasu, Samjok-o, Sanzuwu) | Japanese, Korean, Chinese | Skyborne | Fire, Air | Rare | Combo: two Skyborne at midday; rare visitor on clear days (Golden Apple lure), most often at midday | Guide: points to hidden items and lost eggs | Black crow with three legs and a sun-disc sheen | 1.0 |
| Caladrius | Roman and medieval bestiaries | Skyborne | Air, Water | Uncommon | Wild (clean water lure) | Healer: draws sickness out of others, then needs a rest | Pure white bird | 1.0 |
| Stymphalian Bird | Greek | Skyborne | Metal, Air | Uncommon | Breeding; wild | Sheds bronze feathers (a crafting material); noisy | Crane-like with a bronze beak and metal plumage | 1.0 |
| Thunderbird ⚠ | Indigenous North American (sacred to many nations) | Skyborne | Storm, Air | Epic | Event: thunderstorm | Wingbeats flicker lightning; storms grow when it's happy | Huge eagle-like bird with lightning markings | Later |
| Alicanto | Chilean (Atacama mining folklore) | Skyborne | Metal, Fire | Rare | Wild (night, ore lure) | Eats gold and silver, glows brighter the more it eats, and leads you to ore | Ground-running bird with shimmering metallic wings | Later |
| Anzû | Mesopotamian | Skyborne, Guardians | Storm, Fire | Rare | Combo: Skyborne × Guardians in a Ruins habitat; rare visitor during storms (it steals the lure) | A thief: hides other creatures' toys | Lion-headed eagle | Later |
| Sarimanok | Maranao (Philippines) | Skyborne | Nature, Fire | Uncommon | Found egg | Good luck: raises item drop chances; usually carries a fish | Rooster with vivid patterned plumage | Later |
| Chakora | Indian (Sanskrit poetry) | Skyborne | Air, Frost | Uncommon | Wild (moonlit night) | Feeds on moonlight, so it needs no food on moonlit nights | Partridge with pale silver plumage | Later |

#### Chimerae
| Species | Mythology | Families | Elements | Rarity | Obtained | Quirk | Look | Phase |
|---|---|---|---|---|---|---|---|---|
| Griffin | Greek, Scythian, Persian | Chimerae | Air, Earth, Storm | Uncommon | **Starter** | Guards the Gleam pile and distrusts the Bicorn | Eagle head and wings, lion body | MVP |
| Hippogriff | Italian Renaissance (Ariosto's *Orlando Furioso*) | Chimerae, Hoofed | Air, Earth | Rare | Combo: Griffin × any Hoofed (the "impossible pairing"); rare visitor (Sunwheat lure) while a Griffin lives on the strip | A fast flier that races the cursor | Eagle front, horse hindquarters | MVP |
| Chamrosh | Persian | Chimerae, Skyborne | Nature, Air | Uncommon | Wild (seed lure) | Gardener: scatters seeds into empty plots | Dog body with an eagle's head and wings | 1.0 |
| Chimera | Greek | Chimerae | Fire, Earth | Rare | Combo: Guardians × Dragonkin (Fire); rare Peddler egg | Three heads with three moods; happiest when all agree | Lion body, goat head on its back, serpent tail | 1.0 |
| Pixiu | Chinese | Chimerae, Guardians | Metal, Earth | Rare | Combo: Komainu × any Skyborne plus a Gleam offering; rare visitor (a 1,000 Gleam offering as lure) | A living piggy bank: feed it Gleam and it returns more over time | Winged, horned lion-like beast with a curled mane | 1.0 |
| Opinicus | English heraldry | Chimerae, Guardians | Earth, Air | Uncommon | Rare Peddler egg; then breeding | Vain: loves grooming and strikes poses | Eagle head, lion body and forelegs, short tail | Later |
| Nue | Japanese | Chimerae, Guardians | Storm, Earth | Uncommon | Wild (stormy night) | An eerie night call that spooks others | Monkey face, tanuki body, tiger legs, snake tail | Later |
| Serpopard | Ancient Egyptian art | Chimerae, Guardians | Earth, Nature | Uncommon | Rare visitor (Dewberries lure, Ruins habitat); then breeding | Entwines its neck with its bonded partner's | Leopard with a long serpentine neck | Later |

#### Hoofed
| Species | Mythology | Families | Elements | Rarity | Obtained | Quirk | Look | Phase |
|---|---|---|---|---|---|---|---|---|
| Unicorn | European medieval bestiaries | Hoofed | Water, Nature, Frost | Rare | Wild (Moonbloom lure); breeding | Purifier: its horn cleanses water and can purify Corrupted creatures | Horse-like body, spiral horn, goat beard, cloven hooves (bestiary style) | MVP |
| Bicorn | French medieval satire | Hoofed | Earth, Fire, Nature | Uncommon | Combo: Corrupted Unicorn × any Hoofed; rare visitor (Honeyroot lure) after 2 h without a click | **Idle-fed:** grows plumper the longer you leave it alone (the legend has it fattening on patient husbands) | Plump two-horned beast with a toothy grin | MVP |
| Al-Mi'raj | Arabic and Persian epic (*Iskandarnamah*) | Sprites, Hoofed | Earth, Nature | Common | Found egg; wild | Gets the zoomies; other creatures give it room | Yellow hare with a single black spiral horn | MVP |
| Pegasus | Greek | Hoofed, Skyborne | Air, Water | Rare | Combo: Hoofed × Skyborne next to the pond; rare visitor at the Pond (Dewberries lure), most often on clear days | Where it stamps, a spring appears and waters nearby plots | Winged white horse | 1.0 |
| Qilin (Kirin, Girin) | Chinese, Japanese, Korean | Hoofed, Guardians | Nature, Fire, Earth | Rare | **Appears on its own** once the Sanctuary's average happiness stays ≥ 80% for 7 days | Walks above the grass without bending it; brings fortune | Deer-like body, scales, single antler, flame-like mane | 1.0 |
| Shadhavar | Persian | Hoofed | Air, Nature | Uncommon | Wild (windy day) | Its hollow horn plays music in the wind (an ambient music source) | Gazelle with a branching, hollow horn | 1.0 |
| Baku | Japanese (from the Chinese *mo*) | Hoofed, Sprites | Earth, Air | Uncommon | Wild (Lullaby Poppy lure, at night) | **Eats nightmares:** collects Dream Dust while you leave the game alone. The longer you're busy with other work, the more it gathers | Tapir-ish, elephant trunk, tiger legs, ox tail | 1.0 |
| Karkadann | Persian and Arabian | Hoofed | Earth, Metal | Uncommon | Rare visitor while 2+ Skyborne are on the strip (birdsong); then breeding | Fierce, but calms down with a Skyborne friend singing nearby | Rhino-like with one huge curved horn | Later |
| Indrik | Slavic | Hoofed, Deepborn | Water, Earth | Rare | Rare visitor at the Pond (Tidekelp lure); then breeding | "Father of all beasts": everyone is calmer near it | Bull-horse with one great horn | Later |
| Camahueto | Chilote (Chile) | Hoofed, Deepborn | Water, Earth | Uncommon | Found egg (shore) | Charges off to the sea as an Adult and moves to the Pond | Calf with one golden horn | Later |
| Ceryneian Hind | Greek | Hoofed | Metal, Nature | Rare | Event: autumn visitor | Too fast to chase; it has to be lured | Golden antlers, bronze hooves | Later |

#### Guardians
| Species | Mythology | Families | Elements | Rarity | Obtained | Quirk | Look | Phase |
|---|---|---|---|---|---|---|---|---|
| Nine-tailed Fox (Kitsune, Huli jing, Gumiho) | Japanese, Chinese, Korean | Guardians, Sprites | Fire, Nature, Frost | Rare | Combo: Guardians × Sprites at night under a full moon; rare visitor (Sunwheat lure), most often on full-moon nights | **Gains tails with age and bond** (1 → 9 as a max-bond Elder); sometimes disguises itself as another creature | Fox with foxfire wisps | 1.0 |
| Komainu (Shisa, guardian lions) | Japanese, Okinawan, Chinese | Guardians | Earth, Fire | Uncommon | Found egg | Comes in open-mouth and closed-mouth forms; a bonded pair guards the Sanctuary | Curly-maned lion-dog | 1.0 |
| Raijū | Japanese | Guardians | Storm | Uncommon | Event: thunderstorm | Curls up during storms; sparks when petted | Wolf/cat-like beast with lightning-blue fur | 1.0 |
| Cadejo | Central American | Guardians | Fire, Earth | Uncommon | Wild (night) | **Always hatches Radiant (white, protective) or Corrupted (black, trickster)**, as in the folklore | Shaggy dog with glowing eyes and goat hooves | 1.0 |
| Simargl | Slavic | Guardians, Skyborne | Nature, Fire | Uncommon | Rare visitor once every garden plot is planted; then breeding | Garden guard: keeps pests off the plots | Winged dog-lion | 1.0 |
| Tanuki (bake-danuki) | Japanese | Guardians, Sprites | Nature, Earth | Common | Found egg | Shapeshifts with a leaf on its head; drums its belly | Raccoon dog (with a straw hat as an Adult) | 1.0 |
| Haetae (Xiezhi) | Korean, Chinese | Guardians | Water, Earth | Uncommon | Rare Peddler egg; then breeding | Justice beast: breaks up squabbles and prevents fire accidents | Lion-like, single horn, bell collar | Later |
| Cù-sìth | Scottish | Guardians | Nature, Frost | Uncommon | Wild (misty morning) | Barks three times as a (harmless) notification sound | Huge, shaggy, green hound | Later |
| Cait-sìth | Scottish and Irish | Guardians, Sprites | Nature, Frost | Uncommon | Event: late October | Keeps watch at night; mischievous around Samhain | Black cat the size of a dog, with a white chest spot | Later |
| Nemean Lion | Greek | Guardians | Metal, Earth | Rare | Combo: Guardians in a Ruins habitat plus Metal food; rare visitor (Iron Bean lure, Ruins habitat) | Never gets sick; only its own claws can groom it | Golden lion with a gleaming hide | Later |
| Bulgae | Korean | Guardians | Fire, Frost | Rare | Event: eclipse (real calendar) | Chases the sun and moon; naps in shadow | Dark-furred fire dog with ember paws | Later |
| Ammit | Egyptian | Guardians, Deepborn | Earth, Water | Rare | Rare visitor at dusk in a Ruins habitat (Iron Bean lure); then breeding | Eats spoiled leftovers, turning them into fertiliser | Crocodile head, lion front, hippo rear | Later |

#### Deepborn
| Species | Mythology | Families | Elements | Rarity | Obtained | Quirk | Look | Phase |
|---|---|---|---|---|---|---|---|---|
| Kelpie | Scottish | Deepborn, Hoofed | Water, Frost | Uncommon | **Starter** | Tries to coax others into the pond; they come back damp and cross | Horse with a dripping seaweed mane | MVP |
| Hippocampus | Greek | Deepborn, Hoofed | Water | Common | Found egg (pond) | Surfs and splashes | Horse front, fish tail | 1.0 |
| Namazu | Japanese | Deepborn | Earth, Water | Uncommon | Wild (pond) | When restless, the whole strip trembles a little (can be turned off) | Giant whiskered catfish | 1.0 |
| Kraken | Norse | Deepborn | Water, Frost | Epic | Combo: Deepborn × Deepborn at new moon; rare visitor at the Pond (Pond fish lure), most often at new moon | **Lives below the screen edge:** only its tentacles reach up into the strip | Enormous squid | 1.0 |
| Makara ⚠ | Hindu and Buddhist (South and Southeast Asia) | Deepborn | Water, Earth | Rare | Rare visitor at the Pond (Sacred Lotus lure); then breeding | Lazes at the pond edge and sprays plants with its trunk | Crocodile jaws, elephant trunk, fish tail | Later |
| Encantado | Amazonian | Deepborn, Sprites | Water | Uncommon | Event: festival nights | Loves music and parties; disappears at dawn | Pink river dolphin | Later |
| Afanc | Welsh | Deepborn | Water, Earth | Common | Found egg | Builds little dams (free decor) | Beaver-crocodile | Later |
| Selkie (seal form) | Scottish, Irish, Norse | Deepborn | Water, Frost | Uncommon | Wild (shore) | Hides its "skin", a collectible you can find | Grey seal with soulful eyes | Later |

#### Sprites
| Species | Mythology | Families | Elements | Rarity | Obtained | Quirk | Look | Phase |
|---|---|---|---|---|---|---|---|---|
| Salamander | Renaissance alchemy (Paracelsus) | Sprites, Dragonkin | Fire | Common | Given with the first incubator | Warms incubators, so eggs hatch faster nearby | Small lizard wreathed in flame | MVP |
| Carbuncle | South American mining folklore | Sprites | Earth, Metal | Rare | Wild (night) | The gem on its forehead matches its color; sheds gem dust | Small furry creature with a glowing gem | 1.0 |
| Jackalope | North American folklore | Sprites, Hoofed | Earth, Nature | Common | Wild | Mimics sounds and echoes your clicks | Rabbit with little antlers | 1.0 |
| Wolpertinger | Bavarian | Sprites | Nature, Earth, Air | Common | Found egg; combo: Jackalope × Skyborne | **Every one is assembled from random parts** (antlers, wings, fangs), showing off the genetics system | Squirrel-hare with random antlers and wings | 1.0 |
| Kodama | Japanese | Sprites | Nature | Common | Appears in a fully grown garden tree | Lives in one tree, which then grows faster; echoes sounds | Tiny pale tree spirit (our own design, not the film version) | 1.0 |
| Kamaitachi | Japanese | Sprites | Air | Common | Wild (windy) | Harvests ripe crops on its own | Weasel with sickle claws riding a little whirlwind | 1.0 |
| Tsuchinoko | Japanese | Sprites | Earth | Common | Wild | Hops long distances; shy | Short, fat snake | Later |
| Squonk | Pennsylvania lumberjack folklore | Sprites | Water | Common | Wild (rain) | Cries constantly; when very sad it dissolves into a puddle and reforms later | Warty, saggy and adorable | Later |
| Will-o'-the-wisp | European | Sprites | Fire, Air | Common | Night visitor | A light source that leads lost items home | Floating flame | Later |

### 5.3 Legendaries (can't breed; earned through quests)
| Legendary | Mythology | Element | How it's earned | Notes | Phase |
|---|---|---|---|---|---|
| **Azure Dragon** (Qinglong) | Chinese Four Symbols: East, spring, wood | Nature | Spring quest: raise 4 Nature Adults, grow a full grove, make an offering at dawn in the East segment | Each Symbol stays as a guardian of its strip segment | 1.0 |
| **Vermilion Bird** (Zhuque) | South, summer, fire | Fire | Summer quest: enshrine a Phoenix, keep Fire habitats happy for 3 days | | 1.0 |
| **White Tiger** (Baihu) | West, autumn, metal | Metal | Autumn quest: collect Metal relics (bronze feathers, Alicanto ore), win the guardian's trust | | 1.0 |
| **Black Tortoise** (Xuanwu) | North, winter, water | Water | Winter quest: Deepborn elders, a frozen-pond event | Tortoise and snake with two personalities | 1.0 |
| **Yellow Dragon** (Huanglong) | Center, earth (the fifth guardian) | Earth | Have all Four Symbols | The capstone of the main collection | 1.0 |
| **Behemoth, Leviathan, Ziz** | Hebrew Bible and later Jewish legend: the primordial beasts of land, sea and air | Earth / Water / Air | A late-game trio, one quest line each | Very large: shown like the Roc and Kraken, only partly on screen | Later |
| **Kun-Peng** | Chinese (*Zhuangzi*) | Water → Air | A rare fish in the pond | A giant fish that **turns into a giant bird** at Adult | Later |

### 5.4 Extended candidate pool (by mythology)
More creatures for updates. ⚠ = sensitive or sacred: hidden when that setting is off (§5.5).

| Mythology | Candidates |
|---|---|
| Greek and Roman | Hydra (grows a head when it sneezes), Ladon, Cetus/Ketos, Khalkotauroi (bronze fire bulls), Golden Ram, Teumessian Fox and Laelaps (a paradox pair), Erymanthian Boar, Python, Orthrus (two-headed hound) |
| Norse | World Serpent (Jörmungandr, legendary), Fenrir, Sleipnir, Hafgufa, Nøkk (water horse), Ratatoskr (Yggdrasil's squirrel), Huginn and Muninn, Heiðrún and Eikþyrnir (Yggdrasil's goat and stag) |
| Celtic and British | Púca, Each-uisge, Questing Beast, Barghest, Salmon of Knowledge, Lambton Worm, Y Ddraig Goch (as a Western Dragon regional color) |
| Slavic, Baltic, Finnish | Raróg (fire falcon), Chudo-Yudo, Žaltys (Lithuanian house snake), Iku-Turso, Lohikäärme, Alkonost / Sirin / Gamayun (human-faced: stylise or skip) |
| Germanic and Alpine | Elwetritsch, Nachtkrapp |
| French, Iberian, Basque | Chichevache (the Bicorn's starving partner, a great pair), Vouivre, Peluda, Cuélebre, Herensuge, Coca |
| Medieval bestiary and heraldry | Basilisk, Cockatrice, Yale (swivel-horned), Bonnacon, Alphyn, Enfield, Panther (sweet-breathed), Manticore (human face: stylise) |
| Egyptian | Hieracosphinx (falcon-headed sphinx), Criosphinx (ram-headed sphinx), Akhekh (Egyptian griffin), Apep ⚠ (a deity) |
| Mesopotamian | Lamassu/Shedu (human-headed: stylise), Ugallu, Urmahlullu, Kusarikku |
| Persian | Huma (the bird that never lands), Azhi Dahaka (three-headed shadow dragon), the Homa griffin of Persepolis, Gav-aevo-data (primordial bull) |
| Arabian | Bahamut (the cosmic fish, not the modern franchise dragon), Falak (the serpent beneath it), Anqa, Buraq ⚠ |
| Hebrew and Jewish legend | Shamir (a tiny stone-cutting worm), Milcham (an immortal phoenix-like bird), Re'em (giant wild ox) |
| Indian | Yali/Vyala (temple guardian beast), Gandaberunda ⚠ (two-headed bird; a state emblem), Chakora (core), Garuda ⚠, Naga ⚠, Hamsa ⚠, Airavata ⚠, Kamadhenu ⚠, Sharabha ⚠ |
| Chinese | Bai Ze, Luduan, Nian (the New Year beast, an event), Jingwei, Bifang (one-legged fire crane), Dijiang (faceless dancer), Jiaolong, Yinglong (winged dragon), Zhulong (torch dragon), Tiangou (moon-eating dog), Dangkang (a boar that heralds the harvest), Chongming bird, **the Nine Sons of the Dragon** (Bixi, Chiwen, Pulao, Bi'an, Taotie, Baxia, Yazi, Suanni, Jiaotu) as Lóng offspring variants |
| Japanese | Nekomata, Okuri-inu, Mizuchi, Yamata no Orochi (eight-headed, legendary), Amabie, Hakutaku, Umibōzu, Tengu (humanoid; skip) |
| Korean | Bulgasari (iron-eater), Jangsanbeom, Inmyeonjo (human face: skip) |
| Southeast Asian | Minokawa (the giant bird that swallows the moon), Ibong Adarna (healing songbird), Singha, Gajasimha (elephant-lion), Sigbin, Barong ⚠ |
| African | Ninki Nanka (West African swamp dragon), Impundulu (Zulu/Xhosa lightning bird), Inkanyamba (storm serpent), Grootslang (gem-hoarding elephant-serpent), Abada (small two-horned unicorn from the Congo), Mngwa, Adze (firefly spirit), Mokele-mbembe and Kongamato (cryptids), Aido-Hwedo ⚠ and Ayida-Weddo ⚠ (deities) |
| Mesoamerican | Ahuizotl, Cipactli (primordial crocodile). Camazotz ⚠ and Xolotl ⚠ (deities) |
| South American | Amaru (Andean two-headed serpent), Ccoa (hail cat), Peuchen (flying snake), Teju Jagua (seven-headed lizard guardian of fruit), Nguruvilu (fox-snake) |
| North American folklore | Hodag, Wampus cat, Snallygaster, Hidebehind, Piasa ⚠. Mishipeshu ⚠, Horned Serpent ⚠, Wendigo ⚠, Amarok ⚠ |
| Oceanian | Pouakai (Māori giant bird), Hakawai (Māori sky bird heard at night). Taniwha ⚠, Moʻo ⚠, Rainbow Serpent ⚠, Bunyip ⚠ |

### 5.5 Cultural respect and content settings
**Decision (Q21):** every creature appears as its original, by name. Instead of leaving creatures out, players choose what they see.

**Two settings:**
1. **Sensitive and sacred creatures** (⚠): asked as a plain two-button choice ("Include" / "Leave out") during first-launch setup, and changeable later in Settings. ⚠ covers beings that are sacred or worshipped in living religions, ancestral beings, deities, and figures from living Indigenous traditions (the Thunderbird, Garuda, Naga, Makara, Buraq, the Rainbow Serpent, Wendigo, and so on).
2. **One toggle per mythology** (Greek and Roman, Norse, Celtic and British, Slavic/Baltic/Finnish, Germanic and Alpine, French/Iberian/Basque, medieval bestiary, Egyptian, Mesopotamian, Persian, Arabian, Hebrew and Jewish legend, Indian, Chinese, Japanese, Korean, Southeast Asian, African, Mesoamerican, South American, North American, Oceanian, alchemy and Renaissance). **All on by default**, in Settings.

**How the filter works:**
- A species is available when **any** of its mythologies is switched on (F3), and, if it's ⚠, the sensitive setting is on.
- A disabled species never shows up as an egg, a visitor, a combo result, Peddler stock, a quest reward or a bestiary page. A combo whose result is disabled simply doesn't fire.
- A legendary quest whose creatures are disabled (for example the Four Symbols with Chinese switched off) is hidden.
- Creatures you **already own** from a disabled set move to the hall and are hidden. They're never deleted and come back when you switch the setting on again (F2).
- Sacred plants follow the same two settings (F4).

**Still true for every creature:** each bestiary entry names its origin, and the lore text is original and respectful. **No borrowed modern designs**: for example, no hippogriff bowing ritual (Harry Potter), no rattling-head kodama (Princess Mononoke), no franchise Bahamut dragon, no Pokémon look-alikes (Ninetales, Ho-Oh).

---

## 6. Life stages

**Growth model:** each stage needs a number of **growth hours**. A creature earns them only while the game is open, at `speed × care multiplier`.
- The **care multiplier** runs from 0.5 (neglected) to 1.25 (thriving), based on the creature's average need satisfaction.
- **Rarity** scales every threshold: Common ×0.75, Uncommon ×1.0, Rare ×1.5, Epic ×2.0, Legendary ×3.0.
- A **global speed setting** (Q15) scales everything: 0.5× relaxed, 1× default, 2× brisk, plus a debug-only 60×.

| Stage | Growth hours (Uncommon, 1×) | Cumulative | What you do | Needs active (decay multiplier) | Look | Moves on when |
|---|---|---|---|---|---|---|
| **Egg** | 0.5 (incubation) | 0.5 | Keep it warm (click to turn it, or let a Salamander do it), feed incubation foods that nudge element or aspect | Warmth only | Family egg pattern with a hint of element tint; the color is a surprise | Incubation done → wobbles → you click to hatch (or auto-hatch, Q16) |
| **Baby** | 1 | 1.5 | Name it, feed it often, pet it; bonding begins | Hunger, Happiness, Energy, Cleanliness (×1.5) | Chibi: big head and eyes, nub horns or wings | Growth hours reached |
| **Child** | 3 | 4.5 | Play and train (shapes talents and personality), first friendships | All (×1.2) | Longer proportions, features emerging | Growth hours reached |
| **Teen** | 6 | 10.5 | The **diet window**: aspect and element foods count toward an awakening. Light duties | All (×1.0), mood swings | Gangly; partial horns, plumes and tails | Growth hours reached. **Special evolutions resolve here**: Imugi → Yong, Nine-tailed Fox tail count, Zmey heads, Kun → Peng |
| **Adult** | 100 | 110.5 | Duties, breeding, all interactions | All (×0.8) | The full design | Adult hours reached: about 2–3 weeks for someone who keeps the game open about 8 hours a day |
| **Elder** | Open-ended | — | Teaching aura (young creatures nearby grow faster), Enshrine or Rebirth | All (×0.7), sleeps more | Silvered muzzle, longer plumes and whiskers, wise eyes | Your choice (below) |

**After Elder (recommended default, Q17: no death):**
- **Stay:** elders can live on indefinitely, as helpers and teachers.
- **Enshrine:** the elder rises into the Sanctuary's **night sky** as a star. It shows in the sky band at night and grants a small permanent **Legacy perk** based on its element, aspect and best talent (for example +3% Fire growth or +1% shiny odds). Its record stays in the family tree forever.
- **Rebirth Rite** (needs a Peach of Immortality): the elder returns to an **egg** with the same name and genome, plus one talent kept. It's the way to keep a favorite forever. The Phoenix does this for free.
- **Release:** possible at any stage. The creature walks off the screen edge and leaves a keepsake. Released creatures stay in the family tree.

---

## 7. Variation system

Three visible axes that combine freely: **element** (type), **aspect** (alignment and essence) and **color** (palette and morph). All of them are inherited.

### 7.1 Elements
Eight elements. Each one affects accent colors, particles, preferred habitats, food likes and a talent bonus.

| Element | Accent and particles | Preferred habitat | Talent bonus | Example likes |
|---|---|---|---|---|
| Fire | Ember orange, sparks | Volcano | Guarding | Ember Pepper |
| Water | Teal, droplets | Lake shore, Pond | Nurturing | Tidekelp |
| Earth | Ochre, pebbles | Meadow, Ruins | Foraging | Stoneroot |
| Air | Pale sky, feathers and wisps | Sky cliffs | Foraging | Windleaf |
| Storm | Electric violet, sparks | Sky cliffs (storm weather) | Guarding | Thunder Gourd |
| Frost | Ice blue, snowflakes | Snowfield | Nurturing | Frostmint |
| Nature | Leaf green, petals | Grove, Garden | Gardening | Wildbloom |
| Metal | Bronze and silver, glints | Ruins | Charm | Iron Bean |

- **Allowed elements are listed per species** (§5.2). If a creature inherits an element its species can't have, it falls back to the species default.
- **Dual element:** if a creature's two inherited elements differ and its species allows both, there's a 15% chance it hatches **dual-element**: two accent colors and both particle sets, and it counts for both habitats.
- **Stretch goal:** a five-element cycle (inspired by Wu Xing) giving companionship bonuses between neighbours, e.g. Nature feeds Fire.

### 7.2 Aspects (alignment and essence)
In the genome, aspects are **recessive**: a creature shows one only with two copies, while carriers pass it on silently. A Teen can also **awaken** an aspect through diet (§10), which writes one copy into its bloodline.

| Aspect | Theme | Look (shader and overlay) | Gameplay twist (kept small) |
|---|---|---|---|
| Normal | — | — | — |
| **Radiant** | Light, holy | Soft rim glow, halo motes, warmer palette | Mood aura for neighbours; glows at night; eats a little more |
| **Corrupted** | Dark, shadow | Violet-black veins, smoky aura, glowing eyes | Talents +10%; mischievous (small pranks); gets lonely faster. A Unicorn can purify it if you want (the creature stays a carrier) |
| **Celestial** | Stars and night | A starfield texture across its main color, twinkles | Grows +25% at night and −10% by day; sometimes drops Stardust |
| **Spectral** | Ghostly | 60% alpha, a gentle wave distortion, floats | Hunger −30%; walks through decor; can't hold items |
| **Crystalline** | Gem and mineral | Facets that catch the light, a sparkle sweep | Sheds gem shards; rarely gets sick; moves slower |
| **Primal** | Ancient and wild | 15% larger, tribal markings overlay | More energy, Guarding/Foraging +, grows 15% slower |
| **Overgrown** | Moss and blossom | Moss and vine overlay, small flowers that open and close, drifting petals | Gardening +; slowly heals in rain; plots next to it grow 5% faster |
| **Abyssal** | The deep sea | Deep blue-black gradient, glowing bioluminescent spots, a little lure-light | A light source at night; happier next to the Pond; a little slower away from water |
| **Dream** | Sleep and dreams | Pastel haze, drowsy eyes, drifting motes and soft sparkles | Sleeps more, but keeps growing while asleep; sleeping neighbours wake up happier |

Clockwork was considered and dropped (Q27). Each new aspect has its own awakening food (§10.2).

**Per-species limits:**
- Most species allow every aspect.
- Cadejo is always Radiant or Corrupted.
- Legendaries have a fixed aspect.
- A Corrupted Unicorn is the main route to the Bicorn.

### 7.3 Colors
**Standard palettes (inherited normally):**
- Each species has its own **Default** palette.
- There are **12 shared palettes**: Ember, Sunflower, Moss, Teal, Azure, Indigo, Amethyst, Rose, Sand, Slate, Umber, Ivory.

**Morphs (special colors):**
| Morph | How you get it | Base odds | Rendering |
|---|---|---|---|
| **Shiny** | Rolled when the egg is conceived; not inherited | 1 / 1024 | The species' own alternate palette plus a sparkle when it hatches and occasional twinkles |
| **Albino** | Recessive gene | Wild carriers 5%; new mutation 0.2% | White ramps, pink-red eyes |
| **Leucistic** | Recessive gene | Wild carriers 5% | Pale ramps, normal eyes |
| **Melanistic** | Recessive gene | Wild carriers 5% | Near-black ramps with colored highlights |
| **Pastel** | Dominant modifier | Wild 2% | Lower saturation, softer |
| **Vivid** | Dominant modifier | Wild 2% | Higher saturation and contrast |
| **Piebald** *(stretch)* | Recessive pattern gene | Wild carriers 3% | A white patch mask |
| **Inverse** | Not genetic: a mutation, or an egg incubated by the Mirror Pool at new moon | 1 / 2000, or 100% via the event | Colors inverted after the palette (outline kept) |
| **Gilded** | Not genetic | 1 / 4096 (higher with a Pixiu or Alicanto in the Sanctuary) | Metallic gold sheen with a moving glint |
| **Prismatic** | Not genetic | 1 / 16384 | Hue slowly cycling over the body |

**Stacking order:**
1. Base palette: Albino > Melanistic > Leucistic > Shiny palette > standard palette > Default
2. Pastel or Vivid adjustment
3. Inverse, Gilded or Prismatic effect
4. Aspect overlay
5. Element particles

For example, a shiny albino uses the albino palette plus the shiny sparkle. You confirm the rules in Q30.

**Ways to raise shiny odds (they multiply, capped at 1/64):**
- Starfruit Tart in both parents' diet: ×2
- Parents of different origins (one wild, one bred): ×1.5
- "Lucky Nest" upgrade: ×1.5
- Enshrined-star Legacy perks: a small bonus each

### 7.4 How many combinations, and how the art keeps up
At 1.0 that's about 48 species × ~3 allowed elements (plus duals) × 10 aspects × (13 palettes + 9 morphs) ≈ **32,000 visual combinations**, before talents and personalities. **None of these needs its own sprite.** We draw one sprite set per species and stage. Everything else is done in shaders:
- Sprites are drawn in **indexed colors**: 4 ramps (main, secondary, accent, eyes/belly) × 4 shades = 16 slots.
- A **palette-swap shader** maps those slots to a row of a palette lookup texture. Morphs are extra rows or post effects, aspects are shader layers plus small overlay textures, and elements are particle scenes plus the accent ramp.

**Art budget per species:**
- 5 stages (Baby–Elder), plus an egg design per family with a per-species detail.
- About 6 animations per stage: idle, walk, sleep, eat, happy, sad. Flyers add a fly animation.
- At 32–64 px sprites, that's roughly 150 frames per species.

**Ways to cut the art work:**
- Shared animation templates per body plan
- Babies drawn as chibi versions of the Child
- Elder drawn as an edit of the Adult
- Skeletal or cutout animation instead of frame-by-frame (Q41)

---

## 8. Breeding, genetics and family tree

### 8.1 Requirements
**Breed as often as you like (Q36).** Breeding is optional: it's how you aim for a specific creature, never how you progress. So there's no cooldown and no friendship or mood gate.
- Both parents are **Adults**. Elders can't breed (Q33).
- They **share a family** (egg group), or they match a **special combo** (§8.3).
- Neither is **Sick** or **Sulking** (they'd rather rest).
- **Not closely related:** parent × child and full siblings are blocked by default. Half-siblings and cousins are allowed with no penalty (Q34).
- A free **nest slot** (1 at start, up to 3).
- **No sexes** by default: any compatible pair can breed (Q32). Lore pairs (Fenghuang's feng and huang, Komainu's open and closed mouth) are cosmetic forms that give a bonus as a bonded pair.

**Timeline** (play time):
1. Courtship: 10 minutes
2. Nesting: 30 minutes (rarity-scaled)
3. Egg laid, with a 3% chance of twins. The pair can start again right away; the number of nests (1–3) is the only limit.

**Optional nest items:**
- Element incense: +25% chance for that element's allele
- Aspect foods in the parents' diet
- Starfruit Tart (shiny odds)
- Cinnamon Nest (Phoenix combo)

### 8.2 Inheritance
Every gene has **two copies**, one from each parent, picked at random. The **genome is rolled when the egg is laid**, so an egg's genes are fixed and only *expression* can be nudged during incubation.

| Gene | Copies | How it's expressed |
|---|---|---|
| Species | — | See §8.3. By default 50/50 between the parents' species, weighted by rarity: the rarer parent's species is a little less likely |
| Element | 2 element alleles | Picks one allowed allele (incubation foods tip the pick); 15% chance of dual if both are allowed and different |
| Aspect | 2 aspect alleles (Normal is dominant) | Shows only if both copies are the same non-Normal aspect |
| Palette | 2 palette alleles | Codominant: 50/50 between the two, nudged by incubation foods |
| Albino, Leucistic, Melanistic, Piebald | 2 copies each (on/off) | Recessive: shows only with both copies |
| Pastel, Vivid | 2 copies each | Dominant: one copy is enough |
| Talent potentials | One number per talent | Average of the parents, ±15% random |
| Personality | — | 30% chance to inherit each parent's main trait, otherwise random |
| Size | Number | Average of the parents, ±5% (range 0.9–1.1) |
| Species-specific | e.g. Wolpertinger parts | Rules defined per species |

**Mutation:** each gene has a 2% chance to change one allele (to a random allowed element or a random standard palette, or a morph gene flipping on at 0.2%). The Journal shows a "mutation!" tag in the egg's history.

**Wild and found eggs:** palettes come from a weighted wild pool (60% Default). Carrier rates are 5% per color morph gene and 3% per aspect.

**Seeing the genes:** by default the Journal shows **visible traits** plus "carrier?" hints only after the **Gene Lens** upgrade (an early research unlock). Q35 asks whether genes should be fully open from the start.

### 8.3 Special combos (hybrid species)
- Combos also work **across families**; that's what makes them special.
- They're hidden in the bestiary until discovered. Elders and the Peddler drop riddle-style hints.
- The table shows the main ones. The full list lives in the content tables and also includes the Nemean Lion, Tarasque and Anzû combos from §5.2.

| Result | Parents | Condition | Chance |
|---|---|---|---|
| Hippogriff | Griffin × any Hoofed | — | 20% |
| Bicorn | Corrupted Unicorn × any Hoofed | — | 30% |
| Phoenix | Firebird × Firebird or Bennu | Cinnamon Nest in the nest slot | 15% |
| Zmey | Western Dragon × Lindworm | Either parent is Fire | 15% |
| Feathered Serpent | Wyvern × any Skyborne | Laid at dawn (05:00–08:00 local time) | 15% |
| Pegasus | any Hoofed × any Skyborne | Nest next to the Pond | 10% |
| Fenghuang | Phoenix × any Skyborne | A grown Wutong tree | 15% |
| Simurgh | Chamrosh × Phoenix or Fenghuang | A grown Tree of All Seeds | 10% |
| Chimera | any Guardians × any Dragonkin | One parent is Fire | 10% |
| Nine-tailed Fox | any Guardians × any Sprites | Laid at night, full moon | 10% |
| Pixiu | Komainu × any Skyborne | 1,000 Gleam offered at the nest | 15% |
| Roc | Griffin × Wyvern | Sky cliffs habitat, both parents' size ≥ 1.05 | 5% |
| Mušḫuššu | Lindworm × any Guardians | Ruins habitat | 10% |
| Kraken | Deepborn × Deepborn | New moon | 5% |
| Wolpertinger | Jackalope × any Skyborne | — | 20% |
| Lóng (as Yong) | *(evolution, not breeding)* Imugi holding a Yeouiju pearl as it becomes Adult | — | 100% |

### 8.4 Family tree
Every creature you've ever owned keeps a slim **lineage record**, including released and enshrined ones: id, name, species, look summary, parents, generation, status, dates. 10,000 records is only about 3 MB, so **nothing is pruned**.

- **Generation:** wild, found and starter creatures are generation 0. Bred creatures are max(parents) + 1.
- **House name:** optional. When a creature founds a line, you can give it a house name that its descendants inherit ("Ember House, gen 7").

**Journal views:**
- **Pedigree:** ancestors, 4 generations at a time, scrolling left to go further back.
- **Descendants:** a fan-out tree.
- **Carrier highlight:** with the Gene Lens, a toggle marks who carries the albino gene and so on.
- **Lineage stats:** the longest line, the most shinies, the aspects fixed in the line.
- Click any node to jump to that creature or its record.

---

## 9. Care, needs, personality and duties

### 9.1 Needs
All needs run from 0 to 100. The times below are how long a need takes to drain from 100 to 0 for an Adult at 1× speed; stage multipliers apply (§6).

| Need | Drains in | Refilled by | At 0 |
|---|---|---|---|
| Hunger | ~4 h | Food (by hand, auto-feeder, a Nanny) | Growth ×0.5; health starts to drop after 1 h |
| Happiness | ~6 h | Petting, play, liked food, friends, a matching habitat, decor | Sulks: no duties, no breeding |
| Energy | Activity-based | Sleep (automatic; more at night) | Falls asleep where it stands |
| Cleanliness | ~8 h | Brushing, bathing at the pond, self-grooming (personality) | Mood falls faster; health starts to drop after 2 h |
| Health | Derived | Food, cleanliness; medicine herb, Caladrius | Below 30%: **Sick** (growth ×0.5, needs rest), never death |
| Bond | Long-term, slow decay | Every interaction | Higher bond means a bigger care multiplier, more tails for the fox, better duty output |

- **Auto-feeder and water trough** (early upgrades) hold N servings. Creatures eat on their own when hungry, which is what keeps the game idle-friendly.
- **Nothing drains while the game is closed** (§1.5).

### 9.2 Interactions
- **Feed:** drag food on, press Feed on the focus panel, or let it eat from the feeder.
- **Pet:** click it, rub by hovering, or press Pet on the focus panel.
- **Play:** toys such as a ball, the pearl for Lóng, a feather.
- **Clean:** a brush, or a dip in the pond.
- **Train:** Child and Teen only. Short play choices raise talents.
- **Medicine**
- **Rename, Favorite, Move habitat, Send to hall (stasis), Release, Enshrine**

### 9.3 Personality traits
Each creature has 1–2 traits. They change how fast needs drain and how it chooses what to do:

**Playful, Lazy, Gluttonous, Shy, Brave, Curious, Grumpy, Affectionate, Mischievous, Proud, Sleepy, Neat.**

For example, Neat self-grooms (cleanliness drains 30% slower), Shy loses happiness in crowded habitats, and Mischievous causes small pranks (hiding items) unless a Guardian is on duty.

### 9.4 Talents and duties (the automation layer)
Each creature has five **talents**, shown as 1–5 stars. They come from genetic potential, then grow through training, the element bonus and the species' natural affinity.

| Duty (Teen: light; Adult: full) | Talent | What it automates |
|---|---|---|
| Gardener | Gardening | Waters, plants saved seeds, harvests ripe crops |
| Forager | Foraging | Finds items, seeds and materials at the Wild Edge |
| Guardian | Guarding | Stops pranks and pests; mood bonus in its segment |
| Nanny | Nurturing | Feeds and comforts babies and children; growth bonus for the young |
| Entertainer | Charm | Draws wild visitors; earns more Gleam from visitors |

**Elders** have no duty slot, but give a **Teaching aura**: +15% growth for the young in their segment.

---

## 10. Garden, food and kitchen

### 10.1 Garden layout
- **Where:** in the garden window (§3.3), opened from the garden gate on the bar.
- **Plots:** 3 at start, up to 12. Each plot can be given an element (+25% speed for crops of that element).
- **Tree spots:** up to 3. Trees take one or two working days of play time to grow, then fruit again and again.
- **Water:** watering a plot gives +25% speed for its current growth cycle. Rain waters everything, and a Pegasus spring waters the plots next to it.
- **Play-time growth:** plants only grow while the game is open, like everything else (Q46). Crops take 10 minutes to 8 hours, so a day's planting can be harvested the same day.
- **Night- and day-favoured plants** grow twice as fast at their time of day, but never stop at the other. That way someone who only plays during the day can still grow everything (F1).
- **No withering:** ripe crops wait on the plant forever.
- **Pests (Later):** crows and moles cost you part of a harvest unless a Simargl or Guardian is on duty.
- **Seed sources:** the Peddler, Forager duty, Chamrosh, harvests (sometimes drop seeds), visitor gifts, quests.

### 10.2 Crops and trees
| Crop | Grows in | Kind | Use |
|---|---|---|---|
| Sunwheat | 10 min | Staple | Basic food (grain eaters); cooking base |
| Dewberries | 15 min | Staple | Basic food (fruit eaters) |
| Honeyroot | 30 min | Staple | Basic food (nectar and sweet); happiness |
| Pond fish | Passive at the pond | Staple | Basic food (fish and meat eaters) |
| Ember Pepper, Tidekelp, Stoneroot, Windleaf, Thunder Gourd, Frostmint, Wildbloom, Iron Bean | 1 h each | Element spice | Nudge an egg's element; element-loving creatures adore them; element incense |
| Sunpetal | 2 h, twice as fast by day | Aspect | Radiant awakening and expression |
| Shadeberry | 2 h, twice as fast at night | Aspect | Corrupted |
| Moondew Lily | 3 h, twice as fast at night | Aspect | Celestial |
| Ghostcap | 3 h, faster in rain | Aspect | Spectral |
| Primroot | 4 h | Aspect | Primal |
| Mossberry | 3 h, faster in rain | Aspect | Overgrown |
| Abyss Kelp | 4 h, only in a plot next to the Pond | Aspect | Abyssal |
| Lullaby Poppy | 3 h | Aspect | Dream; Baku lure |
| Crystal Pear *(tree)* | 12 h, then fruit every 4 h | Aspect | Crystalline |
| **Golden Apple** *(tree)* | 12 h, then every 6 h | Mythic (Greek Hesperides, Slavic Firebird tale) | Firebird lure; big happiness |
| **Peach of Immortality** *(tree)* | 20 h, then every 10 h | Mythic (Chinese) | Elder perks; Rebirth Rite ingredient |
| **Wutong tree** | 16 h | Mythic (Chinese) | Fenghuang perch (needed for its combo) |
| **Cinnamon tree** | 12 h | Mythic (Greek accounts of the Phoenix's cinnamon nest) | Cinnamon Nest (Phoenix combo) |
| **Tree of All Seeds** sapling | 24 h | Mythic (Persian) | Drops random seeds; needed for the Simurgh combo |
| Mandrake | 2 h | Mythic (European) | **Screams when pulled** (a small sound gag); rare reagent |
| Moly | 2 h | Mythic (Greek, the *Odyssey*) | Cures sickness; protects against pranks |
| Starfruit | 4 h | Special | Shiny odds (Starfruit Tart) |
| Ambrosia | 8 h, needs a Crystal Pear nearby | Mythic (Greek) | Big growth boost for one creature |

**Sacred plants (Q49).** They're tagged ⚠ and follow the sensitive-content and mythology settings, just like creatures (F4):

| Plant | Grows in | From | Use |
|---|---|---|---|
| Soma ⚠ | 6 h | Vedic (Hindu) | Energy and happiness to full for every creature on the strip |
| Haoma ⚠ | 6 h | Zoroastrian | Cures every sick creature; health +50 |
| Sacred Lotus ⚠ | 4 h, only in a plot next to the Pond | Hindu, Buddhist, Egyptian | Radiant awakening +2; can purify a Corrupted creature (like the Unicorn) |
| Tulsi (holy basil) ⚠ | 1 h | Hindu | Cures sickness; Radiant nudge for eggs |
| Mistletoe ⚠ | 4 h, grows on a mature tree | Celtic (druids), Norse | ×1.5 shiny odds for clutches laid nearby |
| Bodhi tree ⚠ *(tree)* | 24 h | Buddhist | Elders resting under it give double Teaching aura |
| Ash of Yggdrasil ⚠ *(tree)* | 24 h | Norse | All other trees grow 25% faster |
| Ceiba ⚠ *(tree)* | 24 h | Maya | Draws Skyborne visitors more often |

**Diet tags:**
- Each species likes 2–3 and dislikes 1 of: grain, fruit, nectar, fish/meat, mineral (Alicanto, Pixiu), moonlight (Chakora) and spice.
- Liked food gives +happiness, disliked food −happiness.

### 10.3 The kitchen
A **cook pot** in the Journal combines crops into meals, with cook timers of 1–30 minutes of play time. Recipes are unlocked by discovering them: trying combinations, Peddler scrolls, achievements.

| Recipe | Ingredients | Effect |
|---|---|---|
| Ember Porridge | Sunwheat + Ember Pepper | Hunger +60; Fire nudge if fed to an egg or a Teen |
| Moonlight Pudding | Moondew Lily + Dewberries | Celestial awakening +1 for a Teen; +happiness at night |
| Golden Apple Pie | Golden Apple + Sunwheat | Rare Firebird lure; happiness +40 for the whole strip |
| Keeper's Feast | 3 staples + 1 spice | Hunger and happiness +30 for every active creature |
| Cinnamon Nest | Cinnamon bark ×5 + a Firebird feather | Nest item: enables the Phoenix combo |
| Peach Elixir | Peach of Immortality + Honeyroot | Rebirth Rite reagent; gives an Elder +bond |
| Starfruit Tart | Starfruit + Honeyroot + Sunwheat | ×2 shiny odds for that pair's next clutch |
| Hearty Stew | Fish + Stoneroot + Wildbloom | Cures sickness; health +50 |

### 10.4 Awakening an aspect through diet
- A Teen that eats **5 servings** of one aspect's food has a **60% chance** to **awaken** that aspect when it becomes an Adult.
- An awakened creature shows the aspect and gains one copy of its gene, so it passes the aspect on.
- The Journal shows the progress ("Shadeberry 3/5").
- The rule is meant to be learned: the bestiary explains it after your first awakening.

---

## 11. Visitors, events and time

### 11.1 Wild visitors (lures)
Lures work much like Neko Atsume's food bowls, but with trust and conditions added:
1. You place a **lure** at the Wild Edge: a food, a decor piece or a recipe.
2. Every 10 minutes of play time, the game rolls for a visitor whose tags match the lure and whose conditions hold (time of day, weather, season, matching habitat on the strip).
3. A visitor stays for 15–30 minutes. Feed and pet it to fill its **trust meter**.
4. At full trust it leaves a **gift**: an egg of its species (25%), seeds, materials or a Gleam pouch.
5. Visitors you've already met get a bestiary page, which shows their conditions as hints.

**Rare routes (Q36, F5).** The 25 species that would otherwise need breeding (the combo species, plus a few with no wild source) also come without breeding, but more slowly:
- **Rare visitor:** its roll weight is a quarter of an ordinary visitor of the same rarity, and at full trust it leaves its egg 10% of the time instead of 25%.
- **Rare Peddler egg:** each Peddler visit has a 5% chance to stock one, and it costs Stardust.
- **Target:** on average, the rare route takes about **3× as long** as breeding the species with the right parents and conditions. The balance sim checks this for every one of the 25.
- **No control:** a rare-route egg rolls its element, aspect and color like any wild egg. Breeding stays the way to aim for a particular creature.
- Once you own one, you can breed more of it as usual.

### 11.2 Calendar, clock and weather
- **Time of day:** by default the local system clock drives sky color, sleep times, sunrise and night creatures, and when the star sky shows. Since nothing happens while the game is closed, someone who only plays during the day would never see night. So (F1):
  - Night-favoured things (crops, the Celestial growth bonus, night visitors) are **favoured** at night, never **only** at night.
  - A **Moon Lantern** decor item makes its strip segment count as night for night-loving creatures and visitors.
  - A setting swaps the real clock for an **in-game day cycle** (one full day per 2 hours of play).
- **Moon phase:** calculated from the real date (a simple algorithm). Full and new moon drive events and combos.
- **Seasons:** follow the real calendar, with a **hemisphere setting** (Q20). They drive seasonal crops, the Four Symbols quests and visitor pools.
- **Weather:** a weighted random cycle every 2–6 hours of play time (clear, rain, wind, storm, snow in winter, mist).
  - Rain waters the garden.
  - Storms boost Storm creatures and bring Raijū.
  - Wind brings the Shadhavar and Kamaitachi.

### 11.3 Festivals
Each festival is a few real days, with visitors, decor and an achievement:

| Festival | When | Visitor | Decor |
|---|---|---|---|
| Lunar New Year | Jan–Feb | Nian | Red lanterns |
| Nowruz | Spring equinox | Simurgh hints | Haft-sin table |
| Midsummer / Kupala Night | June | Firebird | Fern flowers |
| Samhain | Late October | Cait-sìth | — |
| Eclipses | Dates from a built-in table | Bulgae, Bakunawa | — |
| Winter solstice | December | Black Tortoise quest stage | — |

---

## 12. Other systems

Tags: **Core** = needed for the MVP, **Planned** = for 1.0, **Stretch** = maybe later.

| System | Summary | Tag |
|---|---|---|
| **Economy** | **Gleam** (soft currency): idle drops (more when happy), selling, visitor gifts. **Essence** (one per element): dropped by creatures of that element; for upgrades and incense. **Stardust**: elders, achievements, bestiary milestones, Celestial drops; for big unlocks. **Materials**: feathers, scales, shed horns, gem shards; for decor and items. | Core (Gleam), Planned (rest) |
| **Peddler** | A travelling merchant who visits every 3–6 hours of play time with rotating stock: seeds, lures, Common/Uncommon eggs, recipe scrolls, decor, and sometimes a rare egg (5% per visit, for Stardust; §11.1). Buys your surplus. | Core |
| **Upgrades** | Strip capacity, incubators, nests, plots, auto-feeder and trough, kitchen slots, habitats, Gene Lens, Lucky Nest, Peddler visit frequency. | Core |
| **Inventory** | Stackable items plus a separate egg list; 6-slot hotbar on the focus panel. | Core |
| **Habitats and decor** | Strip segments with a biome each; decor slots per segment (mood bonuses, interactions such as a perch, bath or toy). | Core (biomes), Planned (decor) |
| **Bestiary** | A page per species: stages, elements, aspects and colors seen, combos found, lore text with the mythology it comes from, completion rewards. | Core |
| **Family tree** | §8.4. | Planned (MVP: parent links only) |
| **Achievements** | 60–100: collection, lineage depth, care streaks, first shiny, festivals. | Planned |
| **Notifications** | Speech bubbles and icons on the strip and the focus panel's screen, a soft chime (optional), the window's attention flag. "Do not disturb" hours. Nothing pops up over your work. | Core |
| **First-launch setup** | Pick a starter egg, your hemisphere, and whether to include sensitive and sacred creatures (§5.5). Each choice can be changed later in Settings. | Core |
| **Settings** | Strip edge and monitor, height and scale, width, name tags (always or on hover), always-on-top, click-through mode, opacity, fps caps, sound, reduced motion (turns off the Namazu shake and flashes), sim speed, hemisphere, day/night source (real clock or in-game cycle), language. | Core |
| **Content filters** | The sensitive-creatures switch and one toggle per mythology, all on by default (§5.5). | Core (switch), Planned (per-mythology toggles) |
| **Name lists** | Names are suggested from lists per mythology; you can always type your own (Q58). Players can edit every list in Settings, with a **Reset to default** button per list. | Planned |
| **Save and load** | Autosave, versioned JSON, backups, export/import as a string (technical design §9). | Core |
| **Legacy** | Enshrined stars give perks; Rebirth Rite. | Planned |
| **Legendary quests** | The Four Symbols, then the Yellow Dragon; later the Primordial Trio. | Planned |
| **Expeditions** | Send Adults on timed trips to mythic lands (Kunlun, Avalon, Mount Qaf, the Duat, Yggdrasil's roots) for eggs and seeds. | Stretch |
| **Photo mode** | Screenshot the strip with frames and stickers. | Stretch |
| **Fishing** | A one-click mini-game at the pond (Kun-Peng's source). | Stretch |
| **Localisation** | English first; strings kept in a CSV/PO setup from day 1. | Planned |

---

## 13. Roadmap

Each milestone ends with something you can play. M0 comes first because the window has the most risk on your setup (GNOME on Wayland).

| Milestone | Scope | Done when |
|---|---|---|
| **M0: window spike** | A transparent, borderless, always-on-top strip at the bottom of the monitor; click-through on empty areas; a placeholder sprite walking; fps caps; CPU measured. Test X11/XWayland vs. native Wayland, and Compatibility vs. Forward+. | On your Ubuntu GNOME machine the strip stays on top while you click other windows, empty pixels pass clicks through, idle CPU is under 2% of one core, and the results are written up in `DECISIONS.md` |
| **M1: vertical slice** | One species (Western Dragon) from egg to Adult; Hunger and Happiness; feed and pet; SimClock; JSON save; pause on close; a minimal Journal window | A dragon hatches, grows to Adult over ~10 h of play, and survives restarts with nothing having changed while the game was closed. Headless tests cover the growth math and a save round-trip |
| **M2: core care** | All six stages, all needs, sickness, personalities, activity AI, 4 MVP species, habitats (2 biomes), auto-feeder, Gleam drops, the Peddler (basic). The new look's first half: the focus panel (§3.2, replacing M1's care bar) and name tags | 4 species are playable through the whole life cycle with no punishing outcomes; a balance sim reports time-to-Adult for each player profile |
| **M3: variants** | The palette-swap shader and lookup texture, elements with particles, aspects with overlays, morphs, bestiary pages | Any species renders any element/aspect/color combination correctly in a debug gallery scene, at 1 draw call per creature |
| **M4: breeding and lineage** | Genome, nests, combos, mutations, egg genome preview (Gene Lens), family tree UI | Breeding 1,000 simulated pairs gives distributions within ±2% of the design odds; the family tree browses 5+ generations |
| **M5: garden and kitchen** | The garden window (§3.3) with plots, trees, watering, crops, recipes, diet awakening, lures and wild visitors | Garden grows on play time; a Teen can be awakened into an aspect through diet; visitors leave eggs |
| **M6: MVP complete** | 12 MVP species, upgrades, duties (automation), notifications, first-launch setup, settings and the sensitive-content switch, achievements (first set), audio pass | You play it for a week as your daily desktop buddy, and a playtest log notes the pain points |
| **M7: content for 1.0** | About 48 species, events and festivals, weather, legendary quests (the Four Symbols and the Yellow Dragon), Legacy and Rebirth, per-mythology toggles, editable name lists | Every 1.0 species has its art, lore, bestiary page and a way to obtain it; the content validation test passes |
| **M8: polish and release** | Windows build, export presets, accessibility, localisation setup, save migration tests, (Steam?) | Release checklist done, no known save-breaking bugs |
| **Later** | The "Later" roster, Primordial Trio, Kun-Peng, expeditions, fishing, photo mode, piebald | — |
