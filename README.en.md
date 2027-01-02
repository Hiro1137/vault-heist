# Vault Heist (VISE Luau)

[中文](README.md) | [Changelog](CHANGELOG.en.md)

Removes the vanilla restriction that vaults can only be robbed after an armored truck arrives at certain banks, and opens **18 in-game verified, enterable and rob-able vaults** across the map (17 banks plus 1 `Jewelry Store (nm01b)`).

## Key features

- **Direct vault interaction across the map**: approaching any vault door automatically shows the native `[F] CUT VAULT` prompt at the center of the doorway; it hides automatically once the door is open.
- **Native cutting minigame**: starting a vault cut spawns an invisible, scaled container (`0.40x` scale + dynamic MLO room rebinding + 4s stream-in timeout & open-spot retry) strictly aligned to the doorway's portal normal, triggering the vanilla cutting animation, sparks, and audio; upon completion it clears automatically and opens the vault door.
  - The default `"container_cut"` mode uses the vanilla container cutting interaction, which requires the **Cut-Off Tool** unlocked through story progression; without it, the game shows the vanilla greyed-out `REQUIRES CUT-OFF TOOL` prompt. If you are on an early save without the tool, you can manually change `minigame.mode` to `"native_tug"` in `config.luau` (standalone mash-`R` minigame, no tool required).
- **Vault doors locked open**: once drilled, the door swings open and is locked in the fully open state, so it will not close during escape or when pushed.
- **Native alarm with a random 10–30 second delay**: every non-native bank triggers a real native robbery-site alarm and wanted level through the original robbery-site interface.
- **100% native `[F]` marked cash (random / time-based quantity variation)**:
  - Native banks (`sb31`, `ss29`, `sb47_2`) keep their vanilla loot, only topped up when emptied.
  - The other 14 banks use the engine's native Prop State system to spawn native `[F]` cash on the silver vault trolley with no clipping, with weighted tiers across 4 in-game business hour bands (`sparse` native ultra-low / `low` 43–46 / `medium` 49–57 / `high` 64–67 stacks, anti-repeat per site) plus **1-in-game-day gradual post-robbery recovery** (empty → native sparse → low → medium → full).
  - `Jewelry Store (nm01b)` dynamically spawns a silver trolley in the southwest corner of the vault and fills it with native `[F]` cash.
- **Clean native visuals**: debug UI and extra hotkeys have been completely removed; all pinned map entities and temporary entities are cleaned up automatically to prevent crashes.

## Tested Environment

- **Runner**: `Suspect-Native v3.2.2`
- **VISE**: `v1.2.2` (Native Profile `1.0.2.1`)

## Installation

VISE's install directory varies by runner (**it is not always under `native/`**). Extract the `packages/` folder from the release zip directly into your **VISE root folder** (the folder containing `vise_core.dll`, `vise.ini`, `plugins/`, and `scripts/`), resulting in:

```text
<VISE-root>/packages/open_all_vaults/
```

Common runner layouts (see the [official VISE install guide](https://github.com/letilav0/VISE#install-30-seconds) for the full list):
- **Suspect-Native**: `<runner>/native/native/packages/open_all_vaults/`
- **VODKA / Tequila / ReVIctory / VIctory / Vesper / LARPSLOP, etc.**: `packages/open_all_vaults/` next to the runner executable
- **Aura / LarpCity / CNF-Larp / DILIH / Jaxe / Sousa / MiniXS**: `packages/open_all_vaults/` inside `engine/` or `bin/` (next to the runner executable)
- **Kelvaroq / Coroq**: `packages/open_all_vaults/` inside your extracted `VISE-Kelvaroq` folder

## Troubleshooting

- **`packages/` folder does not exist / creating it does nothing**: `packages/` is a **VISE (`v1.2+`)** folder, not a base game folder. Make sure **VISE `v1.2.2+`** is installed and running first, then extract the zip into your **VISE root folder** (the folder containing `vise_core.dll`, `vise.ini`, and `scripts/`) so the final file path is `<VISE-root>/packages/open_all_vaults/vise.mod.json` (avoid nesting `packages/packages/`).
- **Pressing `[F] CUT VAULT` shows `REQUIRES CUT-OFF TOOL`**: your current save has not unlocked the vanilla Cut-Off Tool yet. To rob vaults on an early save without the tool, change `mode = "container_cut"` to `mode = "native_tug"` in `scripts/lib/config.luau`.
- **Shows `CUT FAILED (CHECK VISE.LOG)`**: make sure you are running VISE `v1.2.2+` and inspect the `[open_all_vaults] ERROR:` line in `vise.log`.

## Directory layout

```text
open_all_vaults/
├── vise.mod.json                 # VISE single-directory package manifest (v1.2.1)
├── LICENSE                       # MIT License
├── README.md                     # Chinese documentation
├── README.en.md                  # English documentation
├── CHANGELOG.md                  # Chinese changelog
├── CHANGELOG.en.md               # English changelog
└── scripts/
    ├── main.luau                 # Main state machine, native minigame, delayed alarm, native trolley cash
    └── lib/
        ├── config.luau           # Key bindings, cooldowns, alarm delay and model configuration
        ├── vault_catalog.luau    # Precise door coordinates for the 18 verified vaults
        └── prompt_helpers.luau   # Native world interaction prompt wrapper
```

## Keys and configuration (`scripts/lib/config.luau`)

| Setting / key | Default | Description |
| :--- | :---: | :--- |
| `[F]` (native prompt) / `key_interact` | `F` / `"U"` | Drill the door and take native marked cash |
| `minigame.mode` | `"container_cut"` | Minigame mode: `"container_cut"` (native invisible blowtorch cut) / `"native_tug"` (mash `R`) / `"thermal_bar"` (hold-key bar) |
| `prompt_language` | `"auto"` | World prompt language: `"auto"` (detected once per load/save reload) / `"zh"` (Chinese) / `"en"` (English); text is customizable in `prompts` |
| `debug_logging` | `false` | Diagnostic logging to `vise.log`: disabled by default to avoid log noise; set `true` only when troubleshooting |
| **`key_abort` (customizable reset key)** | `"P"` | Cancel the current drill, or reset state and close nearby vault doors (change to any key such as `"K"` / `"F9"`; set to `nil` to disable) |
| `cooldown_seconds` | `5` | Cooldown per vault, in seconds |
| `hooks.alarm_delay_min_sec` / `max_sec` | `10.0` / `30.0` | Random alarm delay range after drilling, in seconds |
| `models.loot_variation.mode` | `"time_based"` | Cash quantity variation mode: `"time_based"` (weighted by in-game clock hour, falls back to random if unavailable) / `"random"` / `"fixed"` (`fixed_tier`) |
| `models.loot_variation.allow_empty` / `allow_double_trolley` | `false` / `false` | Allow 0-stack empty rolls and experimental 2nd trolley (both disabled by default); 4 hourly bands are customizable in `time_schedule` |
| `models.loot_variation.recovery` | `enabled = true` (`2880s`) | Per-vault post-robbery recovery: gradually replenishes from `0%` to `100%` over 1 full in-game day (48 real minutes; sleeping forward advances `+120s` per jumped game hour; persisted across reloads) |

## License & Open-Source Credits

- Licensed under the [MIT License](LICENSE).
- **[VISE](https://github.com/letilav0/VISE)** (MIT License): Luau scripting runtime, native bridge API, and the shared world-prompt helper module `scripts/lib/prompt_helpers.luau`.
- **SixNG**: used for offline doorway portal normal, interior placement, and script index analysis.
