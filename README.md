# Boba King

A vibrant 2D arcade platformer by **Quiet Byte**.

**The ransom story.** Madhu, a baby robot monkey, met King Boba — and
couldn't pay his ransom. So the King locked her in a cage and flew her
far away by helicopter to his mountain fortress. Wajo saw it all and
ran to her friend **Nugget**, a brave little mechanic with a hammer.
Now Nugget chases the King across **11 stages**: clash with Boba at
the Burger Factory (he escapes by helicopter!), fight his gang boss
by boss, and storm Kong's Fortress for the final battle. Beat Boba,
and Madhu is finally free. All the way, **Wajo supports Nugget with
parachute supply drops** — hammers before every boss, hearts when
he's hurt, burgers when he's not.

## Screenshots

| Title screen | Stage 1 — Burger Factory |
|---|---|
| ![Title screen](docs/screenshots/start-screen.png) | ![Stage 1](docs/screenshots/stage1.png) |
| **Stage 5** | **Stage 11 — Kong's Fortress** |
| ![Stage 5](docs/screenshots/stage5.png) | ![Stage 11](docs/screenshots/stage11.png) |
| **The hammer throw** | **The ending** |
| ![Hammer throw](docs/screenshots/hammer-throw.png) | ![Madhu is free](docs/screenshots/ending.png) |

How to play: [docs/HOW_TO_PLAY.md](docs/HOW_TO_PLAY.md).

## This build (v1.0.3) — QA-sweep fixes

Both defects from the v1.0.2 QA bug hunt
(docs/qa-report-v1.0.2.md), fixed at the root; no gameplay
changes. Barrels rolling off the end of the ground now leave
the world at floor level instead of sinking diagonally through
the corner (their floor support used to end ~36 px before the
despawn margin), and killing the Stage 2 boss no longer prints
a one-off engine ERROR (a hit-flash tween lambda outlived the
freed boss sprite; the restore tween is now armed only on
non-lethal hits — same guard applied to the journey bosses'
hit flash). The QA probe tests moved to tests/qa/ so
tools/test.sh runs only the real suite.

## Previous build (v1.0.2) — Stage 11 fix + hammer throw

- **BUG FIX — Stage 11's Boba King actually attacks now.** His
  thrown barrels used to tunnel through every floor and out of
  the world (a falling barrel could only land inside a ~3 px
  window in the barrel physics), so the final fight had no
  projectiles at all. Barrels now land with a swept check: his
  aimed double barrels roll at you, and the low-HP **barrel rain**
  falls as designed. Contact damage verified too.
- **NEW — Thor-style hammer throw.** While the hammer is up,
  press **X** or **J** (or **left-click**) to throw it: it spins
  in your facing direction for ~320 px, then homes back to you
  and is caught, ready to throw again. It damages exactly what
  contact hammer damage damages — barrels, projectiles, bosses —
  once per pass, so it can hit on the way out AND on the way
  back. The hammer timer keeps ticking; if it expires mid-flight
  the hammer completes its return and vanishes on arrival. While
  it's away, contact smashing is off. Works in all 11 stages.
  See docs/HOW_TO_PLAY.md.

## Previous build (v1.0.1) — polish pass

Same full game as v1.0.0, polished: **Cinzel Decorative + Manrope**
fonts throughout (display + UI), the game title drawn in-engine in
two-tone gold over a textless edit of the poster, a **♪ music
button in every stage HUD**, and a new jungle soundtrack —
"Joyful Jungle" by MintoDog (CC0, see NOTICE).

## The full game (v1.0.0)

- **11 stages, one journey:** 1 Burger Factory · 2 Conveyor Floor ·
  3 Foreman's Floor · 4 Harbor Docks · 5 Pipeworks · 6 Highway Depot ·
  7 Power Plant · 8 Greasy Kitchen · 9 Jungle Gate · 10 Construction
  Yard · 11 Kong's Fortress. Difficulty rises every stage (barrel
  rhythm/speed ladder 2.8 s/95 → 1.6 s/155), score banks across stages
- **A boss in every stage**, all on one boss framework — damaged
  **only by the hammer**, with HP pips on the HUD:
  Boba King (S1, barrels/aggro) · Sprocket the Squirrel, promoted
  (S2, HP 3, boss-zone bolt volleys) · Wrench Monkey Captain (S3,
  HP 3, aimed volleys) · Pincha the Coconut Crab (S4, armoured front —
  strike from behind or above) · Pipe Python (S5, strike him while
  he's exposed out of his pipes) · Buggy the Conveyor Beetle (S6,
  rams on the top belt) · Sparky the Welder Sparrow (S7, sine flight,
  spark bolts, swoops) · Grease Blob (S8, leaves slippery patches) ·
  Golu the Guard Gorilla (S9, HP 5, mini-Boba with a charge) ·
  Forklift Mole (S10, only vulnerable while crash-stunned) ·
  **Boba King, final fight (S11, HP 8, double barrels, barrel rain)**
- **The helicopter escape:** beat Boba in Stage 1 and he doesn't run —
  his helicopter swoops in, he grabs Madhu's cage, and they fly off
  to the fortress
- **Wajo's supply drops:** twice per stage a parachute crate drifts
  down — a hammer before the boss zone, a heart if you're hurt, a
  burger bunch (+150) if you're not
- **The ending:** beat the King in Stage 11 and the cage lowers and
  opens — Madhu hops out free, hearts and all, on a celebration screen
  with your final score
- **Two-page comic story:** the ransom story is told on two finished
  comic pages (hand-lettered), shown whole — every panel and callout
  on screen — before Stage 1
- **Stand straight on rides:** on Wajo's lift or a moving belt, with
  no input, Nugget stands straight (idle pose) while the ride carries
  him; input brings the walk cycle back
- Everything from the 0.x builds is retained: belts that carry you,
  climb-freeze on ladders, real jump poses, cheeseburger pickups,
  Boba's planted-feet normalised art, the music bus with M/♪ toggle
  and persistence, softer blurred scenery, 3 hearts, pause

## Controls

| Action | Keyboard | Controller |
|---|---|---|
| Move / climb | Arrow keys or WASD | D-pad |
| Jump | Space (or W / ↑) | A (bottom button) |
| Pause | Esc or P | — |
| Music on/off | M (or the ♪ button — start screen, pause menu and every stage HUD) | — |
| Skip story | Esc | — |

## Run it

Open the project in Godot 4.x and press Play, or export with
`tools/build-linux.sh`. Headless tests: `tools/test.sh`.

## Licence

Apache-2.0. See `LICENSE` and `NOTICE` for asset credits. All characters,
art and music in this game are original creations; this is an original game
inspired by classic arcade climbing games, with no third-party game
characters, costumes or levels.

Screenshots: `docs/screenshots/`.
