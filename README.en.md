# Vault Heist (VISE Luau)

[中文](README.md)

Removes the vanilla restriction that vaults can only be robbed after an armored truck arrives at certain banks, and opens **18 in-game verified, enterable and rob-able vaults** across the map (17 banks plus 1 `Jewelry Store (nm01b)`).

## Key features

- **No prerequisites, drill immediately**: approaching any vault door automatically shows the native `[F] DRILL VAULT` prompt at the center of the doorway; it hides automatically once the door is open.
- **Native mash minigame**: uses the native `mtype=6` minigame (`0xC52AEB1E`). An invisible, invincible anchor aligns itself to the keypad center and adapts to the player's standing distance; progress advances smoothly from `0%` to `100%`.
- **Vault doors locked open**: once drilled, the door swings open and is locked in the fully open state, so it will not close during escape or when pushed.
- **Native alarm with a random 10–30 second delay**: every non-native bank triggers a real native robbery-site alarm and wanted level through the original robbery-site interface.
- **100% native `[F]` marked cash**:
  - Native banks (`sb31`, `ss29`, `sb47_2`) keep their vanilla loot, only topped up when emptied.
  - The other 14 banks use the engine's native Prop State system to spawn native `[F]` cash on the silver vault trolley with no clipping.
  - `Jewelry Store (nm01b)` dynamically spawns a silver trolley in the southwest corner of the vault and fills it with native `[F]` cash.
- **Clean native visuals**: the debug HUD is hidden by default and there are no extra hotkeys to get in the way; all pinned map entities and temporary anchors are released automatically to prevent crashes.

## Installation

Copy the entire `open_all_vaults` folder into the runner's `packages` directory (it loads automatically with hot reload enabled):

```text
<runner>/native/native/packages/open_all_vaults/
```

## Directory layout

```text
open_all_vaults/
├── vise.mod.json                 # VISE single-directory package manifest (v1.0.0)
├── README.md                     # Chinese documentation
├── README.en.md                  # English documentation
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
| `[R]` (native minigame) | `R` | Mash to advance lock progress |
| **`key_abort` (customizable reset key)** | `"P"` | Cancel the current drill, or reset state and close nearby vault doors (change to any key such as `"K"` / `"F9"`; set to `nil` to disable) |
| `cooldown_seconds` | `5` | Cooldown per vault, in seconds |
| `hooks.alarm_delay_min_sec` / `max_sec` | `10.0` / `30.0` | Random alarm delay range after drilling, in seconds |
| `F4` menu | `F4` | Clear cooldowns, reset heist state, toggle the status HUD as needed |
