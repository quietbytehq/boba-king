# CHECKPOINT — Boba King

## 2026-11-28 — v1.0.3 QA-sweep fixes (built, workspace only)

- [x] QA BUG 1: barrels sank through the ground corner rolling
      out of the world (support window ±4 px vs despawn margin
      −40/1320). Edge-flush platforms (the ground) now support
      barrels out to the despawn margin in _update_barrels —
      journey_stage.gd + stage1/2/3.gd copies. Probe before:
      despawn (−18, 767) S4 / (−25, 776) S1; after: (−39, 641) /
      (−38, 641), max y 641, RESULT PASS
- [x] New suite regression test tests/test_barrel_edge.gd
- [x] QA BUG 2: Stage 2 boss kill printed "ERROR: Lambda
      capture at index 0 was freed" (hit-flash tween outlived
      the freed sprite). Restore tween now armed only on
      non-lethal hits in stage2.gd _hit_sprocket_boss; identical
      latent pattern fixed in journey_stage.gd damage_boss.
      stage3/stage1 checked clean. Probe re-run: boss died
      t=7.9 s, no ERROR after
- [x] Housekeeping: QA probes moved to tests/qa/ (.tscn script
      paths updated); test.sh runs only the real suite
- [x] God mode (F9/G, TEMP DEV FEATURE) REMOVED for the
      public release: flag/toggle/signal/toast out of
      game_state.gd; damage skip, pit rescue + _last_safe_pos
      and HUD tag out of stage1/2/3.gd + journey_stage.gd;
      pre-1.0.1 behaviour restored; tests/test_god_mode.gd
      retired to _to_delete/; test_barrel_edge.gd uses a long
      _invuln instead. Grep over scripts/ + scenes/ +
      project.godot: no god_mode left
- [x] Version 1.0.3 synced: project.godot, snapcraft.yaml,
      start footer, CHANGELOG, README, HANDOFF, CHECKPOINT,
      docs/HOW_TO_PLAY.md

## 2026-11-28 — v1.0.2 Stage 11 fix + hammer throw (built, workspace only)

- [x] BUG: Stage 11 Boba threw nothing — root cause was the
      ~3 px landing window in _update_barrels (journey_stage.gd
      + stages 1–3 copies): boss-thrown barrels tunnelled
      through every floor out of the world. Swept landing fix
      applied in all four copies
- [x] Verified on the REAL Stage 11 scene
      (tests/test_stage11_boba_attacks.gd): barrels thrown,
      LAND on the top platform, move toward the player, Boba
      CONTACT damage hurts, barrel rain fires at HP ≤ 2
- [x] FEATURE: Thor-style hammer throw in ALL stages (journey
      framework + stages 1–3): X / J / left click (InputMap
      "throw_hammer" in game_state.gd _setup_input, gamepad X),
      660 px/s spin flight, ~320 px range, homing return to
      Nugget's current position, catch + re-throw, one hit per
      pass per target, contact smashing OFF while in flight
      (_hammer_held gate), timer keeps ticking — expiry
      mid-flight = completes return, vanishes on arrival
- [x] tests/test_hammer_throw.gd: spawn/range/return/catch/
      re-throw, exactly 1 HP off S11 Boba on the outbound pass,
      S1 barrel smashed mid-flight (+100), S2 Sprocket and S3
      Captain each lose 1 HP to a throw
- [x] Screenshots: docs/screenshots/stage11-barrels.png,
      hammer-throw.png, hammer-return.png (visually checked)
- [x] God mode (F9/G) untouched; version 1.0.2 synced:
      project.godot, snapcraft.yaml, start footer, CHANGELOG,
      README, HANDOFF, CHECKPOINT, docs/HOW_TO_PLAY.md

## 2026-11-28 — v1.0.1 polish pass (built, workspace only)

- [x] Fonts: Cinzel Decorative (display) + Manrope (UI) bundled
      with OFL licences; Luckiest Guy/Fredoka retired to
      _to_delete/v1.0.1-retired/; NOTICE credits updated
- [x] Title: start_art_clean.png (textless poster edit) +
      in-engine two-tone gold "BOBA KING" (GameTitle), no ribbon;
      old start_art.png retired; test_scenes_load updated
- [x] ♪ HUD button in all 11 stages at (1050, 4), left of the
      STAGE label; test_music extended with Stage 1 HUD clicks
- [x] Music: "Joyful Jungle" by MintoDog (CC0) replaces
      "Tropical Loop" (archived in _to_delete/v1.0.1-retired/)
- [x] Logo: publisher-supplied Boba head wired as app icon
      (assets/icons/app_icon.png + project.godot) and snap icon
      (snap/gui/icon.png + boba-king.png, 512, 182 kB);
      golden_gear.png kept (it is stage scenery in Stages 1–3)
- [x] TEMP god mode (F9/G, default off, HUD tag + toast, pit
      rescue; tests/test_god_mode.gd) — REMOVED in the v1.0.3
      public-release pass (see the v1.0.3 section at the top)
- [x] Version 1.0.1 synced: project.godot, snapcraft.yaml, start
      footer, CHANGELOG, README, HANDOFF, CHECKPOINT

## 2026-11-27 — v1.0.0 the full ransom-story game (built, workspace only)

- [x] New story everywhere: ransom/kidnap/helicopter/fortress; the
      Golden Gear + saw plot removed from game text and docs;
      hint panels retired to _to_delete/v1.0.0-retired/;
      Game.has_saw / Game.hint_variant deleted
- [x] Story screens: 2 lettered comic pages as-is, contain-fit,
      page1 -> page2 -> Stage 1 (tests/test_story_flow.gd)
- [x] Stage 1 helicopter escape (arrive/hook/lift/away), clear
      overlay + progression direct to Stage 2
- [x] Stage 2 Sprocket boss HP 3 (boss-zone volleys), boss-defeat
      clear; Stage 3 Captain HP 3, saw beat removed, boss-defeat
      clear, score banks to Stage 4
- [x] Stages 4-11 on journey_stage.gd: Pincha / Python / Buggy /
      Sparky / Grease Blob / Golu HP 5 / Forklift Mole / Boba HP 8
      (double barrels + barrel rain); S11 cage lowers and opens,
      Madhu free, ending screen
- [x] Wajo supply drops in all 11 stages (hammer pre-boss; heart or
      burgers mid-stage) — tests/test_supply.gd
- [x] Stand-straight on rides (lift + belts) — tests/test_rides.gd
- [x] Art: 8 backdrops + soft variants; 7 boss sprites keyed
      (python/madhu flood-keyed); Golu reuses Boba textures
- [x] Full suite: ALL TESTS PASSED — 323 checks, 15/15 files,
      clean no-argument boot (2026-11-27)
- [x] Version 1.0.0 synced (project.godot, snapcraft.yaml, footer,
      CHANGELOG, README, HOW_TO_PLAY, STORE_LISTING, HANDOFF, NOTICE)
- [ ] Deploy to laptop (parent agent, SSH, from the side chat) —
      new textures need the 4.7.2 re-import
- [ ] Human playtest — boss difficulty, supply timing,
      Stage 11 barrel rain fairness


## 2026-11-26 — v0.8.0 belts carry, story type, Boba holds cage, softer scenery (built, workspace only)

- [x] Conveyor belts carry Nugget: BELTS tables + _belt_speed_at in
      all 3 stages; ground +55 px/s, S2 upper +42 px/s; grounded only;
      tests/test_conveyor.gd measures 54.5 / 42.8 / 0.00 drift
- [x] Story + hint captions 26 → 19 px, Fredoka with +1 glyph spacing
      and ~30% line spacing; all 5 story + 2 hint panels captured at
      1280×720, no overflow; story-panel.png retaken
- [x] New Boba stand art holding Madhu's cage (angry, crown, vest),
      normalised onto the shared 2170×1847 canvas / foot row 1846;
      scene cage hidden only in idle stand, visible (set down /
      hauled) in beat, pace, aggro, escape — one cage at all times
- [x] Feet audit: rendered crops boba-feet-stage1/2/3.png — sole row
      250 vs surface line 251, 0 px gap in every stage; no fix needed
- [x] Softness: factory_bg_soft.png (gaussian 0.9) in the 3 stages,
      mipmaps + linear filtering; softness-before-after.png proof
- [x] Version 0.8.0 synced (project.godot, snapcraft.yaml, footer,
      CHANGELOG, README, HOW_TO_PLAY, STORE_LISTING, HANDOFF, NOTICE)
- [ ] Deploy to laptop (parent agent, SSH, from the side chat) —
      new textures need the 4.7.2 re-import
- [ ] Human playtest — belt feel, story text size, Boba's
      new stand pose, softness level

## 2026-11-26 — v0.7.0 static start, jump poses, burgers (built, workspace only)

- [x] Static start screen: Art A key art (full 1920×1280, lossless
      start_art.png), cover-fit with top-biased crop — title + Boba
      fully visible in the retaken screenshot; animated cast/title/
      ribbon/clouds/backdrop removed
- [x] Over the art only: blinking PRESS ANY KEY (bottom band, dark
      pill), HIGH SCORE, ♪ music button top-right, v0.7.0 footer
- [x] Jump poses: rise (1138×1805) + fall (1272×1761) generated,
      keyed, wired by velocity sign in all 3 stages; no scale anim;
      tests/test_jump.gd drives a real jump and samples the arc
- [x] Cheeseburgers: burger.png (1333×1260, flood-keyed, attempt 1)
      replaces the pickup + HUD icon in all 3 stages; counts 10/12/12
      unchanged; belt-cargo bananas kept on purpose
- [x] Version 0.7.0 synced (project.godot, snapcraft.yaml, footer,
      CHANGELOG, README, HOW_TO_PLAY, STORE_LISTING, HANDOFF, NOTICE)
- [x] Proof: start-screen.png + stage1.png retaken (v0.6.2 start kept
      as start-screen-v0.6.2.png), jump-poses.png + burger.png sheets
- [ ] Deploy to laptop (parent agent, SSH, from the side chat) —
      new textures need the 4.7.2 re-import
- [ ] Human playtest — jump feel, burger readability at
      30 px, start screen crop on the real display

## 2026-11-26 — v0.6.2 Boba fixed properly (built, workspace only)

- [x] Real chest-beat poses: 4 single-pose generations (raised /
      pound R / pound L / roar), all on-model, no mirroring, no
      fallback; BOBA_BEAT_PROCEDURAL = false in all 3 stages
- [x] Normalisation: all 9 stage Boba textures on one 2170×1847
      canvas, foot baseline row 1846 everywhere (variance 0 px);
      contact sheet docs/screenshots/boba-frames.png inspected
- [x] Zero drift in code: scale + y set once at build; beat scale
      swell/squash, breathing scale, centre-scale tremble and y-bobs
      removed (tremble is horizontal-offset only); texture swaps only
- [x] Rendered-picture tests: identical canvas/foot row asserted;
      rendered height + feet sampled through idle/aggro/escape —
      worst drift 0.000 px; ALL TESTS PASSED, 162 checks
- [x] Version 0.6.2 synced (project.godot, snapcraft.yaml, footer,
      CHANGELOG, README, HOW_TO_PLAY, STORE_LISTING, HANDOFF);
      stage1.png + start-screen.png retaken, v0.6.1 copies kept;
      new proof boba-beat.png
- [ ] Deploy to laptop (parent agent, SSH, from the side chat) —
      new Boba textures need the 4.7.2 re-import
- [ ] Human playtest — Boba grounded + constant size,
      beat poses read well at speed

## 2026-11-26 — v0.6.1 playtest fixes built

- [x] Boba feet anchored to the platform in every state (idle,
      beat, pace, aggro, escape), all 3 stages — test samples the
      full idle cycle: worst error 0.00 px; proof boba-floor.png
- [x] Climb animation freezes while hanging still on a ladder
      (advances only with real vertical movement); regression test
      plays a real ladder climb/hang/climb
- [x] Story glow-up: Luckiest Guy headlines (gold, outlined) +
      Fredoka captions in cream comic boxes, gold frame, pop-in,
      blinking ANY KEY; hint panels restyled to match; all 5
      panels screenshot-checked, no overflow
- [x] Fonts in assets/fonts/ with licence files; credited in NOTICE
- [x] Music toggle: Music bus, M key everywhere (incl. pause) with
      toast, ♪ buttons on start screen + pause overlay, persisted
      (default ON); SFX bus untouched; tests/test_music.gd green
- [x] ALL TESTS PASSED — 144 checks, 8 test files (2 new)
- [x] Version 0.6.1 synced (project.godot, snapcraft.yaml, footer,
      CHANGELOG, README, HOW_TO_PLAY, STORE_LISTING, NOTICE,
      HANDOFF); v0.6.0 screenshots preserved
- [ ] Deploy to laptop (parent agent, SSH, from the side chat) —
      remember the 4.7.2 re-import for the new fonts
- [ ] Human playtest — Boba feet, climb freeze, story
      look, music toggle

## 2026-11-26 — v0.6.0 Boba boss pass built

- [x] Boba state machine (idle stand/beat/pace, aggro, escape) in
      all 3 stages; base barrel numbers untouched
- [x] Run cycle: 4 sheet-art frames (boba_run_0..3.png) via
      connected-component extraction in make_assets.py
- [x] Chest-beat: PROCEDURAL fallback (sheet generation refused);
      BOBA_BEAT_PROCEDURAL flag + sfx_thump on each pound
- [x] Aggro: feet at/above second-from-top platform; roar + beat +
      shake; interval x0.55 (1.54/1.32/1.21 s); barrels thrown
      toward Nugget's side; calm after >3 s below the zone
- [x] Escape: Boba runs right at 340 px/s hauling the cage, dust
      puffs, overlay at ~1.5 s; float-up tween removed
- [x] tests/test_boba.gd: 28 checks, ALL TESTS PASSED (6 files)
- [x] Proof: boba-clip.webm (13 s), boba-chestbeat.png,
      boba-escape.png; start/stage1 retaken, v0.5.1 preserved
- [x] Version 0.6.0 synced (project.godot, snapcraft.yaml, footer,
      CHANGELOG, README, HOW_TO_PLAY, STORE_LISTING, NOTICE)
- [ ] Human playtest — aggro fairness, beat readability
- [ ] Deploy to laptop (parent agent, SSH, from the side chat)

## 2026-11-25 — v0.5.1 playtest fixes built

- [x] Idle pose: new generated nugget_idle.png (both feet flat,
      verified on a composite against a walk frame); wired as
      _idle_tex in Stages 1–3 + start screen + story panel
- [x] Ladder bug hunted and fixed: inverted climb sign (all stages),
      Stage 1 top ladder extended 128 -> 228 px (was dangling 100 px
      above L2), sticky climbed ladder + grounded grabs + top/bottom
      skip rules in the (identical) ladder block of all 3 stages
- [x] New tests/test_ladders.gd: geometric audit of all 14 ladders +
      functional held-Up climbs of every ladder — ALL PASS
- [x] Monee +10% everywhere: 190 -> 209 (start), 380 -> 418 (story),
      88 -> 96.8 (cameos x3 + saw beat), feet anchored; tests assert
      the exact new sizes
- [x] Version 0.5.1 synced (project.godot, snapcraft.yaml, footer,
      CHANGELOG, README, HOW_TO_PLAY, STORE_LISTING, HANDOFF)
- [x] Screenshots: start-screen.png + stage1.png retaken (v0.5.0 set
      preserved as *-v0.5.0.png); NEW nugget-idle.png (close-up crop)
      and ladder-top.png (Nugget on TOP after climbing the last
      ladder, player_y 239.996 logged by the runner)
- [x] ALL TESTS PASSED (5 test files)
- [ ] Human playtest of the fixes — idle stance, ladder feel
- [ ] Deploy to laptop (parent agent, SSH, from the side chat)

## 2026-11-25 — v0.5.0 polish pass built

- [x] Walk cycle: 5 frames extracted from the generated sheet
      (component-based slicing in tools/make_assets.py), wired into all
      3 stage players (ground run speed-tied, idle, air, ladder alt)
- [x] Nugget +7% everywhere measured: 70.62 px / 34.24x53.5 in stages,
      217.21 start screen, 406.6 story panel; test assertions updated
- [x] Parallax skyline layer (stages + start screen), drop shadows
      (player support/lift-aware, Boba, cage, Sprockets, monkeys, lift),
      riveted platforms, lamp halos, warm sunset grade
- [x] Music: "Tropical Loop" by wipics (OpenGameArt, CC0), stereo
      verified, music_main.ogg wired on start screen + all stages;
      NOTICE + README credited; old synth loop retired, file kept
- [x] Version 0.5.0 synced (project.godot, snapcraft.yaml, footer,
      CHANGELOG, README, HOW_TO_PLAY, STORE_LISTING, NOTICE, HANDOFF)
- [x] Screenshots retaken (v0.4.0 set preserved as *-v0.4.0.png);
      stage1-walk-1..3.png + stage1-walk-clip.webm (7.3 s demo) captured
- [x] ALL TESTS PASSED (incl. new walk-frame/music checks)
- [ ] Human playtest of the polish — walk feel, grade warmth
- [ ] Deploy to laptop (parent agent, SSH, from the side chat)

## 2026-11-25 — v0.4.0 Stage 3 built

- [x] Wrench Monkey art generated + green-screen keyed (clean edges
      verified on a magenta composite and in-game); wrench + saw icons
      drawn in PIL, all steps recorded in tools/make_assets.py
- [x] Stage 3 scene: 6 platforms (tighter zigzag) / 5 ladders, barrels
      2.2 s / speed 120, Boba +25% at the top, full ambient animation set
- [x] 3 Wrench Monkeys, offset 3.5 s throw cycles, ~0.45 s glint
      telegraph, parabolic wrenches aimed at Nugget (hurt / jumpable /
      hammer-smash +50, despawn on landing); monkey contact hurts
- [x] Monee saw beat: triggers once on first reaching the top floor;
      Monee panics, drops the saw, flees; saw pickup = "MONEE'S SAW —
      Evidence!", +250, Game.has_saw = true; clear never blocked
- [x] Progression: Stage 2 clear → Wajo hint panel (hint_variant = 1)
      → Stage 3 → clear → start screen; score banks across all stages
- [x] Version 0.4.0 synced (project.godot, snapcraft.yaml, footer,
      CHANGELOG, README, HOW_TO_PLAY, STORE_LISTING, NOTICE, HANDOFF)
- [x] Start screen retaken (footer v0.4.0); v0.3.1 preserved as
      start-screen-v0.3.1.png; new stage3.png + stage3-wajo.png
- [x] ALL TESTS PASSED (incl. new test_stage3, 17 checks)

## 2026-11-25 — v0.3.1 main-scene hotfix

- [x] `application/run/main_scene` set to
      `res://scenes/start_screen.tscn` in project.godot (boots from
      Project Manager / F5 / no-arg run — headless boot check passed)
- [x] Version 0.3.1 synced (project.godot, snapcraft.yaml, footer,
      CHANGELOG, README, HOW_TO_PLAY, STORE_LISTING, HANDOFF)
- [x] Start screen retaken (footer v0.3.1); v0.3.0 preserved as
      `start-screen-v0.3.0.png`; all other screenshots untouched
- [x] ALL TESTS PASSED

## 2026-11-25 — v0.3.0 Stage 2 built

- [x] Sprocket art generated + green-screen keyed (clean edges verified
      on a magenta composite and in-game); bolt icon drawn in PIL
- [x] Stage 2 scene: 6 platforms / 5 ladders, barrels 2.4 s / speed 110,
      Boba +25% at the top, full ambient animation set
- [x] Sprocket ×2 patrolling upper platforms, telegraphed bolt drops
      (0.45 s shadow), bolts hurt / jumpable / hammer-smash +50
- [x] Rideable pulley lift (AnimatableBody2D, x 800, 576 ↔ 400,
      0.9 s end pauses, player floor snap 12) — test-verified travel
- [x] Pacheki hint panel between Stage 1 and Stage 2 (typewriter,
      any key / 11 s auto-advance)
- [x] Score carry-over via Game.run_score; Stage 2 clear submits the
      combined total and returns to the start screen
- [x] Version 0.3.0 synced (project.godot, snapcraft.yaml, footer,
      CHANGELOG, README, HOW_TO_PLAY, STORE_LISTING, NOTICE)
- [x] ALL TESTS PASSED (scenes_load incl. new scenes, stage1, stage2)
- [x] Real Xvfb screenshots: stage2.png, stage2-hint.png, start-screen
      retaken; v0.2.2 start screen kept as start-screen-v0.2.2.png;
      stage1.png untouched
- [ ] Binary export — needs export templates (on the laptop / CI)
- [ ] Human playtest — pending playtest (Stage 1 AND Stage 2)

## 2026-11-24 — v0.2.2 proportion fix applied

- [x] Nugget matched to his friends: Stage 1 +15% reverted (sprite
      75.9 → 66.0 px, collision 36.8×57.5 → 32×50, centres −28.75 →
      −25 / −38.9 → −34, interaction centres −29 → −24); start screen
      Nugget 271.4 → 203 px (0.93 × Wajo's 218, sister slightly taller)
- [x] Boba King +25%: start screen 318 → 397.5 px (shifted left to
      x 950, clears Madhu's cage); Stage 1 155 → 193.75 px, feet stay
      on the top platform (centre offset −76 → −95.4), barrel spawn
      950 → 915 so barrels emerge from his side
- [x] PRESS ANY KEY overlap fixed: label moved to the clear centre
      band (460, 398) + z_index 5; finer slim gold + smooth fade blink
      unchanged; HIGH SCORE z_index 5 too
- [x] Version 0.2.2 synced (project.godot, snapcraft.yaml, footer,
      CHANGELOG, README, HOW_TO_PLAY, STORE_LISTING)
- [x] Headless tests pass — player-size assertions updated to the
      restored size, new Boba +25% assertion added (measured 197.6
      with the breathing pulse)
- [x] Real Xvfb screenshots recaptured (start-screen.png, stage1.png);
      v0.2.1 shots kept as *-v0.2.1.png; proportions and PRESS ANY KEY
      readability verified visually
- [ ] Binary export — needs export templates (on the laptop / CI)
- [ ] Human playtest — pending playtest
- [ ] Stages 2–11 — not started (out of scope)

## 2026-11-24 — v0.2.1 Nugget redesign + 15% size applied

- [x] New Nugget sprite generated to the approved v3 design (hood UP,
      golden gear chest emblem, wooden gear mallet, plain teal backpack
      with rope, clean freckled face, no bandage, no banana) and keyed
      via tools/make_assets.py — 0 leftover green pixels, backpack intact,
      visually verified on a magenta composite
- [x] Old sprite preserved at `_to_delete/nugget-v0.2.0.png` (not deleted)
- [x] Stage 1 player +15%: sprite 66.0 → 75.9 px on screen, collision
      32×50 → 36.8×57.5, centres/offsets adjusted (−25 → −28.75,
      −24 → −29); no layout changes needed — ladders, gaps and the
      stage-clear trigger all still fit
- [x] Start-screen Nugget +15%: 236 → 271.4 px, feet on the ground line
- [x] Version 0.2.1 synced (project.godot, snapcraft.yaml, footer,
      CHANGELOG, README, HOW_TO_PLAY, STORE_LISTING)
- [x] Headless tests pass, incl. new assertions for the +15% collision
      and sprite height
- [x] Real Xvfb screenshots recaptured (start-screen.png, stage1.png);
      v0.2.0 shots kept as *-v0.2.0.png; stale-import-cache catch found
      and fixed via a headless editor import before the final captures
- [ ] Binary export — needs export templates (on the laptop / CI)
- [ ] Human playtest — pending playtest
- [ ] Stages 2–11 — not started (out of scope)

## 2026-11-24 — v0.2.0 graphics + cast upgrade built

- [x] New art generated + keyed: Wajo, Monee, Pacheki (Pacheki via new
      border flood-fill key — plain key ate his shell; verified visually)
- [x] Renames everywhere: Pip → Nugget, Bolt → Madhu (sprites, nodes,
      captions, HUD/overlay text, README, HOW_TO_PLAY, STORE_LISTING,
      snap, desktop files); old sprite files moved to `_to_delete/`
- [x] Start screen rebuilt: per-letter fancy gold title (bounce-in, wave,
      shine), THE GOLDEN GEAR ribbon, all 6 cast sprites idle-animated,
      FINER slim-gold PRESS ANY KEY with smooth sine fade blink, v0.2.0
- [x] Story intro: 5 panels, Monee sabotage plot, final names, night
      tint on panel 1, Ken Burns/typewriter/stingers/skip kept
- [x] Stage 1 max animation (gameplay unchanged): gears ×4 + valve,
      2 conveyor belts + moving cargo, pulley lift, lamps, chains,
      warning light, steam ×4, sparks, dust, clouds, sunset shift,
      worker silhouettes, foreground pipes, Monee cameo, pulsing heart
- [x] Version 0.2.0 synced (project.godot, snapcraft.yaml, footer,
      CHANGELOG, docs)
- [x] Headless tests pass (extended: cast presence, Title letters,
      Monee cameo, MadhuCage)
- [x] Real Xvfb screenshots recaptured; v0.1.0 shots kept as *-v0.1.0.png;
      screenshot-found bugs fixed (clouds, dust size, worker footing,
      shine strength)
- [ ] Binary export — needs export templates (on the laptop / CI)
- [ ] Human playtest — pending playtest
- [ ] Snap name availability check + icon approval — pending playtest
- [ ] Stages 2–11 — not started (out of scope)

## 2026-11-24 — v0.1.0 vertical slice built

- [x] Project scaffold in Firebreak layout; version 0.1.0 synced
- [x] Art generated + keyed (Boba, hero, caged robot monkey, factory bg)
- [x] All music + SFX synthesised (tools/make_audio.py)
- [x] Start screen, 4-panel story, Stage 1 — all built and tested
- [x] Real screenshots captured under Xvfb

Engine used for verification: Godot 4.3.stable portable at
~/workspace/tools/godot/ (project targets Godot 4.x; laptop has 4.7.2).
