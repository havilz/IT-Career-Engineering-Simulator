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
- Mobile: the left analog moves the character; the right analog controls facing and moves the placement preview while carrying an object. Contextual buttons provide pickup, rack interaction, placement, and cancel actions. The **Di Sekitar** menu lists nearby unobstructed objects and offers actions for the selected object.

The player uses a fixed isometric camera and the `assets/models/human/male.glb` character model. The scene is `scenes/characters/player.tscn`; its existing `character_controller.gd` remains the active controller and drives the model's `idle`, `walk`, `run`, `sit_floor`, and `sit_chair` animations. See `assets/models/human/README.md` for the model, animation, and attribution details.

## Project layout

- `scenes/`: world, character, UI, and interactable scenes
- `src/`: gameplay, presentation, and simulation scripts
- `assets/`: models and imported art assets
- `docs/`: design and technical documentation
- `tests/`: automated test scripts
- `CHANGELOG/`: project change history

Generated Godot cache, Android build output, test reports, and local MCP settings are excluded from version control.
