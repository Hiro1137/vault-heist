# Changelog

[中文](CHANGELOG.md)

## v1.1.4 (2026-12-31)

- Cached each vault's `door_id` (calling `VISE::_DOOR_FIND_NEAREST` only once per vault/stream-in and reusing `O(1)` `VISE::_DOOR_GET_INFO` thereafter) and throttled in-bank door-open checks from `0.35s` to `1.0s`, eliminating recurring `~21ms` `vise-luau` perf hitches inside banks.

## v1.1.3 (2026-12-31)

- Added low-power idle sleep: when roaming more than `50m` away from all vaults with no active jobs, coordinate polling drops to `4 Hz` (~`95%` fewer idle native calls).
- Removed per-tick `GET_ENTITY_HEADING` queries, unused HUD string formatting, redundant anim-dict preloads, and gated debug-only cutting natives behind `debug_logging` (`66%` fewer cutting-poll natives).
- Auto-stops vault door hold polling once the player moves `>45m` away after escaping, and auto-aborts & cleans up the invisible cutting container if the player walks `>18m` away mid-cut.

## v1.1.2 (2026-12-31)

- Added `debug_logging = false` in `config.luau` to disable `vise.log` diagnostic output by default, eliminating log noise and disk I/O hitching.
- Hardened vault prompt lifecycle: throttled `Prompt.exists` checks to `0.5s`, added `1.0s` / `1.5s` retry backoff, and added `15m` attach / `17m` clear hysteresis to stop boundary-jitter micro-hitches at bank entrances.
- Changed auto language detection from 2-second polling to once per session / save reload (triggered when the player ped handle changes).

## v1.1.1 (2026-12-31)

- Added bilingual in-game world prompts (auto-follows game language between `[F] 切割金库` and `[F] CUT VAULT`, customizable in config).
- Clarified VISE installation paths across different runners and added the MIT License and open-source credits.

## v1.1.0 (2026-12-31)

- Upgraded the vault minigame to native blowtorch cutting (with vanilla sparks and audio), skipping the phantom door-pull animation on completion.
- Aligned all 18 vault doors by doorway normal and left/right hinge side, with zero interior debris and no player collision.

## v1.0.0 (2026-12-31)

- Opened 18 enterable vaults across the map (17 banks + 1 jewelry store) with direct `[F]` drilling.
- Added wide-open vault door locking, 10–30 second delayed native alarms, and native silver-trolley `[F]` marked cash.
