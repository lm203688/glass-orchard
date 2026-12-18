# Hidden Ones: The Glass Orchard — GDD (v1.0)

**Pitch:** A storm-wrecked glass orchard, a missing brother, and thirty panes to clear before dawn. Every pane remembers who looked through it.

**Platform & business:** iPhone + iPad portrait, Godot 4.8, iOS 16+, English only, one-time purchase **$3.99**, no ads / IAP / subscriptions / accounts / analytics. Available everywhere on the App Store except mainland China. Offline, autosave.

## Characters
- **Mara Finch** — botanical illustrator, returns to Hollowmere after eight years.
- **Nell Voss** — owner of Hollowmere, guarded, practical, keeps a brass key close.
- **Tomas Rook** — groundskeeper who kept the boiler burning long after the fire.
- **Elias Finch** — Mara's missing brother, the author of the seed index.

## Core loop
1. Swap adjacent tiles on an 8×8 board to match three or more of six kinds.
2. Matches clear, refill and cascade; matches of four clear a full row/column; matches of five clear every tile of that kind.
3. Reach the pane's collection goal before moves run out. Out of moves is never a loss — retry the same pane as often as you like.
4. Each chapter has five panes, an intro scene, a two-option choice and an outro. Six chapters end in one of two endings depending on how many choices opened the orchard (≥4 opens = **THE ORCHARD OPENS**, otherwise **THE ORCHARD SLEEPS**).
5. Hints are free and unlimited; every stable progress point is autosaved locally.

## Content
| Item | Count |
|---|---|
| Chapters | 6 (I–VI), 5 panes each |
| Panes / levels | 30, goals 2–3 kinds each |
| Tile kinds | 6: glass pear, mint leaf, amber berry, dew drop, white bloom, bark knot |
| Named characters | 4, with procedural portraits |
| Chapter choices | 6 two-way choices |
| Endings | 2 |
| Screenshots | 17 states captured at phone 9:16, tall iPhone 19.5:9 and iPad 13" |
| Store images | 6 iPhone (1320×2868) + 6 iPad (2064×2752) |

## Systems & testability
- `match_state.gd` is node-free and deterministic (LCG seeded per level); supports serialize/load with validation.
- All 30 panes are verified solvable by a deterministic greedy solver in `tests/test_rules.gd`.
- `tests/test_playthrough.gd` drives the actual scene shell through title, how-to, characters, settings, 30 panes, retry, menu, continue, chapter restart and the open ending.
- Comfort: Reduce Motion (stills rain, lantern pulse and tile bobbing), High Contrast (stronger borders), Large Text (+2 pt), Sound toggle.

## Narrative structure
- **I. The Locked Pane** — restores the west glasshouse; choice to pry the pane or use Nell's key.
- **II. The Root Cellar** — the boiler and the warm pipe; follow it or keep to the path.
- **III. The Seed Archive** — Elias's index; read it or leave the drawer shut.
- **IV. The Rain Gallery** — twenty-two etched family names and a twenty-third; open the vents or seal the rain in.
- **V. The Bellows Room** — where the fire started and stopped; sound the town bell or keep it silent.
- **VI. The Glass Crown** — Elias, the memory glass and the orchard's purpose; open the orchard or seal it again.

## Art & audio direction
- Deep dusk teal, warm lantern amber, paper cream; one accent per chapter.
- Procedural drawing only in `_draw`: glasshouse panes, rain, vines, seed jars, tile emblems, paper-cut portraits.
- Procedural/imported WAV cues reused from the Hidden Ones sound palette (paper, merge, stamp, turn, click, chime, seal, ambient loop).

## Ship checklist
- Unit tests + playthrough test green.
- 17 screenshots at three resolutions verified.
- Store screenshots 6+6 composed and verified.
- GitHub repo, Pages (landing/privacy/support), CI workflow.
- ASC: App record, metadata, age rating, $3.99, 174 territories excluding mainland China, privacy published, review detail, screenshots.
- iOS archive upload → build 1 VALID → attach to version 1.0 → reviewSubmission submit.
