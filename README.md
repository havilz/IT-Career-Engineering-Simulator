# IT Career & Engineering Simulator

A Godot 4.8 prototype for an IT hardware and career simulation game.

## Run

Open this folder as a Godot project and run `scenes/world/world.tscn` (also configured as the main scene).

## Controls

- `WASD`: move
- `Shift`: run
- `Space`: jump
- `E`: interact with the focused object
- `G`: pick up or place an object
- `C`: sit on the floor; `E` while not aiming at an interactable sits on a chair
- Mobile: use the on-screen movement, interaction, drop, and jump controls

The player uses a fixed isometric camera. The XBot player scene and animation controller are in `scenes/characters/player.tscn` and `assets/models/human/`.

## Project layout

- `scenes/`: world, character, UI, and interactable scenes
- `src/`: gameplay, presentation, and simulation scripts
- `assets/`: models and imported art assets
- `docs/`: design and technical documentation
- `tests/`: automated test scripts
- `CHANGELOG/`: project change history

Generated Godot cache, Android build output, test reports, and local MCP settings are excluded from version control.
