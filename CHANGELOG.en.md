# Changelog

[中文](CHANGELOG.md)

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
