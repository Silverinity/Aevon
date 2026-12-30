# Project structure

The repository is organised around the Godot runtime project and the source material used to build it.

- `assets/`: source art, audio, fonts, map textures, and UI assets.
- `data/`: structured definitions for Aevons, Techniques, Traits, items, trainers, encounters, locations, and progression.
- `design/`: worldbuilding, gameplay design, visual direction, and story planning.
- `docs/`: technical decisions, system documentation, and production notes.
- `scenes/`: reusable Godot scenes for the world, battles, menus, UI, and multiplayer.
- `scripts/`: code grouped by system and gameplay domain.
- `tools/`: validation, import, and development utilities.
- `world/`: TileSet resources, map scenes, reusable world objects, characters, and world systems.

## Overworld organisation

Map scenes belong in `world/maps/`, grouped by environment or map category. Source map artwork and tileset images belong in `assets/maps/` and `assets/tilesets/`. Reusable objects and characters should be scenes rather than duplicated map-specific implementations.

The initial map is Cavallo Town in the Toria region. Its tileset source assets are kept under `assets/tilesets/cavallo_town/`; the Godot TileSet resource belongs under `world/tilesets/`.
