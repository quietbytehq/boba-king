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

## This build (v1.0.0) — the full game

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
| Music on/off | M (or the ♪ button) | — |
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
