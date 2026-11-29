# HANDOFF — Boba King v1.0.3 (QA-sweep fixes + god mode removed for public release)

## v1.0.3 (2026-11-28)

Workspace only (the parent agent deploys). Fixes both bugs from
the v1.0.2 QA sweep (docs/qa-report-v1.0.2.md); nothing else
changed.

- **QA BUG 1 — barrels sank through the ground corner when
  rolling out of the world** (S1/S4/S11). In `_update_barrels`
  (journey_stage.gd + stage1/2/3.gd copies) the support search
  window was ±4 px while the despawn margins are −40 / 1320, so
  a ground barrel lost support ~36 px early and free-fell
  diagonally (despawn measured (−25, 776) vs rest y=641). Fix:
  in the support loop, a platform flush with the world's edge
  (position.x ≤ 0 or right edge ≥ 1280 — in every stage only the
  ground, Rect2(0,664,1280,56)) extends its window by 36 px on
  that side, exactly to the despawn margin; the barrel keeps
  rolling at rest height and the existing despawn check frees it
  at floor level. Interior ledges unchanged. Proof:
  tests/qa/test_qa_barrel_traj.gd before → S4 despawn (−18, 767),
  S1 (−25, 776), RESULT FAIL; after → both despawn at y=641,
  max y 641, RESULT PASS. New suite regression test:
  tests/test_barrel_edge.gd.
- **QA BUG 2 — engine ERROR on the Stage 2 boss kill.**
  stage2.gd `_hit_sprocket_boss` armed a 0.22 s flash-restore
  tween whose lambda captures the boss sprite; the killing hit
  queue_free()s the sprite immediately, so the lambda fired with
  a freed capture ("Lambda capture at index 0 was freed"; the
  is_instance_valid guard inside can't run — captures are
  validated first). Fix: arm the restore tween only when
  `int(sk["hp"]) > 0` (boss survived). Identical latent pattern
  found and fixed in journey_stage.gd `damage_boss` (guard
  `_boss_hp > 0`) — it never fired there because
  `_boss_defeated()` keeps the sprite alive through its ~0.9 s
  fade and Boba's clear keeps the scene 2.8 s, but the killing
  hit no longer arms a sprite-capturing tween. Checked clean:
  stage3.gd `_hit_captain` (no flash tween at all) and stage1.gd
  (no boss hit-flash path). Proof:
  tests/qa/test_qa_s2_boss_death.gd — boss died at t=7.9 s with
  NO Lambda ERROR in the following 3 s (before: ERROR printed
  immediately after the death marker); death/clear/transition
  covered by the real suite.
- **Housekeeping:** QA probes moved tests/test_qa_* →
  tests/qa/ (incl. the two .tscn, whose script paths were
  updated); tools/test.sh's glob (tests/test_*.gd, non-recursive)
  now runs only the real suite. QA report stays at
  docs/qa-report-v1.0.2.md.
- Version 1.0.3 synced: project.godot, snap/snapcraft.yaml,
  start footer, CHANGELOG, README, HANDOFF, CHECKPOINT,
  docs/HOW_TO_PLAY.md.
- **God mode REMOVED for the public release (DONE).** The
  TEMP DEV FEATURE added in v1.0.1 (see the v1.0.1 section
  below, kept as history) has been removed completely: flag,
  F9/G toggle, `god_mode_toggled` signal and toast in
  game_state.gd; the `_hurt_player` skip, pit-fall rescue to
  `_last_safe_pos` (tracking + var removed) and the HUD
  "GOD MODE" tag in stage1/2/3.gd and journey_stage.gd.
  Pre-god-mode behaviour restored exactly (hit = −1 heart;
  pit = fixed spawn (110, 620) / per-stage `spawn` + −1 life).
  tests/test_god_mode.gd retired to _to_delete/;
  tests/test_barrel_edge.gd now keeps the player safe with a
  long `_invuln` instead of the flag. Verified: grep for
  god_mode over scripts/ + scenes/ + project.godot is empty;
  full suite passes.

## v1.0.2 (2026-11-28)

Playtest-driven build. Workspace only (the parent agent deploys).

- **Stage 11 bug — root cause**: `_update_barrels` in
  scripts/journey_stage.gd (and the parallel copies in
  stage1/2/3.gd). A falling barrel only landed when a physics
  frame STARTED with its centre inside a ~3 px window
  (`pos.y >= support - 1` while `support` required
  `pos.y <= top + 2`). Boss throws spawn ~100 px above the
  platform and fall 7–13 px/frame, stepping over the window on
  EVERY floor — the barrels fell through the world and were
  freed at y > 780. So Boba's double barrels and barrel rain
  (and Golu's mini-barrels in Stage 9) never existed long enough
  to be seen. Fix: swept landing in the fall branch — after
  integrating, crossing the rest height lands the barrel
  (`pos.y = support; vy = 0`). No spawner changes. Contact
  damage was audited and works (framework `_boss_contact_active`
  + per-boss resolution; Stage 11 uses the common rule).
  Proof: tests/test_stage11_boba_attacks.gd on the real scene +
  docs/screenshots/stage11-barrels.png.
- **Hammer throw**: implemented identically in
  journey_stage.gd, stage1.gd, stage2.gd, stage3.gd
  (`_throw_hammer` / `_update_hammer_fly` /
  `_hammer_fly_check_hits`, consts HAMMER_FLY_SPEED 660 /
  HAMMER_FLY_RANGE 320). Input: InputMap action `throw_hammer`
  registered in game_state.gd `_setup_input` (keys X + J,
  joypad X); left mouse click handled per-stage in
  `_unhandled_input` (GUI clicks on the ♪ button are consumed
  before they can reach it). Flight: horizontal spin in the
  facing direction (`_facing`, tracked wherever the hero sprite
  flips), range flip at 320 px, then homing `move_toward`
  Nugget's CURRENT centre; arrival < 24 px = caught (or, if the
  hammer timer expired mid-flight, the sprite is freed on
  arrival with no catch — `_hammer_time` alone gates re-throw).
  Damage mirrors each stage's contact rules via per-pass hit
  sets (instance ids + "boss"), reset at the range flip; the
  boss's own vulnerability windows / hit cooldowns still apply,
  and the Python's exposed-only window and the Mole's stun
  window therefore gate thrown hits exactly like contact hits.
  Contact smashing is gated by `_hammer_held()` (hammer time
  left AND no flight) at every former `_hammer_time > 0` contact
  site, so nothing can be smashed by touch while the hammer is
  away; held smashing is otherwise unchanged. Proof:
  tests/test_hammer_throw.gd + docs/screenshots/hammer-throw.png
  and hammer-return.png.
- God mode (F9/G, TEMP DEV FEATURE) untouched.

## v1.0.1 (2026-11-28)

Owner-requested polish after the first v1.0.0 playtest. Built in
the workspace only (the parent agent deploys). No gameplay changes.

- **Fonts**: Cinzel Decorative Bold (display) + Manrope (UI Bold /
  captions SemiBold), both OFL 1.1 in assets/fonts/ with licences.
  Manrope ships as STATIC instances cut from the upstream variable
  font with fontTools: the variable font's default instance is
  ExtraLight (wght 200) and Godot 4.3 did not apply the
  FontVariation weight override, so UI text first rendered
  hairline-thin — caught on the start-screen screenshot, fixed
  with the statics (variable master retired alongside the old
  fonts in _to_delete/v1.0.1-retired/). Game.display_font() = Cinzel (title, intro cards,
  boss names, ending headline, overlay headings via display_label);
  Game.chunky_label() now carries the Manrope UI style (HUD,
  prompts, pause body, story hints, footer, toasts);
  Game.caption_font() = Manrope captions. Luckiest Guy + Fredoka
  retired to _to_delete/v1.0.1-retired/ (NOTICE updated; the story
  comic pages keep their original Fredoka lettering — they are
  finished artwork).
- **Title**: assets/sprites/start_art_clean.png (textless edit of
  the poster; painted title + ribbon removed, area repainted as
  sky/dome/gears). start_screen.gd draws "BOBA KING" in-engine
  (GameTitle: two stacked Cinzel labels, bright gold clipped to the
  top ~52% over deep gold). Old start_art.png retired alongside.
- **HUD music button**: Game.make_music_button() added to the HUD
  of all 11 stages at (1050, 4) — left of the STAGE label — in
  stage1/2/3.gd _build_hud() and journey_stage.gd _build_hud().
  Same persisted setting/bus as M key and the start/pause buttons;
  works unpaused. tests/test_music.gd extended (steps 3–4) to
  click the Stage 1 HUD button both ways.
- **Music**: assets/audio/music_main.ogg is now "Joyful Jungle"
  by MintoDog (OpenGameArt, CC0, 140 BPM, 85.7 s stereo, author's
  OGG, looped in full). Old "Tropical Loop" archived at
  _to_delete/v1.0.1-retired/music_main-tropical-loop.ogg. NOTICE,
  README and snap/STORE_LISTING.md credits updated.
- **Logo**: Faisal chose the game logo (a grinning Boba head,
  gold crown, orange collar; supplied by the publisher, masters
  in ~/workspace/boba-king-logos/final/). Wired in:
  assets/icons/app_icon.png (1024) is project.godot's
  application/config/icon; snap/gui/icon.png and
  snap/gui/boba-king.png hold the 512 (182 kB, under the snap
  limit) matching Icon=boba-king in both .desktop files. NOTE:
  assets/icons/golden_gear.png was NOT retired to _to_delete —
  only its app-icon role ended; stages 1–3 load it as a
  decorative gear prop (_add_gear), so the file stays.
- **TEMP DEV FEATURE — REMOVED in the v1.0.3 public-release
  pass (see the v1.0.3 section at the top); this note is kept
  as history**: god mode (Faisal's glitch-hunting aid). F9 (or G)
  toggles `Game.god_mode` (scripts/game_state.gd, marked block;
  default OFF every launch, never persisted). Stage scripts check
  the flag in _hurt_player (no damage/knockback/death) and in the
  pit branch (rescue to `_last_safe_pos`, tracked every grounded
  frame, instead of the fixed spawn + lost life). HUD: a gold
  "GOD MODE" tag under the hearts in all 11 stages (via
  journey_stage.gd + stage1/2/3.gd _build_hud), driven by the
  Game.god_mode_toggled signal; toast on toggle via Game's toast
  layer. Removal = delete the marked blocks (search "TEMP DEV
  FEATURE") in game_state.gd, stage1/2/3.gd, journey_stage.gd and
  tests/test_god_mode.gd.

## v1.0.0 (2026-11-27)

The story was replaced wholesale (supersedes the Golden Gear /
saw plot everywhere): Madhu can't pay King Boba's ransom -> he
kidnaps her by helicopter to his mountain fortress -> Wajo tells
Nugget -> Stage 1 clash, Boba escapes BY HELICOPTER with Madhu ->
Stages 2-10 gang bosses -> Stage 11 final Boba fight frees Madhu.
Wajo supports with parachute supply drops throughout. Built in the
workspace only (the parent agent deploys).

- **Story**: scripts/story_intro.gd rewritten — two finished
  hand-lettered comic pages (assets/sprites/story_page1/2.png) used
  as-is, contain-fit, any key advances, Esc skips. The 5-panel
  slideshow and both hint panels are retired (hint files in
  _to_delete/v1.0.0-retired/); Game.has_saw and Game.hint_variant
  are deleted.
- **Stages 1-3** keep their engines; patched: intro cards, supply
  drops, stand-straight-on-rides, direct progression 1->2->3->4.
  S1's clear is the new helicopter sequence (_heli_start_escape /
  _update_heli / HeliDrawer in stage1.gd; Boba state "heli"). S2's
  clear is Sprocket-boss defeat (boss = _sprockets[2], HP 3, volley
  1.1 s in the boss zone); its reach-the-top clear is removed. S3's
  saw beat is deleted end-to-end; the Captain is _monkeys[3] (HP 3,
  2.2 s volleys), clear on his defeat; run_score now banks onward.
- **Stages 4-11** are thin configs over scripts/journey_stage.gd
  (class JourneyStage): player physics identical in feel to 1-3
  (sticky ladders, belt carry, climb freeze, jump poses,
  stand-straight), barrels, burgers, supply drops, and the BOSS
  FRAMEWORK (damage_boss / _boss_vulnerable / _boss_defeated, HP
  pips, hammer-only). Boss kinds: pincha, python, buggy, sparky,
  grease (patches make _on_grease slide), golu + boba (shared
  _boss_boba_like on Boba's normalised textures; Golu adds
  telegraph+charge, Boba adds aimed/double barrels + barrel rain),
  forklift (stun-gated vulnerability). S11 defeat runs
  _freedom_sequence (cage lowers/opens, MadhuFree + hearts), then
  scenes/ending.tscn.
- **Supplies**: scripts/supply_drop.gd (class SupplyDrop) — stages
  opt in with _supply_state/_supply_drops + one check_triggers call;
  content: pre-boss = hammer, mid = heart if hurt else burgers +150.
- **Tests**: tools/test.sh — story flow, supply, rides, journey
  wiring, driven boss fights (test_bosses.gd), plus updated
  test_boba (heli), test_stage3 (Captain, no-saw), test_scenes_load.

## v0.8.0 (2026-11-26)

Five playtest notes on v0.7.0: (1) conveyor belts must carry the
character standing on them; (2) story text smaller and fancier;
(3) Boba should be HOLDING Madhu's cage, angry, when he stands;
(4) Boba standing must be on the ground, not in the sky; (5) the
graphics are too sharp — soften them. Built in the workspace only
(the parent agent deploys). A first builder run died mid-flight; a
resume pass audited its work, verified the parts that were real,
finished the rest (this section, the version sync, the softness
proof) and re-ran everything.

- **Belts carry** (all 3 stages): each stage declares `BELTS`
  ([x0, x1, feet_y, speed]) matching its drawn belt strips;
  `_belt_speed_at(feet)` returns the carry only while Nugget is
  grounded on a belt, and the player update adds it to his velocity —
  walking adds on top, air/ladders unaffected, stops the frame he
  leaves the belt. Speeds: ground belts +55 px/s (the cargo speed),
  Stage 2 upper belt +42 px/s. `tests/test_conveyor.gd` measures real
  drift: 54.5 / 42.8 px/s, plain floor 0.00, walk-with 317 vs 315
  expected, walk-against −206 vs −205, no push airborne.
- **Story type**: captions 26 → 19 px in story_intro.gd and
  hint_panel.gd via the shared `Game.caption_settings(19)`; the
  caption font gained +1 px glyph spacing and line spacing is now
  ~30% of size (game_state.gd). Headlines unchanged (Luckiest Guy).
  All 5 story panels + both hint panels captured at 1280×720 with
  full captions — no overflow anywhere.
- **Boba holds the cage**: new generated stand pose (profile, angry,
  crown + orange vest, cage gripped in one fist, Madhu inside),
  normalised by `boba_normalize` onto the shared 2170×1847 canvas,
  foot row 1846, same as all 9 Boba textures (test_boba asserts the
  set). Stage code shows the scene cage in every state EXCEPT idle
  stand (beat/pace/aggro = cage set down beside him; escape = hauled)
  — exactly one cage visible at all times, asserted per state.
- **Feet audit**: `docs/screenshots/boba-feet-stage{1,2,3}.png` are
  rendered crops with the surface line marked; measured sole bottom
  row 250 vs surface line 251 → 0 px gap in all three stages. No fix
  was needed — v0.6.2's normalisation is correct in the render, not
  just in the sprite math (test_boba's rendered-feet error: 0.00 px).
- **Softness**: stages load `assets/backgrounds/factory_bg_soft.png`
  (gaussian radius 0.9 px at source size, tools/make_assets.py),
  mipmaps generated, `use_nearest_mipmap_filter=false` (linear).
  Story/hint/start keep the sharp original; no character or HUD art
  is blurred. Proof: `docs/screenshots/softness-before-after.png`
  (same Stage 1 crop, sharp vs soft, rendered both ways).

## v0.7.0 (2026-11-26)

Three requests on v0.6.2: (1) the jump is unconvincing;
(2) a STATIC start screen from generated key art — he picked "Art A"
(the poster) from the options shown; (3) cheeseburger pickups instead
of bananas. Plus the standing asks: an option to turn music off (the
♪ button stays on the new start screen) and PRESS ANY KEY blinking
(kept). Built in the workspace only (the parent agent deploys). No
gameplay numbers, Boba, ladder, layout, story, music or SFX changes.

- **Static start screen** (`scripts/start_screen.gd` rewritten):
  `assets/sprites/start_art.png` is the full 1920×1280 Art A webp
  converted losslessly (pipeline step in tools/make_assets.py; the raw
  webp also lives in ~/workspace/boba-king-assets-raw). Cover-fit in
  code: scale = max(1280/1920, 720/1280) = 2/3, position (0,-10) —
  the visible window is art rows 15–1095, so the title (starts ~row
  38) and Boba are fully in frame and the crop comes off the bottom.
  Over the art ONLY: PRESS ANY KEY (name "PressAnyKey", slim gold
  Fredoka 30, sine fade blink 0.30–1.0, bottom band y 640–694 on a
  50%-alpha dark pill — no faces there, just barrels), HIGH SCORE
  (name "HighScore", own pill), ♪ MusicButton top-right (1210,14),
  © footer + "v0.7.0" footer. Removed: Title letters, ribbon, cast
  row, gears, skyline, ground strip, sunset grade, ParallaxSkyline
  class. test_scenes_load.gd now asserts StartArt + cover-fit + blink
  label + HighScore + MusicButton and that the old nodes are gone;
  test_music.gd passes unchanged (it finds MusicButton by name).
- **Jump poses**: `assets/sprites/nugget_jump_rise.png` (1138×1805)
  and `nugget_jump_fall.png` (1272×1761), single-pose generations
  against the idle reference, plain chroma key like nugget.png. Wired
  identically in all 3 stage scripts: `_jump_rise_tex`/`_jump_fall_tex`
  loaded in _build_player; `_update_hero_anim` airborne branch picks
  rise when v.y < 0, fall when v.y >= 0 (was: idle texture). Same
  scale rule as every hero frame (70.62 / texture height), no scale
  animation; jump physics untouched. New tests/test_jump.gd: real
  jump in Stage 1, samples texture vs velocity across the arc (rise
  frames all rise tex, fall frames all fall tex, landing restores
  idle). Honest note: in the RISE generation the hood drapes behind
  Nugget's head (hair showing) while the fall pose and the idle have
  it up — visible on the docs/screenshots/jump-poses.png contact
  sheet; at 70 px mid-jump it reads fine, but it is a real difference.
- **Cheeseburgers**: `assets/icons/burger.png` (1333×1260) — one
  generated sprite, attempt 1 shipped (sesame bun, cheese drip, patty,
  lettuce, tomato all clean; no regeneration needed). Keyed with
  chroma_key_flood so the green lettuce survives. All 3 stages:
  pickup sprite in _build_pickups + HUD bicon in _build_hud now load
  burger.png; pickup scale formula unchanged (30 / tex height → ~30 px
  tall, ~32 px wide), bob/rotation, +50, sfx_banana and popups
  unchanged; counts unchanged (S1 10, S2 12, S3 12). NOT changed:
  the belt-cargo banana bunches (factory produce), internal names
  (`bananas`, `_banana_label`, `sfx_banana`), story/hint text (the
  factory is still the Sunset Banana Factory). User-visible text
  updated: README, HOW_TO_PLAY ("Cheeseburgers are +50", Stage 2
  count), STORE_LISTING. Tests assert burger textures + counts in
  all three stage tests, HUD icon in test_stage1.
- Proof: start-screen.png + stage1.png retaken (v0.6.2 start screen
  kept as start-screen-v0.6.2.png), new docs/screenshots/jump-poses.png
  (rise/fall contact sheet) and docs/screenshots/burger.png (burger
  large on slate). Version 0.7.0 synced everywhere.

## v0.6.2 (2026-11-26)

Playtest verdict on v0.6.1: Boba STILL not on the ground, and his size
shrinks/expands in the animation. Root causes: the procedural beat
animated by scaling, the stand (193.75) and run (172) frames used
different display heights, and the v0.6.1 test verified the anchor
math rather than the rendered picture. Built in the workspace only
(the parent agent deploys). ALL TESTS PASSED — 162 checks across 8
test files. No gameplay numbers, state timings/triggers, player,
ladder, layout, music or SFX changes; the beat's sfx_thump stays.

- **Real beat poses (all 3 stages)**: four single-pose generations
  (raised / pound R / pound L / roar), keyed and normalised like the
  rest of the cast — no mirroring, no fallback needed.
  `BOBA_BEAT_PROCEDURAL` is now false; `_boba_beat_pose` sequences
  raised → pound R (thump) → pound L (thump) → roar → stand over the
  same ~1.2 s.
- **Normalisation** (`tools/make_assets.py:boba_normalize`): every
  stage Boba texture (new `boba_stand.png`, `boba_run_0..3.png`,
  `boba_beat_0..3.png`) sits on one 2170×1847 canvas, foot baseline
  row 1846 for all (variance 0 px), feet midpoint centred, one
  uniform scale per family (stand = reference; run sheet factor
  1.7606 keeps its v0.6.0 display scale; beat poses calibrated by
  feet-to-crown distance). `boba_king.png` is untouched (start screen
  and story still use it). Proof: docs/screenshots/boba-frames.png
  (contact sheet, red line = the shared baseline).
- **Code**: `_boba_measure()` runs once at build (foot row via
  lowest-opaque-row scan; K = 193.75 / stand body height); scale and
  y are written once in `_build_boba` and never again; `_boba_set_frame`
  only swaps textures. Removed terms: beat scale swell/squash, idle
  breathing scale, aggro centre-scale tremble (now horizontal-only
  `offset.x` shake), pace/escape y-bobs, per-frame display heights.
  The escape cage haul keeps its old height on Boba's body via a
  measured canvas-centre→body-centre offset.
- **Rendered-picture tests**: test_boba.gd asserts identical canvas
  size + foot row across all 9 textures and samples the sprite's
  rendered height/feet from the texture pixels through idle
  stand/beat/pace, aggro and escape (Stage 1) + Stage 2/3 spot
  checks: worst drift 0.000 px, scale constant. test_stage1.gd's
  height check now measures the opaque body bbox × scale.
- Proof shots: docs/screenshots/boba-beat.png (pound pose in Stage 1,
  feet on the girder), boba-frames.png; stage1.png and
  start-screen.png retaken; v0.6.1 shots preserved as *-v0.6.1.png.
- Deploy note: new textures (boba_stand, boba_beat_0..3) need the
  usual Godot 4.7.2 re-import on the laptop.

## v0.6.1 (2026-11-26)

Four fixes from the v0.6.0 playtest. Built in the workspace only
(the parent agent deploys). ALL TESTS PASSED — 144 checks across 8
test files, including two new test files. No gameplay numbers, Boba
state timings, ladder geometry, layouts, music track or SFX changed.

- **Boba floor anchoring (all 3 stages, identical code)**: the
  sprites were never the problem — PIL audit: the solid foot row sits
  at 0.996–0.999 of texture height for the stand pose and all 4 run
  frames. The CODE was: `_boba_set_frame` parked the texture bottom
  at surface +1.5 (sunk ~+1.3 px); idle stand added sin(t*1.7)*4.0
  (feet swing −2.7…+5.3 px); the procedural beat squashed around the
  centre AND lifted −3*k (float up to ~−4.5 px); pacing added
  abs(sin)*2.0 (sink up to +3.3 px); the aggro tremble added sin*1.2
  plus a centre scale (~±2.7 px). Fix: `_foot_frac()` measures each
  texture's lowest solid row once (cached), `_boba_anchor()` plants
  Boba's y from his feet after every frame/scale change, and the
  vertical bob terms were removed (breathing/tremble now grow upward
  from planted feet). tests/test_boba.gd samples `_boba_feet_y()`
  through 400 driven idle frames (stand/beat/pace all visited) plus
  aggro and Stage 2/3 spot checks: worst error 0.00 px everywhere.
  Proof shot: docs/screenshots/boba-floor.png (crop of Stage 1).
- **Climb freeze (all 3 stages)**: new `_climb_phase` advances only
  while |velocity.y| > 1 on a ladder; hanging still freezes on the
  current climb frame (frames 1/3), and the ground cycle never plays
  while hanging. tests/test_climb_freeze.gd plays it for real:
  climbs Stage 1's ladder 1, releases input for 40 frames (texture
  and phase identical), climbs again (frames alternate, phase
  advances).
- **Story glow-up**: fonts fetched from Google Fonts into
  assets/fonts/ — Luckiest Guy (display; canonical file from
  github.com/google/fonts `apache/luckiestguy/LuckiestGuy-Regular.ttf`,
  Apache License 2.0, © Astigmatic; the google/fonts `ofl/` path 404s,
  the font lives under `apache/`) and Fredoka variable font
  (github.com/google/fonts `ofl/fredoka/Fredoka[wdth,wght].ttf`,
  SIL OFL 1.1, © The Fredoka Project Authors), used via FontVariation
  at wght 560. Credited in NOTICE with licence files alongside the
  TTFs. Headlines: display font, warm gold fill Color(1.0,0.82,0.28),
  dark outline + shadow. Captions: Fredoka 26, dark ink, inside a
  cream comic box (StyleBoxFlat, 4 px dark border, radius 18). Gold
  frame border around the art, pop-in (BACK-out scale 0.94→1.0 +
  fade) before the Ken Burns drift, blinking display-font ANY KEY
  prompt; typewriter/skip/wording/art unchanged. Panel 1's
  "heh heh..." moved up (442) so the chunkier font stays inside the
  frame. Hint panels (Pacheki/Wajo) got the same treatment. All 5
  panels screenshot-checked at 1280×720 — no overflow.
- **Music toggle**: new "Music" bus in default_bus_layout.tres
  (project.godot `[audio]` points at it); Game.play_music routes to
  it, SFX stays on Master. Game autoload owns the setting:
  `music_enabled` (default ON) persisted in the save file's
  "settings" section — submit_score now shares one load-then-save
  writer so score and setting can't wipe each other. M is caught in
  Game._input (works during pause; marked handled so M never acts as
  "any key") and shows a fading MUSIC ON/OFF toast. ♪ button
  (Game.make_music_button, slash + grey when off, follows the
  music_toggled signal) sits on the start screen (top-right) and in
  every stage's PAUSED overlay. tests/test_music.gd asserts bus
  routing, mute isolation (Master untouched), persistence, the M
  handler and the button's states; it leaves music ON.
- **Screenshots**: start-screen.png retaken (v0.6.0 copy preserved
  as start-screen-v0.6.0.png); story-panel.png retaken in the new
  style (old style preserved as story-panel-old.png and
  story-panel-v0.6.0.png); NEW story-panel-new.png (panel 3) and
  boba-floor.png. NOTE for the laptop deploy: assets/fonts/*.ttf are
  new — the Godot 4.7.2 re-import step in the deploy recipe covers
  them; default_bus_layout.tres is new too.

## v0.6.0 (2026-11-26)

Boba King has a behaviour state machine now, identical in all 3 stage
scripts (only BASE_BARREL_INTERVAL and AGGRO_Y differ). Built in the
workspace only (the parent agent deploys). ALL TESTS PASSED, including
the new tests/test_boba.gd (28 checks).

- **Art**: the RUN cycle is real sheet art — a generated 4-pose
  knuckle-gallop sheet, extracted by connected components in
  tools/make_assets.py:boba_run_frames() into
  assets/sprites/boba_run_0..3.png, verified on a composite (poses
  genuinely differ, clean keying). The CHEST-BEAT sheet could not be
  generated (the image tool refused the request), so the beat is
  PROCEDURAL per the brief's fallback: BOBA_BEAT_PROCEDURAL = true
  in every stage; two pounds per 1.2 s beat are scale-swell + rock
  on the standing sprite, with a new synthesised sfx_thump
  (tools/make_audio.py) on each pound.
- **Idle**: stand (old breathing bob, 1.5–2.5 s, varied) -> beat
  (1.2 s) -> pace 85 px left at 52 px/s on the run frames (0.17 s
  per frame) and back to his home x 1005. Shadow follows.
- **Aggro trigger (one rule, all stages)**: player feet y at/above
  the second-from-top platform surface — AGGRO_Y 370 (Stage 1, L3
  at y 368) / 314 (Stages 2–3, P4 at y 312). On trigger: roar +
  ROAR! popup + hard beat + shake 0.3, barrel_timer.wait_time =
  base x 0.55 and restarted (1.54 / 1.32 / 1.21 s). Barrels spawn
  on Nugget's side of Boba (x = boba.x + 92*dir) with a per-barrel
  "dir" the roller now honours (despawn also at x > 1320). Documented
  choice: roar on EVERY trigger; calm-down needs > 3 s continuously
  below the zone, then interval and state restore.
- **Escape**: _stage_clear now calls _boba_start_escape() (timer
  stopped, state "escape"); _update_boba runs him right at
  340 px/s (run frames at 0.11 s), cage lerps to his hand offset
  (+112, +34), dust puffs every 0.13 s, both hide at x > 1450
  (state "gone"). The overlay is shown by _show_clear_overlay()
  after _overlay_delay = 1.5 s ticked down inside _update_boba.
  Old float-up tween removed from all 3 stages; overlay copy now
  says he RUNS for it.
- Proof: docs/screenshots/boba-clip.webm (13 s scripted Stage 1:
  idle stand/beat/pace, aggro with aimed barrels, escape, overlay),
  boba-chestbeat.png (mid-beat), boba-escape.png (mid-run with
  cage). start-screen.png/stage1.png retaken at v0.6.0; v0.5.1
  shots preserved as *-v0.5.1.png.
- Not human-playtested yet: aggro fairness (1.21 s aimed barrels in
  Stage 3 is spicy) and beat readability are a playtest verdict.

## v0.5.1 (2026-11-25)

Three fixes from the playtest of v0.5.0, built in the workspace
only (the parent agent deploys). ALL TESTS PASSED, including the new
tests/test_ladders.gd (28 checks: geometric audit + a real held-Up
climb of every ladder in every stage).

- **Idle pose**: new generated sprite `assets/sprites/nugget_idle.png`
  (same v3 design, both feet flat; none of the 5 walk frames has both
  feet down, so a derived frame was not possible). It is `_idle_tex`
  in all 3 stage players and replaces nugget.png on the start screen
  and story panel 5. Sizes unchanged (70.62 px in-stage, 217.21 start,
  406.6 story); the trimmed sprite's bottom row is the shoe soles, the
  same baseline convention as the walk frames, so there is no pop.
- **Ladders**: root causes found by probe + audit — (1) climb velocity
  sign inverted in all 3 stages (`get_axis("move_up","move_down")`
  returns -1 for Up; the code multiplied by -170, pushing Nugget
  down); (2) Stage 1's top ladder was Rect2(88, 240, 44, 128),
  bottoming at y 368 while the floor below is L2 at y 468 — now
  height 228, floor-to-floor; (3) grab-logic flaws the functional
  test exposed: first-match zone search let Stage 3's stacked ladders
  steal each other's climbs, and holding Up at a ladder top looped
  exit/re-grab so Nugget hovered 2 px above the platform forever.
  The ladder block (identical in all 3 stages) now keeps the climbed
  ladder sticky (`_climb_ladder`), requires solid footing for a fresh
  grab, and skips a ladder when Nugget stands at its top pressing Up
  or its bottom pressing Down. Nothing else in the player code moved.
- **Monee +10%**: start 190 -> 209, story 380 -> 418 (centre raised
  300 -> 281 to anchor his feet at y 490), cameos in Stages 1–3 and
  the saw-beat Monee 88 -> 96.8 (centres raised so feet stay at
  y 662 / on the top platform). Tests assert 96.8 and 209 exactly.

## v0.5.0 (2026-11-25)

The polish pass from the first playtest, built in the workspace
only (the parent agent deploys). NO gameplay numbers changed — barrels
(2.8/95, 2.4/110, 2.2/120), enemy cycles, layouts, pickups, saw beat and
score banking are byte-identical in behaviour to v0.4.0. ALL TESTS
PASSED (updated size assertions, new walk-frame and music checks).

- **Walk animation**: generated 6-figure sheet; the figures overlap, so
  frames were extracted per-figure by connected components on hard
  alpha with hand-tuned crops/dividers (see tools/make_assets.py
  `walk_frames()`). The 6th figure is clipped by the sheet's right edge,
  so FIVE frames ship (`assets/sprites/nugget_walk_0..4.png`, one
  530x742 canvas, baseline-aligned). Legs genuinely differ per frame
  (wide stride / tucked passing / front-down stride / high back-leg /
  stride variant). One retry in a flat vector style was rejected (wrong
  style, near-identical legs). Player code swaps textures: run cycle
  speed-tied on ground, idle standing/air, frames 1/3 alternate on
  ladders. Verified in-game (docs/screenshots/stage1-walk-1..3.png and
  stage1-walk-clip.webm, a 7.3 s scripted demo recording).
- **Size +7% exactly**: sprite 66 -> 70.62, collision 32x50 ->
  34.24x53.5, offsets scaled (shape -26.75, sprite -36.38), feet
  unchanged. Start screen 203 -> 217.21; story panel 380 -> 406.6.
- **Graphics**: ParallaxSkyline inner class (all stages + start screen)
  drifting at 3 px/s behind the windows; soft shadows
  (assets/icons/shadow.png) under Nugget (support-aware, lift-aware in
  Stage 2), Boba, cage, Sprockets, Wrench Monkeys and the lift;
  PlatformDrawer rivets + highlight; SwingProp lamp halos; warm grade
  ColorRect (1.0, 0.60, 0.22, 0.07) over the world in stages and start
  screen.
- **Music**: "Tropical Loop" by wipics, OpenGameArt node/100222, CC0.
  WAV (stereo 44.1 kHz, 17.83 s) converted to assets/audio/music_main.ogg
  (Vorbis q5, stereo verified with ffprobe); play_music loops it in
  full. All four call sites switched from music_start; the old file
  stays in the repo unused. SFX unchanged. Credit in NOTICE + README.

---

# HANDOFF — Boba King v0.4.0 (Stage 3 — The Foreman's Floor)

## v0.4.0 (2026-11-25)

Stage 3 built to the approved merged plan, in the workspace only (the
parent agent deploys to the laptop). Stages 1–2 gameplay, sizes
and art are UNCHANGED except the progression exits: Stage 2's clear now
banks the run score and routes to the Wajo hint panel, and Stage 1's
clear explicitly sets `Game.hint_variant = 0`. ALL TESTS PASSED
(scenes_load incl. stage3, stage1, stage2, and new test_stage3 with 17
checks, incl. an end-to-end saw pickup that sets `Game.has_saw`).

- **Stage 3 — "The Foreman's Floor"** (`scenes/stage3.tscn` +
  `scripts/stage3.gd`, built from the Stage 2 systems): 6 platforms in
  a tighter zigzag / 5 ladders, barrels every **2.2 s** at speed
  **120**, Boba +25% at the top, 12 bananas, 2 hammers, full ambient set.
- **Wrench Monkeys** (NEW generated art, green-screen keyed with the
  project PIL pipeline — verified clean on a magenta composite and
  in-game; `assets/sprites/wrench_monkey.png`): 3 stationary monkeys
  (P2 x300, P3 x950, P4 x320), 3.5 s throw cycle with offset timers
  (1.4 / 2.5 / 3.4 s), ~0.45 s gold-glint + flash telegraph, then one
  wrench lobbed in a parabola (gravity 900, flight time solved from
  the horizontal distance to Nugget's position at throw time).
  Wrenches hurt, jumpable, hammer-smash +50, despawn on landing.
  Monkey contact hurts; monkeys are NOT smashable (crew logic).
  Wrench + saw icons drawn in PIL (`assets/icons/wrench.png`,
  `assets/icons/saw.png`).
- **Monee saw beat** (`trigger_saw_beat()`): fires once when Nugget
  first reaches the top floor (or on demand). Monee appears at x 860
  beside Boba's platform, "!" pop, panic shake, "EEK!", drops the saw
  (tweened fall with bounce onto the top platform), flees right and
  fades. Saw pickup: floating "MONEE'S SAW — Evidence!", +250, sets
  `Game.has_saw = true` (new persistent flag on the Game autoload).
  The beat never blocks the clear; the saw is optional.
- **Wajo hint panel**: `scripts/hint_panel.gd` is now variant-driven
  via `Game.hint_variant` (0 = Pacheki → Stage 2, 1 = Wajo → Stage 3,
  caption exactly as briefed). Screenshot target `wajo` added.
- Version 0.4.0 synced (project.godot, snapcraft.yaml, start-screen
  footer, CHANGELOG, README, HOW_TO_PLAY, STORE_LISTING, NOTICE).
  Start screen retaken (footer v0.4.0); v0.3.1 capture preserved as
  `start-screen-v0.3.1.png`. New screenshots: `stage3.png`,
  `stage3-wajo.png`. Stage 3 has NOT been human-playtested yet.

## v0.3.1 hotfix (2026-11-25)

The Godot 4.7.2 Project Manager on the laptop hit "Project has no
main scene defined" on launch. `project.godot` now explicitly carries
`run/main_scene="res://scenes/start_screen.tscn"` under `[application]`
(verified headless: running the project with NO scene argument boots
the start screen). Version bumped to 0.3.1 everywhere; start screen
retaken (footer v0.3.1), v0.3.0 capture preserved as
`start-screen-v0.3.0.png`. No gameplay/art changes. ALL TESTS PASSED.

## Status: BUILT AND VERIFIED IN THIS VM (Godot 4.3 portable, Xvfb screenshots)

Scope delivered (merged plan approved 2026-11-25): Stage 2 built, new
Sprocket enemy + art, rideable pulley lift, Pacheki hint panel,
Stage 1 → Stage 2 progression, score carry-over. Stage 1 gameplay,
sizes and art are UNCHANGED from v0.2.2 (only its clear flow now goes
to the hint panel). No git init/commit/push, no credentials, no sudo,
nothing deleted (v0.2.2 start screen preserved as
`start-screen-v0.2.2.png`).

## What changed in v0.3.0

- **Stage 2 — "The Conveyor Climb"** (`scenes/stage2.tscn` +
  `scripts/stage2.gd`, built from the Stage 1 systems):
  - Layout: 6 platforms / 5 ladders in a zigzag climb; full Stage 1
    ambient animation set retained (gears, 2 conveyors with cargo,
    swaying lamps/chains, steam, sparks, dust, worker silhouettes,
    foreground pipes, Monee cameo).
  - Boba at +25% (193.75 px) beside Madhu's cage on the top floor;
    barrels every **2.4 s** at speed **110** (Stage 1: 2.8 s / 95).
  - **Sprocket the Squirrel** (NEW generated art, green-screen keyed
    with the project PIL pipeline — clean edges, fur intact; sprite
    `assets/sprites/sprocket.png`): two Sprockets patrol the two upper
    platforms (P4 x 480–640, P3 x 760–920, speed 72). Every ~3 s each
    drops a bolt: a shadow telegraph blooms on the platform below for
    0.45 s, the bolt falls, bounces once, rolls briefly, then fades
    (gone by ~5 s). Bolts hurt on contact, can be jumped, and smash
    with the hammer for +50. Design choice (noted per brief): Sprocket
    patrols platforms the player must cross, so touching Sprocket
    hurts like a normal enemy; he is NOT hammer-smashable (named crew
    member, like Boba).
  - **Rideable pulley lift**: `PulleyLift` is an AnimatableBody2D
    (92×12 plank, x 800) travelling LIFT_BOTTOM_Y 576 ↔ LIFT_TOP_Y 400
    at 60 px/s with a 0.9 s pause at each end; the player's floor snap
    is 12 px so the lift carries him down as well as up. It links the
    right-low floor (P1 level) to the right-high floor (P3 level);
    ladders remain as the alternative route.
  - Pickups: 12 bananas, 2 hammer pickups; HUD shows "STAGE 2".
- **Progression**: start → story → Stage 1 → (clear) **Pacheki hint
  panel** (`scenes/hint_panel.tscn`: Pacheki + the sawn Golden Gear,
  typewriter caption "That gear was CUT, boy — saw marks, plain as
  day! And watch Sprocket up there on the high platforms — mind the
  falling bolts, boy.", any key continues, auto-advance 11 s) →
  Stage 2 → (clear) overlay "Boba escapes with Madhu! Stage 3 coming
  soon" → start screen.
- **Score persistence**: `Game.run_score` (new autoload var) — Stage 1
  clear banks score + banana bonus into it; Stage 2 starts from it, so
  the run total keeps counting up; Stage 2 clear submits the combined
  total as the high score and resets it. Game over in either stage
  resets it (retry keeps the banked score in Stage 2).
- **Tests**: new `tests/test_stage2.gd` (12 checks: BARREL_SPEED 110,
  timer 2.4 s, both Sprockets present, lift is AnimatableBody2D and
  measurably travels, 12 bananas, 2 hammers, drop_bolt() spawns a
  bolt, clear handler exists) + scenes-load test extended to the two
  new scenes. **ALL TESTS PASSED** (scenes_load, stage1, stage2).
- **Screenshots**: `docs/screenshots/stage2.png` (both Sprockets, a
  dropped bolt and the lift visible), `docs/screenshots/stage2-hint.png`,
  start screen retaken (footer v0.3.0); stage1.png untouched.
- **Version 0.3.0** synced: project.godot, snap/snapcraft.yaml, start
  screen footer, CHANGELOG, README, HOW_TO_PLAY, STORE_LISTING,
  NOTICE (Sprocket art credit).
- Still NOT done: binary export (needs export templates — laptop/CI),
  human playtest, snap name check. Stage 2 is not human-playtested;
  ladder/lift feel and bolt fairness are the first playtest notes.

---

# Previous — v0.2.2 (proportion fix, Stage 1 only)

## Status: BUILT AND VERIFIED IN THIS VM (Godot 4.3 portable, Xvfb screenshots)

Scope delivered (approved change only): cast proportions fixed + the
PRESS ANY KEY overlap fixed. NO other changes, no new stages, no git
init/commit/push, no credentials, no sudo, nothing deleted (v0.2.1
screenshots preserved as `*-v0.2.1.png` copies).

## What changed in v0.2.2

Playtest feedback on v0.2.1: "he is too big now, match him with his
friends and make the kong bigger."

- **Nugget matched to his friends** (hood-up design kept):
  - Stage 1: the v0.2.1 +15% is fully reverted — sprite on-screen
    height 75.9 → **66.0 px**, collision 36.8×57.5 → **32×50**, centres
    restored (collision offset −25, sprite centre −34) and the four
    interaction centre offsets in stage1.gd restored −29 → −24.
    Test assertions updated to match (they now assert the restored
    size, plus a new Boba assertion — ALL TESTS PASSED).
  - Start screen: Nugget 271.4 → **203 px** = 0.93 × Wajo's 218 px, so
    his older sister is slightly taller; feet stay on the cast ground
    line (CAST_GROUND, via `_add_cast`).
- **Boba King +25%**:
  - Start screen: 318 → **397.5 px** tall (283 px wide), centre shifted
    left x 1004 → 950 so his right edge (~1091) clears Madhu's cage
    (starts x ~1107); feet stay on the ground line.
  - Stage 1: 155 → **193.75 px** tall (138 px wide, x 936..1074 —
    clear of the cage at x 1132+ and of the stage-clear trigger at
    CLEAR_X 1085). Boba has no collision shape (visual only, nothing
    to scale). His centre was raised (offset −76 → −95.4) so the
    sprite bottom stays at y 241.5, feet ON the top platform (240).
    Barrel spawn shifted x 950 → 915 so barrels emerge just left of
    his bigger frame instead of from behind his legs; they still roll
    correctly (visible mid-roll in the new stage capture). Engine test
    measured his displayed height at 197.6 px at capture time (193.75
    base × the +2% breathing pulse); a pixel cross-check of the vest
    in the old/new stage captures grew 103 → 126 px (+22%, within
    bob/breathing phase noise of +25%).
- **PRESS ANY KEY overlap FIXED** (the known quirk from v0.2.0/0.2.1):
  the label moved from (520, 616) to the clear centre band at
  (460, 398), size 330×44, z_index 5 — no cast sprite reaches that
  area, and the full text is readable in the new capture (taken near
  the blink's high-alpha moment). Still finer slim gold with the same
  smooth sine fade blink (0.30→1.0). HIGH SCORE got z_index 5 too;
  its position was already clear.
- **Version 0.2.2** synced: project.godot, snap/snapcraft.yaml, start
  screen footer, CHANGELOG (new entry), README, HOW_TO_PLAY,
  STORE_LISTING.
- Fresh real Xvfb screenshots: `docs/screenshots/start-screen.png`,
  `stage1.png` (v0.2.1 captures preserved as `*-v0.2.1.png`).
  Visual check: Boba clearly the biggest on both screens, Wajo
  slightly taller than Nugget, Nugget clearly smaller than v0.2.1,
  Boba sits naturally on the top platform, PRESS ANY KEY fully
  readable.
- NOT done: binary export (no export templates in this VM, as before).
  NOT human-playtested.

---

# Previous version — v0.2.1 (Nugget redesign + 15% size, Stage 1 only)

Scope delivered (approved change only): Nugget's new design applied +
player scaled exactly +15%. NO other changes, no new stages, no git
init/commit/push, no credentials, no sudo, nothing deleted (the replaced
v0.2.0 Nugget sprite was copied to `_to_delete/nugget-v0.2.0.png`).

## What changed in v0.2.1

- **New Nugget sprite** (approved v3 design): generated in the house
  style on green screen (`nugget-hero-v3-character` in
  `~/workspace/boba-king-assets-raw/`) and keyed with the existing PIL
  pipeline (`tools/make_assets.py`, new final step supersedes the old
  pip-character keying). Design: bright red hoodie with the HOOD UP, small
  golden gear emblem on the chest, chunky wooden mallet with golden gear
  emblem, PLAIN teal backpack with coiled rope, clean freckled face with a
  determined grin — NO bandage, NO banana on the character (bananas remain
  as in-game collectibles). Keying verified: 42% transparent, ZERO leftover
  opaque green pixels, teal backpack fully intact (its green channel is
  close to its blue, so the colour key never triggers on it), edges clean
  on a magenta composite check. The sprite replaces Nugget everywhere the
  file is used: Stage 1 player, start-screen cast, story panel 5.
  Honest note: the generated sprite's eyes are blue (the v3 sheet's are
  brown) and the pose is the running three-quarter view — it is a close
  match to the approved design, not pixel-identical to the painted sheet.
- **+15% size, exactly**: Stage 1 sprite on-screen height 66.0 → 75.9 px;
  collision shape 32×50 → 36.8×57.5, re-centred on the same feet point
  (shape offset −25 → −28.75, sprite centre −34 → −38.9); the four
  interaction centre offsets in stage1.gd moved −24 → −29 to match the
  taller body. Start-screen Nugget 236 → 271.4 px (feet stay on the
  ground line via `_add_cast`). NO layout/position changes were needed:
  the taller player (57.5 px collision) still fits every ladder (44 px
  wide zones vs 36.8 px body), platform spacing (~98 px) and the
  feet-origin stage-clear trigger, which is unchanged.
- **Proof**: `tests/test_stage1.gd` now asserts the +15% (collision
  36.8×57.5, displayed sprite height 75.9) — ALL TESTS PASSED. Fresh Xvfb
  screenshots: `docs/screenshots/stage1.png` and `start-screen.png`
  (v0.2.0 captures preserved as `*-v0.2.0.png`). In the new stage capture
  Nugget's hood top sits at y=588 with feet on the ground line y=664 —
  76 px ≈ the 75.9 target; in the v0.2.0 capture the figure top was
  664−66 = y≈598. (One process catch: the first capture run still showed
  the OLD art because Godot's import cache was stale; a headless editor
  import refreshed it — source MD5 verified — and the captures were
  re-taken. The final screenshots show the new hood-up design.)
- **Version 0.2.1** synced: project.godot, snap/snapcraft.yaml, start
  screen footer, CHANGELOG (new entry), README, HOW_TO_PLAY,
  STORE_LISTING.
- NOT done: binary export (no export templates in this VM, as before).
  NOT human-playtested. Known pre-existing quirk (not changed, out of
  scope): on the start screen the cast row overlaps the lower part of the
  PRESS ANY KEY label while it fades — same as v0.2.0.

---

# Previous version — v0.2.0 (graphics + cast upgrade, Stage 1 only)

Scope delivered (approved upgrade only): new cast art + renames, rebuilt start
screen, expanded story, max-animation Stage 1. NO new stages, no git
init/commit/push, no credentials, no sudo, nothing deleted (old-named sprite
duplicates were moved to `_to_delete/`, see below).

## Final cast (final names, used everywhere in code/captions/docs)

- **Boba King** — bulky mean gorilla boss (art unchanged from v0.1.0)
- **Nugget** — the hero, kid in red hoodie with hammer (was "Pip";
  sprite file renamed `pip.png` → `nugget.png`)
- **Madhu** — baby robot monkey in the cage (was "Bolt";
  `bolt_cage.png` → `madhu_cage.png`)
- **Wajo** — sister mechanic, teal cap, big wrench (NEW art, generated)
- **Monee** — sneaky rat foreman with a saw (NEW art, generated). His plot
  role: he SAWED the Golden Gear to steal and sell it, framing Madhu.
- **Pacheki** — wise tortoise engineer, glasses, headlamp, tool belt
  (NEW art, generated). He spots the saw marks: "That gear was CUT!"

## What changed in v0.2.0

- **New art** (`tools/make_assets.py`, extended): Wajo, Monee and Pacheki
  generated in the same style on green screen and keyed with PIL. Pacheki
  needed a new border flood-fill key (`chroma_key_flood`) because the plain
  colour key ate his bright-green shell — verified visually, shell intact.
  Raw files in `~/workspace/boba-king-assets-raw/` (wajo/monee/pacheki).
- **Start screen** (`scripts/start_screen.gd`, rewritten): per-letter gold
  BOBA KING title (letters bounce in staggered with TRANS_BOUNCE, then a
  gentle wave + shine sweep, crown on the B), THE GOLDEN GEAR ribbon
  (polygon ribbon + gold trim), all six cast members as separate sprites
  with idle animation — Boba breathing/bobbing, Madhu's cage swaying on its
  chain (pivot at top), Nugget bouncing, Wajo wrench-tap bob/tilt, Monee
  peeking in/out at the left edge behind a crate, Pacheki slow nod.
  **PRESS ANY KEY is FINER**: slim elegant gold (30 px, thin outline, soft
  glow shadow) with a **smooth sine fade blink** (alpha 0.30→1.0, no hard
  on/off) — a specific request. Music, high score, © Quiet Byte,
  version footer now v0.2.0.
- **Story intro** (`scripts/story_intro.gd`): 5 panels, the Monee sabotage
  plot — (1) Monee saws the Golden Gear at night ("SAW... SAW... SAW..."),
  (2) Madhu blamed over her toy cog, (3) Boba cages Madhu in a rage,
  (4) Pacheki spots the saw marks, (5) Nugget grabs his hammer, Wajo opens
  the lifts. Night tint on panel 1. Ken Burns, typewriter, stingers,
  Esc skips — all kept.
- **Stage 1** (`scripts/stage1.gd`): gameplay IDENTICAL to v0.1.0 (same
  platforms/ladders, barrels every 2.8 s at speed 95, same hammer/bananas/
  hearts/clear rule). Added ambient animation: 4 gears at different speeds
  + spinning valve wheel, second conveyor belt on L3, conveyor cargo
  (crates on the ground belt, banana bunches on L3), background pulley lift
  with crate, 3 swaying lamps + 2 swaying chains, rotating warning light,
  4 steam vents, welding sparks, dust motes (small/faint), 3 drifting
  flattened window clouds + subtle sunset colour shift, 2 background worker
  silhouettes walking the platforms, foreground pipe layer (left/right/
  bottom), rotating + bobbing bananas, sparkling pulsing hammer pickup,
  pulsing last heart, Boba idle/roar (kept), Madhu cage sway (kept), and a
  **Monee cameo**: he peeks from behind the ground-floor crate ("EEK!") and
  scurries off ~1.8 s after stage start. All ambient movers are cheap
  Node2D drawers/particles — fine on integrated graphics.
- **Version 0.2.0** synced: project.godot, snap/snapcraft.yaml, start
  screen footer, CHANGELOG (new entry), README, HOW_TO_PLAY,
  STORE_LISTING, snap + desktop comments (rescue Madhu).

## Tests (honest results)

- `tools/test.sh` (Godot 4.3 headless): **ALL TESTS PASSED**.
  - `test_scenes_load.gd` — extended: Title letters spell BOBA KING; all
    six cast nodes present on the start screen (Boba, Nugget, MadhuCage,
    Wajo, Monee, Pacheki).
  - `test_stage1.gd` — updated: player (Nugget), Monee cameo present at
    stage start, barrel spawner (1 barrel on demand), clear handler, Boba
    and MadhuCage nodes.
  - Harmless "resources still in use at exit" warnings from the harness,
    as in v0.1.0.
- Screenshots are REAL in-game captures (Xvfb, `scripts/screenshot_runner.gd`):
  `docs/screenshots/start-screen.png`, `story-panel.png`, `stage1.png`.
  The v0.1.0 captures are preserved alongside as `*-v0.1.0.png`.
  Screenshot review found and fixed: bubble-like clouds (flattened +
  faded), dust motes too big (scaled down), worker silhouettes floating
  above their platforms (feet now on the platform tops), title shine too
  strong (alpha lowered).
- NOT done: binary export (no export templates in this VM — same as
  v0.1.0; export on the laptop or in CI). NOT human-playtested.

## How the look differs from the v2 painted concept (honest notes)

- Same cast, same group-pose idea, same gold-title/ribbon concept and
  sunset factory palette. The in-game title is a rich font treatment
  (gold, heavy outline, bounce-in, shine sweep), NOT the concept's painted
  3D lettering with bananas/gears worked into the metal.
- Characters are the generated illustrations as single sprites with
  bob/scale/rotation idle motion — no frame-by-frame animation, no
  blinking or facial animation.
- The start-screen cast stands in a row on a stage strip; the concept's
  dense poster composition (overlapping poses, props everywhere) is
  simplified so each character reads clearly.
- Stage 1 platforms remain flat-shaded code-drawn girders; the busy
  animation layer sits on the same clean background illustration, which is
  flatter than the painted concept.

## Placeholders / known rough edges

- No placeholders were needed: all three new character generations
  succeeded first try and keyed cleanly (Pacheki via flood-fill key).
- PIL-drawn icons (gears especially) are still the roughest art in the
  game — the golden gear in story panel 1 reads a little sun-like; it is
  the same icon set as v0.1.0.
- Story panels are composed in-engine from character/prop art + captions,
  not separate paintings. Panel 2 still shows Madhu already caged.
- Nugget's sprite already holds a small hammer (power-up is a timed state).
- Old-named duplicate sprites (`pip.png`, `bolt_cage.png` + their .import
  files) were MOVED to `_to_delete/` (not deleted) — the game now loads
  `nugget.png` / `madhu_cage.png` only.
- `snap/snapcraft.yaml` remains a scaffold; snap build not run; snap name
  `boba-king` still not checked on snapcraft.io; project icon is still the
  golden-gear placeholder (icon approval required).

## Run it on the laptop

```bash
# copy this folder to the laptop as ~/GPTGaming/boba-king, then:
cd ~/GPTGaming/boba-king
~/.local/bin/godot --path .            # editor — press Play
~/.local/bin/godot --path . scenes/start_screen.tscn   # run directly
GODOT=~/.local/bin/godot bash tools/test.sh            # headless tests
```

## Next steps (NOT started, awaiting the maintainer)

1. Human playtest of Stage 1 v0.2.0; verdict on the new start screen/cast.
2. Snap name availability + icon approval.
3. Stages 2–11 per the approved plan.

## Ready to publish (2026-11-27)

- Commit identity: **Quiet Byte <quietbyte.2026+dev@gmail.com>**
- Repository: **quietbytehq/boba-king** (public) — first push is run by
  the maintainer from the laptop copy.
- Pre-publish scrub done: the owner's real name appears nowhere in the
  shipped tree (comments and docs rewritten to neutral wording; verified
  by grep, zero hits). No personal emails, local paths or other personal
  identifiers found; only the public QuietByte contacts remain.
- `.gitignore` is in place at the project root (Godot `.godot/`, `/build/`,
  `/dist/`, `_to_delete/`, Python caches, OS noise).
- Largest file in the tree is ~4 MB; nothing near GitHub's size limits.
