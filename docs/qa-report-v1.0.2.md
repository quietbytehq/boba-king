# Boba King v1.0.2 — QA Bug Hunt Report

**Date:** 2026-11-28 · **Build under test:** v1.0.2 (workspace tree, `~/workspace/boba-king/`)
**Environment:** VM Godot 4.3 headless for logic probes; Xvfb + real rendering for the feet check. (The laptop's Godot 4.7.2 was not used for this hunt.)
**Method:** existing suite first, then new scene-level probe tests (`tests/test_qa_*.gd`, left in place) that instantiate the real stage scenes and drive them with god mode / teleports / direct state reads. Report only — no game code was changed.

**Baseline:** full existing suite — **ALL TESTS PASSED** (17 test files, 373 PASS lines) before probing began.

---

## Bugs found

### BUG 1 — LOW (cosmetic): barrels sink through the ground corner as they roll out of the world
- **Stages:** confirmed in Stage 1, Stage 4 and Stage 11 (every stage whose barrels can roll off the ground's end; Stage 9 shares the same code path but its mini-barrels were only observed resting correctly on the top platform).
- **Repro:** let any barrel roll off the left (or right) end of the ground — e.g. Stage 1, watch a barrel roll left past x=0. For its last ~36 px on screen it sinks diagonally **below the ground line**, clipping through the corner, instead of staying on the surface until it leaves the screen. It then despawns below the floor line (measured despawn positions: (−18, 767) in S4, (−25, 776) in S1, vs. the normal ground rest height of y=641 for a barrel centre).
- **Expected:** the barrel stays on the ground surface until it exits, then despawns. **Actual:** it falls while rolling for the last stretch, visibly sinking through the corner.
- **Suspected cause:** `_update_barrels` in `scripts/journey_stage.gd` (and the copies in `stage1.gd` / `stage2.gd` / `stage3.gd`). The support search only counts platforms within ±4 px of the barrel's centre, but the despawn margins are x < −40 / x > 1320 / y > 780 — so a barrel rolling off the end loses support ~36 px before it is allowed to despawn and free-falls diagonally in between.
- **Evidence:** `tests/test_qa_barrel_traj.gd` (trajectory trace), `tests/test_qa_tunnelling.gd` (max barrel y = 767 observed in S4 and S11 vs. rest 641).

### BUG 2 — LOW (log noise): engine ERROR printed once when the Stage 2 boss is killed
- **Stage:** 2 (boss Sprocket).
- **Repro:** kill the boss Sprocket with the hammer. The game logs `ERROR: Lambda capture at index 0 was freed. Passed "null" instead.` exactly once, immediately after the killing hit. Gameplay is unaffected (death, clear and transition all proceed normally).
- **Expected:** no engine errors on a boss kill. **Actual:** one ERROR line per Stage 2 clear.
- **Suspected cause:** `stage2.gd` `_hit_sprocket_boss` — the 0.22 s hit-flash tween's callback lambda captures the boss sprite; on the killing hit the sprite is `queue_free()`d at once, so the lambda fires later with a freed capture (the `is_instance_valid` guard inside the lambda cannot help — Godot validates captures before the body runs). The journey bosses avoid this because their defeat fade keeps the sprite alive ~0.9 s; Stage 3's captain has no such tween.
- **Evidence:** `tests/test_qa_s2_boss_death.gd` (marker log: boss DIED at t=7.9 s, the ERROR prints immediately after, and nothing else errors in the following 3 s).

---

## Areas probed — CLEAN

### 1. Tunnelling audit (the v1.0.2 barrel bug class) — `test_qa_tunnelling.gd`, `test_qa_tunnelling2.gd`, `test_qa_bolt_trace.gd`, `test_qa_mole_detail.gd`
- Sprocket **bolts** (S2): 23 observed — all land, bounce once, roll, despawn ≤ 2.5 s; max y 565; none stuck, none lost.
- Wrench Monkey **wrenches** (S3): 28 observed — all land/despawn ≤ 1.2 s.
- Sparky **sparks** (S7): fall to their target platform and despawn there (max y 214 on the top run); none fall through.
- Golu **mini-barrels** (S9) and King Boba **barrels + barrel rain** (S11): land and rest on the top platform (y≈201–207) and on the ground; rain fires at HP ≤ 2. (Lateral exit is BUG 1.)
- Wajo **supply crates** (S4): launch, fall, land on the correct support, never fall through.
- **Thrown hammer** at both stage edges (S4): thrown past the left edge (min x −300) and right edge (max x 1580) — returns and is caught in both cases.
- Pincha, Python, Buggy, Grease Blob and Forklift Mole have **no projectiles** (contact/area attackers) — verified by observation of their fight loops.

### 2. Boss audit, all 10 fights — `test_qa_bosses.gd`, `test_qa_bosses2.gd`, `test_qa_bosses3.gd` (S11 part), `test_qa_pincha.gd`, `test_qa_sparky.gd`, `test_qa_mole_rule.gd` + existing `test_bosses.gd`
Every boss attacks, stays in its arena, never freezes, takes damage only under its rule, and loses exactly 1 HP per valid hit (0.65 s hit cooldown respected):
- **S2 Sprocket / S3 Captain:** bolts/wrenches spawn and travel; hammer-only damage, defeat → clear (existing suite + forensic run). One defect: BUG 2.
- **S4 Pincha:** patrol bounds [200, 760] respected; claw-snap lunge fires; front is armoured (no damage in a 12 s front stand); behind hit = exactly 3→2; above hit = exactly 3→2 (both on fresh stages). *Note:* a hit can land at the instant Pincha turns at a patrol bound, when a player standing in front becomes geometrically "behind" the just-turned crab — that is the directional rule working as designed, not a defect (verified with per-0.1 s geometry logging in `test_qa_pincha.gd`).
- **S5 Python:** cycles all five phases (rumble → rise → exposed → strike → retreat) indefinitely; no damage while hidden in rumble; exactly 1 HP while exposed.
- **S6 Buggy:** bounds [140, 900] respected; RAM attack fires (speed bursts > 240 px/s).
- **S7 Sparky:** swoop fires and recovers to fly; sparks drop throughout; stays airborne (y 94–200). He can be damaged by a hammer contact during a low fly-by dip over the top platform — no invulnerability window is documented for Sparky, so this reads as design, not a bug.
- **S8 Grease Blob:** hops (leaves the ground), slime patches spawn and respect the cap of 6 (max 2 concurrent observed), bounds [200, 1000] respected.
- **S9 Golu:** full state cycle stand → beat → pace → telegraph → **charge** fires; bounds [80, 1200] respected; HP 5.
- **S10 Forklift Mole:** `_boss_vulnerable()` verified directly — false while revving, false while charging, true only while stunned; rev → charge → wall-crash stun cycle repeats (3 stuns in 16 s); bounds [130, 1150] respected; stunned hits land at exactly 1 HP per 0.65 s tick (the intended bait-and-hit fight).
- **S11 King Boba:** double barrels at HP ≤ 4 verified; rain at HP ≤ 2 and contact damage via the existing `test_stage11_boba_attacks.gd`.

### 3. Stage completion & flow — `test_qa_flow.gd`
- HUD label "STAGE n" correct in all 11 stages; journey intro cards present and correctly named (HARBO
...[truncated 5821 chars]
## Housekeeping note for whoever runs the suite next

`tools/test.sh` globs `tests/test_*.gd`, so it now also picks up this hunt's `test_qa_*.gd` probes. Several are **not suite material**: `test_qa_bosses.gd` and `test_qa_bosses3.gd` contain superseded checks that fail by design (see the appendix), `test_qa_persist_b.gd` only passes immediately after `test_qa_persist_a.gd` in a shared user dir, `test_qa_feet.gd` / `test_qa_feet_shot.gd` are Node scene scripts (they need their `.tscn` under Xvfb, not `--script`), and `test_qa_geometry.gd` / `test_qa_perf.gd` are slow. Before the next `ALL TESTS PASSED` run, either exclude `test_qa_*` in `tools/test.sh` or move the probes to a `tests/qa/` subfolder (the glob does not recurse). They were left in place deliberately as this report's evidence, per the hunt's instructions; no game code was touched.
