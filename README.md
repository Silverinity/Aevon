# AEVON

AEVON is an original creature-collection RPG/MMO built with Godot 4.

This repository is the single source of truth for the game, its data, design documentation, and development tools.

## Project status

The Godot project has been initialized with a minimal main scene and a lightweight pixel-art-oriented display baseline. Gameplay systems and content are being added incrementally.

## Current development direction

- Engine: Godot 4
- Visual target: original pixel art inspired by the presentation of Generation 5-era creature RPGs
- Initial region: Toria
- First overworld map: Cavallo Town
- Logical viewport: 640 × 360
- Renderer: GL Compatibility

## Project layout

- `project.godot` — Godot project configuration.
- `assets/` — source art, audio, fonts, and other imported assets.
- `scenes/` — reusable Godot scenes and game screens.
- `scripts/` — gameplay systems and supporting code.
- `world/` — overworld tilesets, maps, objects, characters, and world systems.
- `data/` — structured game data for Aevons, Techniques, Traits, items, trainers, encounters, and progression.
- `design/` — game design, worldbuilding, visual direction, and story planning.
- `docs/` — technical documentation and development notes.
- `tools/` — project utilities and data-validation tools.

## Conventions

- Keep source data separate from runtime Godot resources where practical.
- Use clear, lowercase folder and file names.
- Prefer reusable scenes and systems over duplicated map-specific logic.
- Do not commit generated Godot cache/import data such as `.godot/`.
- Record major architectural decisions in `docs/technical/`.

See [the project structure guide](docs/technical/project-structure.md) and [the Godot baseline](docs/technical/godot-baseline.md).
