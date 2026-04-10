# I Used to Live Here Once

Small Godot 4 narrative exploration game inspired by the mood and premise of a quiet return home. The playable slice is built to run in roughly 5 to 10 minutes with no combat, one compact map, and all dialogue kept outside the scripts for easy editing.

## Features

- One small top-down map with a river, road, old house, and yard
- Player movement plus two verbs: inspect and speak
- Nostalgic, quiet, eerie tone
- Placeholder SVG assets with readable code comments
- Dialogue stored in editable JSON files under `data/dialogue/`

## Project Structure

- `project.godot`: Godot project configuration
- `scenes/main.tscn`: Main playable scene
- `scenes/player.tscn`: Player scene
- `scripts/main.gd`: World setup, interactions, and dialogue flow
- `scripts/player.gd`: Player movement
- `scripts/interactable.gd`: Data-driven interactable nodes
- `data/dialogue/`: Editable narrative text files
- `assets/placeholders/`: Simple placeholder art used by the scene
- `GAME_DESIGN.md`: Story and mechanics summary

## Setup

1. Install Godot 4.x.
2. Open Godot and import this folder as a project.
3. Open `project.godot` if Godot asks for the project file directly.

## Run

1. Press `F5` in the Godot editor to run the main scene.
2. Controls:
   - `WASD` or arrow keys: move
   - `E`: inspect
   - `Space`: attempt to speak
   - `E` or `Space` while dialogue is open: advance text

## Editing Dialogue

All narrative text lives in `data/dialogue/*.json`.

- Object-specific files contain `inspect` and `speak` arrays.
- Some files also contain conditional keys such as `inspect_after_memories` or `speak_after_truth`.
- `opening.json` and `reveal_hint.json` control the non-object story beats.

## Notes

- The visuals are intentionally simple placeholder art so the project stays easy to extend.
- No imported third-party assets are required.
- This repository does not include Godot export presets.

