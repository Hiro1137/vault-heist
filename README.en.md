# Vault Heist

[中文](README.md) | [Changelog](CHANGELOG.en.md)

Removes the vanilla restriction that vaults can only be robbed when an armored truck arrives at specific banks, opening **18 in-game verified vaults** across the map (17 banks + 1 jewelry store) for on-demand cutting and native marked cash looting.

## Requirements (Spoiler-Free)

> [!IMPORTANT]
> This mod reuses the game's native cutting and cash-bagging mechanics directly. It relies on standard story-unlocked tools without modifying vanilla missions or scripts.

- **Runtime**: **VISE `v1.2.2+`** installed and running (tested on `Suspect-Native v3.2.2` + `VISE v1.2.2`).
- **Story Progression Requirements (Spoiler-Free)**:
  - **Cut-Off Tool**: The default cutting mode (`minigame.mode = "container_cut"`) uses the game's native blowtorch cutting interaction and requires a save where the **Cut-Off Tool** has been unlocked through normal story progression. On an earlier save before unlocking it, triggering a vault cut displays the vanilla greyed-out **`REQUIRES CUT-OFF TOOL`** prompt instead of starting the minigame (this is normal vanilla behavior, not a mod bug).
  - **Native Cash Bagging**: Every vault spawns 100% native `[F]` marked cash on the silver trolley. Bagging and carrying cash away follows the game's standard bag/looting availability unlocked naturally through story progression.
- **Early-Save Workaround**: If you want to test opening vaults on an early save before unlocking the Cut-Off Tool, set `minigame.mode = "thermal_bar"` in `scripts/lib/config.luau` (hold backup key `U` for a simple cut), then switch back to `"container_cut"` once unlocked.

## Key Features

- **18 Verified Vaults Across the Map**: Covers 17 banks and 1 jewelry store (`Jewelry Store (nm01b)`). Approaching a closed vault doorway automatically displays the `[F] CUT VAULT` / `[F] 切割金库` prompt (matching your game language) and hides it once open.
- **Native Blowtorch Cutting & Locked-Open Doors**: Triggers the authentic cutting animation, sparks, and audio. Once opened, the vault door stays locked wide open so it never swings shut during escape, while automatically yielding to vanilla armored-truck vault flows.
- **Dynamic Cash & 1-In-Game-Day Gradual Recovery**:
  - Banks with vanilla vault cash (`sb31`, `ss29`, `sb47_2`) preserve their native loot and only refill once emptied.
  - The other 14 banks and the jewelry store automatically spawn 100% native `[F]` marked cash on the vault trolley, weighted across 4 in-game business-hour bands (`sparse` / `low` / `medium` / `high`, with per-site anti-repeat).
  - Robbed vaults gradually replenish over 1 full in-game day (48 real minutes; sleeping forward advances recovery automatically), persisted across reloads and restarts.
- **Delayed Native Alarms**: Triggers real native robbery-site alarms and wanted stars after a random `10–30` second delay.
- **Clean & Lightweight**: No debug HUD, no intrusive hotkeys, zero `vise.log` spam by default, low-frequency idle polling away from vaults, and automatic entity cleanup on unload.

## How to Play

1. Go to any of the 18 verified vaults and press **`[F] CUT VAULT`** (or backup key `U`) at the vault doorway.
2. Complete the native cutting minigame to lock the vault door open, then grab the native **`[F]` marked cash** from the silver trolley during the `10–30` second alarm delay window.
3. Escape the wanted level. To cancel an active cut or reset and close a nearby vault door, press **`P`** (customizable or disableable in config).

## Installation

VISE's install directory depends on your runner (**it is not always under `native/`**). Extract the `packages/` folder from the release zip directly into your **VISE root folder** (the folder containing `vise_core.dll`, `vise.ini`, `plugins/`, and `scripts/`), resulting in:

```text
<VISE-root>/packages/open_all_vaults/vise.mod.json
```

Common runner layouts (see the [official VISE install guide](https://github.com/letilav0/VISE#install-30-seconds) for the full list):

| Runner | Target Path |
| :--- | :--- |
| **Suspect-Native** | `<runner>/native/native/packages/open_all_vaults/` |
| **VODKA / Tequila / ReVIctory / VIctory / Vesper / LARPSLOP, etc.** | `<runner-exe-dir>/packages/open_all_vaults/` |
| **Aura / LarpCity / CNF-Larp / DILIH / Jaxe / Sousa / MiniXS** | `<runner>/engine/packages/open_all_vaults/` or `<runner>/bin/packages/open_all_vaults/` |
| **Kelvaroq / Coroq** | `<VISE-Kelvaroq-dir>/packages/open_all_vaults/` |

## Vault Locations (18 Verified)

<details>
<summary>Click to expand all 18 verified vault regions and coordinates</summary>

| # | Region | Site Name | Type | Coordinates `(X, Y, Z)` |
| :---: | :--- | :--- | :---: | :--- |
| 1 | Capri | Bank (`tw4_19`) | Bank | `(-6939.86, 288.93, 13.39)` |
| 2 | Watson Bay | ShoreFront Bank (`tw7_12`) | Bank | `(-5053.02, -3284.07, 2.24)` |
| 3 | Belville | Bank (`tw5_07`) | Bank | `(-1398.57, 2783.85, 9.82)` |
| 4 | Decor District | Jewelry Store (`nm01b`) | Jewelry | `(-285.57, 2213.08, 2.11)` |
| 5 | Stockyard / Bayside | Lombank (`int_bnk1b`) #1 | Bank | `(-368.02, 1614.50, 1.94)` |
| 6 | Rockridge | ShoreFront Bank (`sn36`) | Bank | `(-1365.47, 812.05, 3.66)` |
| 7 | Downtown North | Fleeca Bank (`dn20`) | Bank | `(-725.89, -157.01, 2.00)` |
| 8 | Downtown South | Lombank (`dn27`) | Bank | `(-606.77, -292.64, 2.44)` |
| 9 | East VCIA / Salton | Fleeca Bank (`ss29`) | Bank | `(-1741.39, -496.84, 3.71)` |
| 10 | Tequesta | Fleeca Bank (`ds09`) | Bank | `(-947.81, -1089.32, 1.64)` |
| 11 | Peacock Bay North | Fleeca Bank (`ds22`) | Bank | `(-1289.75, -1685.41, 2.98)` |
| 12 | Peacock Bay South | Lombank (`ds26`) | Bank | `(-1321.35, -1792.78, 3.01)` |
| 13 | Oldby Island / Washington Beach | Fleeca Bank (`nb23`) | Bank | `(1516.80, 1830.79, 4.92)` |
| 14 | Vice Beach Mid-North | Lombank (`sb47_1`) | Bank | `(1758.33, 1310.55, 2.85)` |
| 15 | Vice Beach Mid | ShoreFront Bank (`sb47_2`) | Bank | `(1786.94, 1166.87, 3.09)` |
| 16 | Ocean Beach West | Lombank (`int_bnk1b`) #2 | Bank | `(1397.19, 371.36, 2.71)` |
| 17 | Ocean Beach SW | Lombank (`sb31`) | Bank | `(1626.92, 40.11, 2.16)` |
| 18 | Ocean Beach SE | Fleeca Bank (`sb32`) | Bank | `(1704.05, 61.78, 2.36)` |

</details>

## Controls & Configuration (`scripts/lib/config.luau`)

| Setting / Key | Default | Description |
| :--- | :---: | :--- |
| `[F]` (native prompt) / `key_interact` | `F` / `"U"` | Start cutting the vault door and grab native marked cash |
| `key_abort` | `"P"` | Cancel an active cut, or reset state and close nearby vault doors (set any key or `nil` to disable) |
| `minigame.mode` | `"container_cut"` | Cutting mode: `"container_cut"` (native blowtorch cut; requires story-unlocked Cut-Off Tool) / `"thermal_bar"` (hold `U` fallback) |
| `prompt_language` | `"auto"` | Prompt language: `"auto"` (follows game language) / `"zh"` / `"en"`; text customizable in `prompts` |
| `cooldown_seconds` | `5` | Per-vault cooldown in seconds |
| `hooks.alarm_delay_min_sec` / `max_sec` | `10.0` / `30.0` | Random alarm delay range after opening, in seconds |
| `models.loot_variation.mode` | `"time_based"` | Cash quantity mode: `"time_based"` (weighted by in-game clock hour) / `"random"` / `"fixed"` (`fixed_tier`) |
| `models.loot_variation.recovery` | `enabled = true` (`2880s`) | Per-vault replenishment over 1 in-game day (48 real minutes; `+120s` per slept game hour), persisted across reloads |
| `models.loot_variation.allow_empty` / `allow_double_trolley` | `false` / `false` | Allow 0-stack empty rolls and experimental second trolley (disabled by default) |
| `debug_logging` | `false` | Diagnostic logging to `vise.log` (disabled by default; enable only when troubleshooting) |

## Troubleshooting

- **`packages/` folder does not exist / creating it manually does nothing**: `packages/` belongs to **VISE (`v1.2+`)**, not the base game directory. Verify **VISE `v1.2.2+`** is installed and active, extract `packages/` into the VISE root folder containing `vise_core.dll` and `vise.ini`, and avoid double-nesting `packages/packages/`.
- **Pressing `[F] CUT VAULT` shows greyed-out `REQUIRES CUT-OFF TOOL`**: Your save has not unlocked the Cut-Off Tool through story progression yet. Continue playing to unlock it, or temporarily switch `minigame.mode` to `"thermal_bar"` in `scripts/lib/config.luau`.
- **Shows `CUT FAILED (CHECK VISE.LOG)`**: Confirm you are running **VISE `v1.2.2+`** and inspect the `[open_all_vaults] ERROR:` entry in `vise.log`.

## Directory Layout

```text
open_all_vaults/
├── vise.mod.json                 # VISE package manifest (v1.2.2)
├── LICENSE                       # MIT License
├── README.md                     # Chinese documentation
├── README.en.md                  # English documentation
├── CHANGELOG.md                  # Chinese changelog
├── CHANGELOG.en.md               # English changelog
└── scripts/
    ├── main.luau                 # Main state machine, native cut, delayed alarm, dynamic trolley cash
    └── lib/
        ├── config.luau           # Keys, mode, cooldown, alarm, and recovery config
        ├── vault_catalog.luau    # 18 verified vault coordinates
        └── prompt_helpers.luau   # Native world interaction prompt wrapper
```

## License & Credits

- Licensed under the [MIT License](LICENSE).
- **[VISE](https://github.com/letilav0/VISE)** (MIT License): Luau scripting runtime, native bridge API, and shared world-prompt helper `scripts/lib/prompt_helpers.luau`.
- **SixNG**: Used for offline doorway portal normal, interior placement, and script index analysis.
