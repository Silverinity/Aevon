# Godot project baseline

## Engine

- Engine family: Godot 4
- Renderer: GL Compatibility
- Main scene: `res://scenes/main/main.tscn`

The project uses the Compatibility renderer as a conservative starting point for broad hardware support. This does not guarantee smooth performance on every device; performance must be checked on the target Chromebook and other intended platforms.

## Display and pixel art

- Logical viewport: 640 × 360
- Initial desktop window: 1280 × 720
- Stretch mode: `canvas_items`
- Default 2D texture filtering: nearest

The 640 × 360 logical viewport gives a 16:9 canvas and scales cleanly to common 720p display sizes. Final tile dimensions, camera zoom, UI scaling, and pixel-snap settings will be validated with the first real tileset before being locked down.

## Project rules

- Keep imported source assets in `assets/`.
- Keep reusable TileSet resources and map scenes in `world/`.
- Keep reusable gameplay scenes in `scenes/`.
- Keep scripts grouped by system under `scripts/`.
- Keep structured game definitions in `data/`.
- Do not commit the generated `.godot/` cache.
- Avoid adding plugins or heavyweight dependencies without a concrete requirement.

## Current state

This is a minimal runnable project shell. It intentionally contains no player controller, menu, map, networking layer, or game systems yet.
