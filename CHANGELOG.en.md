# Changelog

[中文](CHANGELOG.md)

## [1.1.0] - 2026-12-31

### Added
- **Native blowtorch vault-cutting minigame**: upgraded the default minigame mode to `mode = "container_cut"`, spawning a scaled (`0.40x`), fully invisible (`alpha = 0`) container entity on `[F] DRILL VAULT` to trigger the vanilla blowtorch cutting animation, sparks, and audio.
- **Exact 18-vault doorway alignment & left/right door auto-offset**: aligns the invisible cutting plane strictly parallel to every vault doorway's MLO Portal inward normal, automatically applying left-hinged (`door_side = "l"`, `-0.25m`, with `-0.30m` for `sn36`) and right-hinged (`door_side = "r"`, `+0.30m`, with `depth = 1.25m` for `tw5_07`) offsets.
- **MLO room binding**: binds the invisible entity to the player's lobby room via `INTERIOR::FORCE_ROOM_FOR_ENTITY`, preventing closed-vault portal culling.
- **Configurable minigame modes**: added `minigame.mode` in `scripts/lib/config.luau` to switch between `"container_cut"`, `"native_tug"` (`0xC52AEB1E` mash minigame), and `"thermal_bar"`.

### Changed & Fixed
- **Zero-debris empty Prop State**: enforces `OBJECT::_FORCE_PROP_STATE(ent, 0xBBD57BED)` (0-slot empty state) so the container never spawns random construction debris inside vaults.
- **Player-passable collision**: bidirectionally disables collision between the player and the invisible entity via `ENTITY::SET_ENTITY_NO_COLLISION_ENTITY` while preserving interaction raycasts.
- **Skip phantom container-door pull**: polls `ENTITY::_IS_ENTITY_FULLY_LOOTED` every `50ms`, sinking/clearing the invisible entity and calling `TASK::CLEAR_PED_TASKS_IMMEDIATELY("h,b,b->", ped, false, true)` on cut completion to seamlessly open and lock the vault door.

### Removed
- Removed all debug UI (debug HUD and `F4` debug menu).
- Removed the legacy `O` hotkey (`key_set_pickup`) and all duffel-bag spawning, pickup, and attachment code.

## [1.0.0] - 2026-12-31

- Initial **Vault Heist** release (VISE single-directory package).
- Opened **18 in-game verified vaults** across the map (17 banks + `Jewelry Store (nm01b)`) with direct `[F] DRILL VAULT` entry and no prerequisites.
- Added the native `mtype=6` mash minigame (`0xC52AEB1E`), wide-open vault door locking, 10–30 second delayed native bank alarms, and 100% native `[F]` marked cash on silver vault trolleys.
