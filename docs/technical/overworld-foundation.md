# Overworld foundation

This document describes the first playable overworld foundation.

## Autoloads

- `GameState` — current map path and simple story flags. Exposes save-data methods.
- `SceneManager` — replaces the active map, places the persistent player at a named spawn marker, applies camera bounds, and fades between maps.
- `SaveManager` — writes and reads a small ConfigFile save in `user://save_<slot>.cfg`.

The main scene owns a persistent `WorldRoot` and one persistent player. Individual map scenes are instanced beneath `WorldRoot`; they should not contain another player instance.

## Player scene and controls

Player scene: `world/characters/player/player.tscn`

Controller: `scripts/world/player_controller.gd`

- Arrow keys and WASD are both supported.
- Movement is four-directional; diagonal movement is intentionally disabled.
- Movement advances one configured tile per step (32 px by default).
- Collision is handled by CharacterBody2D.
- The controller emits `facing_changed` and `movement_changed` signals for a future animation controller.

The current player polygons are temporary visibility placeholders. Replace them with the final animated trainer sprite while keeping the CharacterBody2D, CollisionShape2D, and controller.

## Camera

A Camera2D is a child of the player. It follows the player and uses smoothing. Each map can provide camera limits through the MapController script.

Attach `world/systems/map_controller.gd` to a map root and set its `camera_bounds` to the playable world rectangle in pixels. The camera limits are applied automatically after a transition.

## Map setup

Each map scene should:

1. Have a Node2D root.
2. Attach `world/systems/map_controller.gd`.
3. Contain a Marker2D named `Spawn_default` (and any other named spawn points needed).
4. Contain its own TileMapLayer nodes, collision, NPCs, and interactables.
5. Not include another player instance.

Camera bounds use world-space pixel coordinates. For example, a 60 × 45 map using 32 px tiles has a nominal size of 1920 × 1440 px, so its camera rectangle can be set to `Rect2(0, 0, 1920, 1440)`.

## Map transitions

Reusable transition scene: `world/objects/doors/map_transition.tscn`

Place an instance at a doorway or route exit, then set:

- `destination_map`: the destination map PackedScene.
- `destination_spawn`: the ID suffix of the destination Marker2D.

For example, destination spawn ID `north_gate` requires a Marker2D named `Spawn_north_gate` in the destination map.

The transition Area2D detects the player group and asks SceneManager to fade out, swap maps, reposition the persistent player, update camera limits, and fade in.

## Save manager usage

Call `SaveManager.save_game(0)` to save the current GameState and player position/facing direction.

Call `SaveManager.load_game(0)` after the destination map and player exist. This first version is a foundation only; it does not yet save party, inventory, Aevon data, settings, or multiplayer state.

## Important implementation notes

- The project has not yet been run in the Godot editor after these files were added. Open the project and check the debugger before building on top of this foundation.
- The current main scene has no map loaded yet. The player and camera are present; map transitions become testable once two map scenes with spawn markers have been created.
- Collision shapes on maps must use collision layer 1 to block the player.
