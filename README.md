# Hidden Ones: The Glass Orchard

Godot 4.8 game **Hidden Ones G13 — The Glass Orchard**, a narrative match-three restoration mystery for iOS (iPhone/iPad): six chapters, 30 panes, four named characters and two endings.

Hollowmere, 1926. Botanical illustrator Mara Finch is summoned home to restore a storm-wrecked glass orchard sealed since the night of a fire eight years ago — the same night her brother Elias vanished inside it. Every pane she clears brings a little more light, and a little more of the truth, back through the glass.

## Run locally

Requires Godot 4.8 (standard build). Open the folder in Godot or run headless:

```bash
godot --headless --path . --import
godot --headless --path . -s res://tests/test_rules.gd
godot --headless --fixed-fps 60 --path . -s res://tests/test_playthrough.gd
```

Screenshots (needs Xvfb on Linux):

```bash
xvfb-run -a -s "-screen 0 720x1280x24" godot --path . --rendering-driver opengl3 --audio-driver Dummy -s res://scripts/capture_shots.gd -- --capture
GLASS_SHOT_DIR=$PWD/shots-tall xvfb-run -a -s "-screen 0 1320x2868x24" godot --path . --resolution 1320x2868 --rendering-driver opengl3 --audio-driver Dummy -s res://scripts/capture_shots.gd -- --capture
GLASS_SHOT_DIR=$PWD/shots-ipad xvfb-run -a -s "-screen 0 2100x2800x24" godot --path . --resolution 2064x2752 --rendering-driver opengl3 --audio-driver Dummy -s res://scripts/capture_shots.gd -- --capture
python3 tools/make_store_shots.py shots-tall shots-ipad store
```

## How to play

- Tap two neighbouring pieces to swap them, or drag one onto its neighbour. Match three or more of the same kind — glass pear, mint leaf, amber berry, dew drop, white bloom or bark knot — to clear them.
- A match of four clears the whole row or column; a match of five clears every piece of that kind on the board.
- Each pane lists its goal above the board. Reach the goal before the move counter runs out. If moves run out, **TRY THIS PANE AGAIN** restarts the same pane — there is no timer, no energy and no fail penalty.
- **HINT** highlights a legal swap for free. Every progress change is saved automatically; **CONTINUE** returns to your current chapter and pane.
- Every fifth pane closes a chapter and presents a two-way story choice. Six chapters build to one of two endings: **THE ORCHARD OPENS** or **THE ORCHARD SLEEPS**.
- **CHARACTERS** introduces Mara, Nell, Tomas and Elias; **SETTINGS** offers Reduce Motion, High Contrast, Large Text and Sound.

## Project layout

- `scripts/data.gd` — content: six chapters, 30 levels, four characters, two endings, tile definitions and all dialogue.
- `scripts/match_state.gd` — deterministic pure rules: 8×8 board, match/cascade/special clears, goals, moves, chapter choices, endings, serialization and sanitising.
- `scripts/meta_state.gd` — JSON v1 local save: comfort settings, progress, seen characters and endings.
- `scripts/board_view.gd` — procedural 8×8 board, six illustrated tile kinds, tap-select, drag-swap, hints and high-contrast marks.
- `scripts/scene_view.gd` — procedural glasshouse vignettes and paper-cut portraits of the four characters.
- `scripts/backdrop_view.gd` / `scripts/crest_view.gd` — animated raining glasshouse backdrop and title emblem.
- `scripts/main.gd` — title, game, story overlays, chapter intros/outros, choices, ending, settings, audio and pointer UI.
- `tests/test_rules.gd` — 449 rule/content/solvability checks including a greedy solver across all 30 panes.
- `tests/test_playthrough.gd` — 138 checks driving the real Main scene through menus, retry, 30 panes and the open ending.
- `tools/gen_assets.py` / `tools/make_store_shots.py` — icon generation and App Store screenshot composition.

## Business shape

English only, iPhone/iPad, iOS 16+. One-time purchase at $3.99; no ads, in-app purchases, subscriptions, accounts or network. App Store availability excludes mainland China while keeping Hong Kong, Macao, Taiwan and the rest of the world. Progress stays on-device.

## Pages

- Landing page: https://lm203688.github.io/glass-orchard/
- Privacy: https://lm203688.github.io/glass-orchard/privacy.html
- Support: https://lm203688.github.io/glass-orchard/support.html
