# Changelog

[中文](CHANGELOG.md)

## v1.2.2 (2027-01-02)

- Completely removed the legacy `native_tug` (`0xC52AEB1E`) fallback minigame code, config keys, and documentation references (`main.luau` trimmed by 148 lines); early saves without the Cut-Off Tool keep the vanilla greyed-out `REQUIRES CUT-OFF TOOL` prompt.

## v1.2.1 (2027-01-02)

- Hardened the invisible container cutting minigame with 3-layer spawn resilience: added a `4.0s` stream-in timeout and up to `2` automatic open-spot retries (spawning slightly behind the player in the lobby, scaling to `0.40x`, then teleporting cleanly into the doorway), plus `0.35s` dynamic `FORCE_ROOM_FOR_ENTITY` rebinding to prevent MLO portal culling.
- Fixed silent stalls when container creation fails or an entity becomes invalid (prevented falling through into the headless `thermal_bar` branch): unrecoverable failures now cleanly reset state, write a forced `[open_all_vaults] ERROR:` line to `vise.log` (while keeping normal runs at 0 log lines), and show a 3.5-second native prompt (`CUT FAILED (CHECK VISE.LOG)` / `切割启动失败（请查日志）`); saves without the Cut-Off Tool continue to show the vanilla greyed-out `REQUIRES CUT-OFF TOOL` prompt.
- Performance: `P`-key door reset now reuses the cached vault `door_id` instead of re-scanning the global door pool (`~30ms` hitch avoided) and refreshes the doorway prompt immediately after closing.
- Docs: clarified the Cut-Off Tool story prerequisite for default `"container_cut"` mode and added troubleshooting steps for VISE `packages/` installation in `README.md` / `README.en.md`.

## v1.2.0 (2027-01-01)

- Added **dynamic time-based vault cash variation** (`models.loot_variation`): reads in-game hour via `CLOCK::GET_CLOCK_HOURS` to shift tier weights across 4 business hour bands (late night / morning / afternoon / evening peak) over 10 zero-clipping native trolley Prop States (`sparse` `0x032FAAA9` / `low` 43–46 / `medium` 49–57 / `high` 64–67 stacks), supporting `time_based`, `random`, and `fixed` modes with per-vault anti-repeat stack selection.
- Added **1-in-game-day gradual post-robbery recovery** (`models.loot_variation.recovery`): persists per-vault recovery timers in `vise.storage` over 24 in-game hours (`2880s` / 48 real min) across 5 stages (`0–15%` empty → `15–45%` native sparse → `45–70%` native low → `70–90%` native medium → `>=90%` full normal schedule), automatically advancing `+120s` per jumped in-game hour when sleeping forward.
- Reserved `allow_empty` and experimental `allow_double_trolley` options (both disabled by default) for future expansion.
- Performance: flush recovery storage only on state transitions / unload & shutdown (plus 5-min fallback instead of every `15s`), add `5s` negative-cache backoff for `VISE::_DOOR_FIND_NEAREST` misses with `3.5m` initial radius, and skip the fallback full-pool door scan when cached unlock already succeeded.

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
