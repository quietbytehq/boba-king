# Changelog

## 1.0.3 — 2026-11-28

QA-sweep fixes: both defects found by the v1.0.2 bug hunt
(docs/qa-report-v1.0.2.md) fixed at the root. No gameplay changes.

- **BUG FIX — barrels sank through the ground corner when
  rolling out of the world** (Stages 1, 4, 11 confirmed). In
  `_update_barrels` (scripts/journey_stage.gd and the copies in
  stages 1–3) the floor-support search window was ±4 px around a
  platform's span, but the despawn margins are x < −40 /
  x > 1320 — so a barrel rolling off the end of the ground lost
  support ~36 px before it could despawn and free-fell
  diagonally below the floor line while still partly on screen
  (despawns measured at (−25, 776) vs the y=641 ground rest
  height). Any platform flush with the world's edge (in practice
  the ground, 0..1280) now keeps supporting a barrel out to the
  despawn margin, so barrels leave the world at floor level;
  interior ledges keep the tight window and barrels still drop
  off them as before. Regression test:
  tests/test_barrel_edge.gd (probe: tests/qa/test_qa_barrel_traj.gd
  now passes — despawn at (−39, 641), max y 641).
- **BUG FIX — one engine ERROR printed when the Stage 2 boss
  was killed.** `_hit_sprocket_boss` in stage2.gd armed a 0.22 s
  hit-flash tween whose callback lambda captured the boss
  sprite; on the killing hit the sprite is freed at once, so the
  lambda fired with a dead capture: "ERROR: Lambda capture at
  index 0 was freed." The flash-restore tween is now armed only
  when the boss survives the hit (a dead sprite needs no
  restore). The identical latent pattern in journey_stage.gd's
  `damage_boss` got the same guard (it never fired there — the
  defeat fade keeps the sprite alive ~0.9 s — but the killing
  hit no longer arms a sprite-capturing tween). Stage 3's
  captain has no such tween; Stage 1 has no boss hit-flash.
  Verified with tests/qa/test_qa_s2_boss_death.gd: the ERROR
  line is gone; death, clear and transition still work.
- **Housekeeping:** the QA hunt's probe tests moved from
  tests/ to tests/qa/ so tools/test.sh (which globs
  tests/test_*.gd) runs only the real suite again.
- **Public release: the temporary god-mode dev feature is
  REMOVED.** The F9/G god mode added in 1.0.1 as a marked
  TEMP DEV FEATURE for glitch-hunting walkthroughs has been
  taken out completely for the public release: the
  `Game.god_mode` flag, F9/G toggle, signal and toast in
  game_state.gd; the damage skip, pit-fall rescue and HUD
  "GOD MODE" tag in stage1/2/3.gd and journey_stage.gd.
  Damage, pit falls (fixed spawn + lost life) and the HUD are
  back to their exact pre-1.0.1 behaviour. tests/test_god_mode.gd
  retired to _to_delete/ with the feature.

## 1.0.2 — 2026-11-28

Playtest fixes: the Stage 11 final fight now works, and the
hammer can be thrown, Thor-style.

- **BUG FIX — Stage 11 Boba King threw nothing.** Root cause in
  the barrel physics (`_update_barrels` in
  scripts/journey_stage.gd, and the same code in stages 1–3): a
  falling barrel switched to "resting" only when a physics frame
  STARTED with its centre inside a ~3 px window just above the
  floor. Boss-thrown barrels spawn ~100 px up and fall 7–13 px
  per frame, so they stepped clean over the window on every
  floor, fell through the stage and out of the world — Boba's
  aimed double barrels (and Golu's mini-barrels in Stage 9)
  vanished mid-air. Barrels placed already resting (Stages 1–3's
  timer spawns) were unaffected, which is why only boss throws
  disappeared. The fall now lands with a swept check (crossing
  the floor's rest height lands the barrel). Verified on the
  real Stage 11 scene: barrels land on Boba's platform and roll
  at the player, his contact damage hurts, and the HP ≤ 2
  barrel rain fires (tests/test_stage11_boba_attacks.gd).
- **NEW — Thor-style hammer throw** (all 11 stages). While the
  hammer is active, **X / J / left mouse click** (InputMap action
  `throw_hammer`, gamepad X too) throws it: it spins horizontally
  in Nugget's facing direction at 660 px/s up to ~320 px, then
  reverses and homes back to his CURRENT position; on arrival he
  catches it and can throw again. One flight at a time. A thrown
  hammer damages exactly what contact hammer damage damages —
  barrels (+100), bolts/wrenches/sparks (+50) and bosses (1 HP) —
  with one hit per pass per target, so the outbound and return
  passes can each land a hit but a single pass never
  multi-triggers. While the hammer is in flight, contact
  smashing is off (it is not in Nugget's hands). The hammer
  timer keeps its existing rules and keeps ticking during the
  flight; if it expires mid-flight, the hammer completes its
  return and vanishes on arrival instead of being caught.
  Held-hammer smashing is unchanged when not thrown. Covered by
  tests/test_hammer_throw.gd (spawn, range, return, catch,
  re-throw, exactly 1 HP off Boba per pass, barrel smash in
  Stage 1, boss hits in Stages 2 and 3).
- God mode (F9/G, TEMP DEV FEATURE) untouched, still present.
- Screenshots: docs/screenshots/stage11-barrels.png (a barrel
  mid-air in the final fight), hammer-throw.png and
  hammer-return.png (the throw out and coming back).

## 1.0.1 — 2026-11-28

Owner-requested polish pass after the first v1.0.0 playtest: new
fonts, an in-engine title, a HUD music button and a new jungle
track. No gameplay changes.

- **Fonts**: Luckiest Guy + Fredoka retired everywhere. Display
  text (game title, stage intro cards, boss names, ending headline,
  STAGE CLEAR / GAME OVER / PAUSED headings) now uses **Cinzel
  Decorative**; all UI text (HUD, PRESS ANY KEY, prompts, pause
  body, story hints, start footer/toasts) uses **Manrope**, with
  letterspacing, dark outlines/shadows on HUD text, gold reserved
  for titles/headings and white for values. Both fonts are OFL 1.1,
  bundled in assets/fonts/ with their licences (see NOTICE).
- **Title**: the start screen now uses a textless edit of the
  poster (the painted "BOBA KING / THE GOLDEN GEAR" lettering was
  removed and the area repainted as sky/dome/gears scenery) and
  draws "BOBA KING" in-engine in two-tone gold Cinzel Decorative.
  No subtitle ribbon.
- **Music toggle in the HUD**: every stage (1–11) now shows the ♪
  button at the top right of the HUD, left of the STAGE label —
  same persisted setting as the M key and the start/pause buttons,
  clickable mid-play without pausing.
- **Music**: "Tropical Loop" replaced by **"Joyful Jungle" by
  MintoDog** (OpenGameArt, CC0) — a bright 140 BPM jungle track,
  85.7 s stereo, looped in full. SFX unchanged.
- **Game logo**: the publisher-supplied Boba head logo is now the
  app icon (assets/icons/app_icon.png, set in project.godot) and
  the snap icon (snap/gui/icon.png + snap/gui/boba-king.png,
  512x512, 182 kB), replacing the golden-gear placeholder icon.
  The gear image itself stays — it is stage scenery in Stages 1–3.
- **TEMP DEV FEATURE — remove before any public release/tag**: a
  god mode for glitch-hunting walkthroughs. F9 (or G) toggles it
  (default OFF every launch, never saved): no damage or death,
  pit falls rescue Nugget onto his last safe ground, lives never
  decrease; score/pickups/hammer/progression unaffected. A gold
  "GOD MODE" tag shows on the stage HUD while it is on, with a
  toast on toggle. Flag + checks live behind `Game.god_mode`
  (scripts/game_state.gd) plus marked checks in stage1/2/3.gd and
  journey_stage.gd; covered by tests/test_god_mode.gd.

## 1.0.0 — 2026-11-27

THE FULL GAME. The story was replaced: no more Golden Gear / saw
plot anywhere (game text, docs, hint panels — the hint panels and
Game.has_saw are gone). Madhu couldn't pay King Boba's ransom, so he
kidnapped her by helicopter to his mountain fortress; Wajo told
Nugget; the chase runs 11 stages; Wajo supports with supply drops.

- **Story screens**: two finished hand-lettered comic pages used
  as-is, contain-fitted (every panel/callout visible), page 1 -> page
  2 -> Stage 1. The 5-panel slideshow machinery is retired.
- **11 stages, linear, score banking, intro cards** (stage + boss
  name). Stages 1-3 keep their layouts/mechanics, re-bossed; stages
  4-11 are new on a shared framework (scripts/journey_stage.gd).
- **Stage 1**: clear reworked — Boba's HELICOPTER (code-drawn, rotor
  animated) swoops in, he grabs the cage, they fly off.
- **Stage 2**: Sprocket promoted to boss (bigger, HP 3, fast bolt
  volleys in the boss zone). Clear is by boss defeat now.
- **Stage 3**: Wrench Monkey Captain boss (HP 3, 2.2 s aimed volleys,
  3 minions). The Monee saw beat is REMOVED entirely.
- **New stages/bosses**: S4 Harbor Docks / Pincha the Coconut Crab
  (armoured front — behind or above), S5 Pipeworks / Pipe Python
  (3 pipes, strike while exposed), S6 Highway Depot / Buggy the
  Conveyor Beetle (rams), S7 Power Plant / Sparky the Welder Sparrow
  (sine flight, spark bolts, swoops), S8 Greasy Kitchen / Grease Blob
  (slippery patches), S9 Jungle Gate / Golu the Guard Gorilla (HP 5,
  mini-Boba + charge), S10 Construction Yard / Forklift Mole (strike
  while crash-stunned), S11 Kong's Fortress / BOBA KING (HP 8, double
  barrels, barrel rain at low HP).
- **Boss framework**: one reusable pattern — HP pips, hit flash,
  hammer-only damage, one hit per touch with cooldown, defeat ->
  clear. Stage 11's defeat lowers and opens the cage: Madhu hops out
  free, then the ENDING screen (final score, press any key to start).
- **Wajo's supply drops** in every stage: mid-stage (heart if hurt,
  else burgers +150) and pre-boss (always a hammer), parachute crates
  with Wajo waving them off.
- **Stand-straight on rides** (the stopped v0.8.1 item, now done):
  on the Stage 2 lift or any belt with no input, Nugget shows the
  idle pose while the ride carries him.
- New art: 8 stage backdrops (harbour, pipeworks, highway, power
  plant, kitchen, jungle, construction, fortress) + soft variants,
  and 7 boss sprites (Pincha, Python, Buggy, Sparky, Grease Blob,
  Forklift Mole, Madhu free) — AI-generated for this project, keyed
  locally (see NOTICE).
- Tests: suite extended — story flow, supply drops, stand-straight
  rides, journey stage wiring, and DRIVEN boss fights for every boss
  (hammer-only probe + scripted defeats), helicopter escape, Captain
  fight; saw/hint assertions updated to the new reality.


## 0.8.0 — 2026-11-26

Five playtest notes on v0.7.0. No gameplay numbers changed except the
new belt carry: barrel intervals/speeds, jump physics, layouts and
ladders are exactly as in 0.7.0.

- **Conveyor belts carry the player**: the belt strips drawn in the
  stages are now real transport. Stand on one and it carries Nugget at
  the belt's speed — ground belts +55 px/s (the cargo's speed), the
  upper Stage 2 belt +42 px/s — walking adds on top (with the belt or
  against it), and the carry applies only while grounded: never in the
  air, never on a ladder, and it stops the frame he leaves the belt.
  New `tests/test_conveyor.gd` proves it with real gameplay: drift
  54.5 px/s measured on the Stage 2 ground belt, 42.8 on the upper
  belt, 0.00 drift on plain floor, no push while airborne.
- **Story text smaller and fancier**: story and hint captions drop
  from 26 px to 19 px (−27%) in the same Fredoka caption face, now
  with +1 px glyph spacing and line spacing at ~30% of the font size,
  so the smaller text breathes instead of crowding. Headlines stay in
  Luckiest Guy. Wording unchanged; all 5 story panels and both hint
  panels re-verified at 1280×720 — every caption sits inside its
  cream comic box with room to spare.
- **Boba holds Madhu's cage**: the stand pose is NEW art — Boba in
  profile, snarling, gripping Madhu's cage by its handle in one fist
  (the baby robot monkey visible inside) — normalised onto the same
  shared 2170×1847 canvas and foot baseline (row 1846) as every other
  Boba frame. While he stands, the scene cage is hidden (the cage is
  in the art); for the chest-beat, the pace and the aggro he sets the
  scene cage down at his side; the escape still hauls the scene cage.
  Exactly one cage is visible at all times, asserted per state in
  `tests/test_boba.gd`.
- **Feet audit, measured in the rendered image**: fresh captures in
  all three stages (`docs/screenshots/boba-feet-stage1/2/3.png`) with
  the platform surface marked — Boba's sole bottom sits on row 250
  against the surface line at row 251: a 0 px gap in Stage 1, Stage 2
  and Stage 3. No code change was needed; the v0.6.2 normalisation
  holds in the actual render.
- **Softer graphics**: the stages now load a gently blurred copy of
  the factory backdrop (`factory_bg_soft.png`, gaussian radius
  0.9 px at source size, generated in tools/make_assets.py) with
  mipmaps on and linear filtering, so the scenery stops looking
  razor-cut. Characters, HUD, text, the start art and the story keep
  the original sharp art. `docs/screenshots/softness-before-after.png`
  shows the same Stage 1 crop both ways.

## 0.7.0 — 2026-11-26

Three playtest requests. No gameplay numbers changed: barrel intervals
and speeds, jump physics, layouts, ladders, Boba, the story, music and
SFX are exactly as in 0.6.2.

- **Static start screen**: the v0.2.0 animated start screen (cast row,
  per-letter bouncing title, ribbon, clouds, factory backdrop) is
  replaced by ONE piece of approved key art — "Art A", the poster
  picked from three generated options — filling the screen
  cover-fit (1920×1280 art, crop biased to the top so the BOBA KING
  lettering and Boba stay fully in frame; the full composition is kept
  losslessly in `assets/sprites/start_art.png`). Over the art only:
  the finer slim-gold PRESS ANY KEY with its smooth sine fade blink
  (bottom band, on a subtle dark pill, clear of every face), the high
  score, the ♪ music toggle (top-right, unchanged) and the v0.7.0
  footer. Any key still starts the story; M stays music-only.
- **Real jump poses**: Nugget's airborne picture used to be the
  standing pose sliding up. Two new single-pose generations in his
  approved design — jump rise (knees tucked, hammer raised, determined
  grin) and fall (legs trailing, arms out for balance) — are keyed
  like his other frames and switched purely by vertical speed in all
  three stages; landing restores walk/idle. No scale animation. New
  `tests/test_jump.gd` drives a real jump and samples the texture
  against velocity for the whole arc.
- **Cheeseburgers, not bananas**: the pickup in all three stages is a
  generated, flood-keyed cheeseburger sprite (glossy sesame bun,
  melted cheese, beef patty, lettuce, tomato — attempt 1 shipped, the
  stack was clean), at the same ~30 px size with the same bob, +50,
  pickup sound and sparkle; the HUD counter icon is the burger too.
  Counts unchanged (10 / 12 / 12). Internal identifiers (`bananas`,
  `sfx_banana`) are unchanged; the banana icon remains as conveyor
  cargo — the factory still ships bananas.

## 0.6.2 — 2026-11-26

Boba King fixed properly: the 0.6.1 anchoring pass measured the
code's own math and he STILL floated and pulsed on screen. No gameplay
numbers changed: state timings, the aggro trigger, barrel intervals
(base x 0.55, aimed, in aggro), escape speed, layouts, music and SFX
are exactly as in 0.6.1.

- **The chest-beat is real pose art now**: four separately generated
  single-pose frames (fists raised / right pound / left pound / roar —
  `assets/sprites/boba_beat_0..3.png`) replace the procedural
  scale-and-rock pounding of 0.6.0. `BOBA_BEAT_PROCEDURAL` is now
  **false**. The ~1.2 s beat flow and the `sfx_thump` on each pound
  are unchanged.
- **One ruler for every Boba frame**: `tools/make_assets.py`
  normalises ALL stage Boba textures (stand, run 0–3, beat 0–3) onto
  ONE canvas (2170×1847) under ONE uniform scale, with every frame's
  foot baseline on the same canvas row (1846 — variance 0 px) and the
  feet midpoint centred. Nothing is stretched; frames are only padded
  with transparency.
- **Zero size/ground drift in code** (all 3 stages): Boba's scale is
  set ONCE at build from the stand frame (in-game body height still
  193.75 px) and his y is planted once from the platform surface;
  afterwards the code only ever swaps textures. Removed: the beat's
  scale swell/squash, the idle breathing scale, the aggro centre-scale
  tremble (now a horizontal-only drawing-offset shake), and the
  separate per-frame display heights (stand 193.75 vs run 172).
- **Tested on the rendered picture**: `tests/test_boba.gd` asserts
  identical canvas size and foot-baseline row across all 9 Boba
  textures, and samples the sprite's rendered height and rendered
  feet (computed from the actual texture pixels) through idle
  stand/beat/pace, aggro and the escape run in Stage 1, plus Stage 2/3
  spot checks — worst drift 0.000 px, scale never changes. Full
  suite: 162 checks, all passing.

## 0.6.1 — 2026-11-26

Four playtest fixes. No gameplay numbers changed: barrel intervals
and speeds, Boba's state timings, ladder geometry, layouts, the music
track and the SFX set are all exactly as in 0.6.0.

- **Boba is stationed on his floor now**: his sprites were always
  baseline-aligned, but the animation code bobbed and squashed him
  around his centre — his feet floated up to ~4.5 px during the
  chest-beat and sank ~3 px while pacing. Every frame/scale change
  now re-anchors him from his feet (each texture's lowest solid row
  is measured once), so in idle, beat, pacing, aggro and the escape
  run his feet sit exactly on the platform surface. A test samples
  his feet across the whole idle cycle in all 3 stages: worst error
  0.00 px.
- **Climb animation freezes when you hang still**: the ladder climb
  cycle only advances while Nugget actually moves vertically; hang
  still and he freezes mid-pose on the current climb frame (was:
  frames kept alternating with no input). New regression test climbs
  a real ladder, lets go, and compares frames.
- **Story intro glow-up**: headlines are set in Luckiest Guy (chunky
  display face, warm gold with a dark outline), captions in Fredoka
  inside cream comic-style caption boxes, panels pop in and wear a
  thin gold frame, and the ANY KEY prompt blinks in the display font.
  The Pacheki/Wajo hint panels use the same treatment. Story wording,
  art, typewriter and skip behaviour unchanged.
- **Music toggle**: press **M** anywhere (start screen, story,
  stages, even while paused) or click the ♪ button on the start
  screen / in the pause overlay. A brief "MUSIC ON/OFF" toast
  confirms the M key. Music runs on its own audio bus, so sound
  effects are never affected, and the choice is saved between
  sessions (default: on).

## 0.6.0 — 2026-11-26

The Boba boss pass: Boba King stops being a statue in all 3 stages.
Base barrel numbers are unchanged (2.8 s/95, 2.4 s/110, 2.2 s/120);
everything below is a behaviour STATE on top of them.

- **Idle life**: Boba alternates standing threat pose -> chest-beat
  (~1.2 s) -> pacing ~85 px left along his platform and back on a new
  4-frame knuckle-run cycle (generated sheet art), with timing
  variation. His drop shadow follows him.
- **Chest-beat is procedural**: a beat sheet could not be generated,
  so the pounding is scale/rock animation on the standing sprite
  (chest swells, body rocks, a soft synthesised thump — new
  sfx_thump — lands on each of the two pounds). Flagged in code as
  BOBA_BEAT_PROCEDURAL so nobody mistakes it for sheet art.
- **Aggro**: when Nugget's feet reach the second-from-top platform
  (Stage 1: y <= 370; Stages 2/3: y <= 314) Boba roars (existing
  sfx_roar), hard-beats his chest and the screen shakes. While
  Nugget stays up there the barrel interval is x0.55 of base
  (2.8 -> 1.54 s, 2.4 -> 1.32 s, 2.2 -> 1.21 s) and barrels are
  thrown toward Nugget's current side of Boba (they roll that way
  after landing, same physics). Retreat below the zone for > 3 s
  and he calms back to idle pacing; the roar plays on every trigger.
- **Escape replaces the float-up**: on stage clear Boba grabs
  Madhu's cage and RUNS right at 340 px/s on the run cycle, dust
  puffs at his heels, cage hauled along at his hand; the clear
  overlay appears ~1.5 s later. Overlay text updated ("RUNS for
  it"). Score banking unchanged; Stage 3's saw beat still loses to
  the clear without soft-locking (covered by tests/test_boba.gd).
- New tests/test_boba.gd (28 checks across all 3 stages): states,
  run frames, procedural flag, aggro trigger + exact intervals,
  aimed-barrel directions, calm-down, escape displacement of Boba
  and the cage, overlay timing, saw-beat/clear collision.

## 0.5.1 — 2026-11-25

Three fixes from the playtest of 0.5.0. No gameplay numbers change:

- **Idle pose, both feet grounded**: Nugget's standing pose was the old
  mid-run sprite (one foot in the air). A dedicated standing idle sprite
  was generated in the same v3 design (both feet flat on one baseline)
  and is now the idle texture in all 3 stages, the start screen and the
  story panel. No vertical pop when switching between idle and walk —
  both share the same foot baseline and 70.62 px height.
- **The last ladder actually climbs now** (three stacked causes):
  the climb velocity sign was inverted (holding Up pushed Nugget DOWN,
  so no ladder could be climbed with Up); Stage 1's top ladder dangled
  100 px above the L2 floor it serves (now extended 128 -> 228 px,
  floor-to-floor like every other ladder); and the grab logic let
  overlapping ladder zones steal climbs, eject Nugget at the wrong
  platform, and hover him at ladder tops while Up was held — the
  climbed ladder is now sticky, fresh grabs need solid footing, and
  standing at a ladder's top pressing Up skips to the ladder above.
  New regression test (tests/test_ladders.gd) audits every ladder's
  geometry and functionally climbs all 14 ladders in all 3 stages.
- **Monee +10% everywhere**: start screen 190 -> 209 px, story panel
  380 -> 418 px, the peek-and-scurry cameos in Stages 1–3 and the
  Stage 3 saw-beat Monee 88 -> 96.8 px — feet/baseline anchored in
  every spot, so he grows upward from his ground line.

## 0.5.0 — 2026-11-25

The polish pass, from the first playtest notes. No gameplay numbers
change (barrels, enemy cycles, layouts, pickups, saw beat, score banking
are all exactly as 0.4.0):

- **Nugget finally runs**: a real 5-frame walk cycle (new generated
  sprite sheet, sliced and cleaned with the PIL pipeline) plays while he
  moves on the ground, frame rate tied to his speed; idle pose standing,
  the same pose in the air, and alternating leg frames on ladders.
- **Nugget +7%** ("just a little bigger"): sprite 66 -> 70.62 px,
  collision 32x50 -> 34.24x53.5, feet planted exactly as before. The
  start screen (203 -> 217.21 px) and story panel (380 -> 406.6) grew by
  the same factor.
- **Richer scenes**: a far factory-skyline silhouette layer drifts
  behind the windows at its own slow rate (parallax against the clouds),
  soft drop shadows ground Nugget, Boba, Madhu's cage, the Sprockets,
  the Wrench Monkeys and the pulley lift, platforms get a riveted-metal
  finish with a warm highlight line, hanging lamps get glow halos, and
  a warm sunset colour grade washes over the world.
- **Real stereo music**: the synthesised MIDI-style loop is retired.
  The game now plays "Tropical Loop" by wipics (OpenGameArt, CC0) —
  a stereo 44.1 kHz track, looped in full — on the start screen and in
  every stage. The synthesised sound effects stay. Credit in NOTICE.


## 0.4.0 — 2026-11-25

- **Stage 3 — "The Foreman's Floor"** (Ground Floor finale, part 3 of 3):
  - New layout: 6 platforms in a tighter zigzag, 5 ladders, full ambient
    animation set retained.
  - Hardest Ground Floor barrel rhythm: every **2.2 s** at speed **120**
    (Stage 2: 2.4 s / 110).
  - **NEW ENEMY — the Wrench Monkeys** (new generated art): three of
    Boba's crew stationed on the upper floors. Each throws on a 3.5 s
    cycle (offset so they never sync): a gold glint telegraphs the throw
    for ~0.45 s, then one wrench arcs at Nugget's position at the moment
    of the throw. Wrenches hurt, can be jumped, hammer-smash for +50,
    and despawn on landing. The monkeys themselves hurt on contact and
    are not smashable.
  - **MONEE STORY BEAT:** first time Nugget reaches the top floor,
    Monee appears beside Boba's platform, panics ("!" / "EEK!"), drops
    his **saw**, and scurries off-screen. The saw stays as a pickup:
    "MONEE'S SAW — Evidence!", +250, and sets `Game.has_saw` for later
    stages. Optional — the stage clears with or without it.
  - Pickups: 12 bananas, 2 hammer pickups, 3 hearts.
- **Progression**: Stage 2 clear now flows into a Wajo hint panel
  ("Monee's been acting strange all week, little brother…") and then
  Stage 3; the run score banks through all three stages. Stage 3 clear
  returns to the start screen. The hint panel is now variant-driven
  (`Game.hint_variant`: 0 = Pacheki, 1 = Wajo).

## 0.3.1 — 2026-11-25

- Set main scene so the project runs from the Godot Project Manager / F5
  (`application/run/main_scene` = `res://scenes/start_screen.tscn`).
  Hotfix only — no gameplay, art or balance changes.

## 0.3.0 — 2026-11-25

- **Stage 2 — "The Conveyor Climb"** (Ground Floor, part 2 of 3):
  - New layout: 6 platforms, 5 ladders, same Sunset Banana Factory look
    and full Stage 1 ambient animation set.
  - Harder barrel rhythm: Boba rolls a barrel every **2.4 s** (Stage 1:
    2.8 s) at speed **110** (Stage 1: 95).
  - **NEW ENEMY — Sprocket the Squirrel** (new generated art): a cheeky
    squirrel factory-hand in an aviator cap with a tool belt. He patrols
    two upper platforms and drops a bolt every ~3 s — a shadow blooms on
    the platform below first (telegraph), the bolt bounces once, rolls a
    short way and fades. Bolts hurt on contact, can be jumped, and can be
    smashed with the hammer for +50. Sprocket himself is not smashable —
    touching him hurts, so dodge him too.
  - **Wajo's pulley lift is now RIDEABLE**: a real physics platform
    travelling between the right-low and right-high floors (with a pause
    at each end) — stand on it and ride, or take the ladders.
  - Pickups up: 12 bananas, 2 hammer pickups, 3 hearts.
- **Progression**: clearing Stage 1 now flows into a short Pacheki hint
  panel ("That gear was CUT! … mind the falling bolts, boy.") and then
  Stage 2, instead of looping back to the start screen. Clearing Stage 2
  shows the clear overlay and returns to the start screen.
- **Score carries over**: the Stage 1 total (score + banana bonus) is
  carried into Stage 2 via `Game.run_score`, so the HUD keeps counting
  up across both stages.

## 0.2.2 — 2026-11-24

- **Proportions fixed** (Playtest feedback on v0.2.1: Nugget was too big,
  and the Kong should be bigger):
  - **Nugget matched to his friends**: the v0.2.1 +15% is reverted —
    Stage 1 player back to the v0.2.0 size (sprite on-screen height
    75.9 → 66.0 px, collision 36.8×57.5 → 32×50, centres and interaction
    offsets restored), and on the start screen Nugget is now 203 px,
    about 0.93× his older sister Wajo's 218 px, so she is slightly
    taller. His new hood-up design is unchanged.
  - **Boba King is bigger, +25%**: start screen 318 → 397.5 px (shifted
    left so his wider frame clears Madhu's cage), Stage 1
    155 → 193.75 px with his feet staying on the top platform; the
    barrel spawn point shifted left so barrels emerge from his side.
- **Start screen fix**: PRESS ANY KEY (still finer slim gold with the
  smooth fade blink) moved to the clear centre band — the cast row no
  longer covers it while it fades. HIGH SCORE given the same top
  z-order.
- Gameplay, layout and difficulty otherwise unchanged.

## 0.2.1 — 2026-11-24

- **Nugget redesigned** to the approved v3 design: bright red hoodie
  with the hood UP framing his face, small golden gear emblem on his chest,
  chunky wooden mallet hammer with a golden gear emblem, plain teal
  backpack with a coiled rope (no patch), clean face with freckles and a
  determined grin — NO bandage, and NO banana anywhere on the character
  (bananas remain as collectible items in the game). New sprite generated
  in the house style and keyed with the existing PIL pipeline
  (`tools/make_assets.py`); it replaces Nugget on the start screen, in the
  story panels and in Stage 1.
- **Nugget is 15% bigger**: Stage 1 player sprite on-screen height
  66 → 75.9 px with the collision shape scaled to match
  (32×50 → 36.8×57.5) and interaction centre offsets adjusted; start
  screen Nugget 236 → 271.4 px. Gameplay, layout and difficulty unchanged.

## 0.2.0 — 2026-11-24

- Final character names (final): Pip → **Nugget** (hero), Bolt → **Madhu**
  (baby robot monkey), plus three new cast members with new generated art:
  **Wajo** (sister mechanic), **Monee** (rat foreman villain) and **Pacheki**
  (tortoise engineer).
- Start screen rebuilt to the approved v2 concept: huge fancy gold BOBA KING
  title with per-letter bounce-in and shine sweep, THE GOLDEN GEAR ribbon,
  all six characters as separate idle-animated sprites (Boba breathing,
  Madhu's cage swaying, Nugget bouncing, Wajo tapping, Monee peeking,
  Pacheki nodding). PRESS ANY KEY is now finer — slim elegant gold text with
  a smooth sine fade blink.
- Story intro expanded to 5 panels with the Monee sabotage plot: Monee saws
  the Golden Gear to steal and sell it → Madhu is framed over her toy cog →
  Boba cages Madhu → Pacheki spots the saw marks ("That gear was CUT!") →
  Nugget sets off, Wajo opens the lifts.
- Stage 1: same easy layout and barrel timing, maximum ambient animation —
  4 gears at different speeds + spinning valve wheel, two conveyor belts
  carrying crates and banana bunches, background pulley lift, swaying lamps
  and chains, rotating warning light, 4 steam vents, welding sparks, dust
  motes, drifting window clouds with a subtle sunset shift, background
  worker silhouettes, foreground pipe layer, rotating/spinning pickups,
  sparkling hammer, pulsing last heart, and a Monee cameo (he peeks from
  behind a crate and scurries off at stage start).

## 0.1.0 — 2026-11-24

- First vertical slice.
- Start screen: Sunset Banana Factory backdrop, glowing bouncing BOBA KING
  title, bulky mean Boba King, blinking PRESS ANY KEY, high score, original
  synthesised music loop.
- Animated story intro: 4 panels with Ken Burns pan/zoom, typewriter
  captions, stingers; skippable.
- Stage 1 (easy): Pip runs, jumps and climbs ladders; Boba rolls slow
  barrels from the top platform; bananas and floating score pop-ups; hammer
  power-up smashes barrels; 3 hearts; hurt flash/knockback; game over with
  retry; stage-clear sequence where Boba escapes upward with Bolt's cage.
- Polish: parallax-style backdrop, spinning gears, animated conveyor belt,
  steam particles, barrel-smash burst and screen shake, chunky outlined HUD.
- All SFX and music synthesised from scratch (tools/make_audio.py).
- All character art generated for this project (see NOTICE).
