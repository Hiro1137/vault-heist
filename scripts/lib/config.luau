-- Configuration for Open All Vaults Heist (VISE Luau)
-- All models below were verified inside D:\GTA6.Xbox.v1.0.2.1-CYBERLEEK\levels.rpf.

local CONFIG = {
	-- Default tool pickup point (can be overridden in-game via F7 or menu button,
	-- and is persisted automatically in vise.storage).
	default_pickup = {
		name = "Heist Tool Drop",
		x = -955.0,
		y = -1110.0,
		z = 2.5,
		radius = 3.0,
	},

	-- Verified prop model names & native carried bag hash from live 1.0.2.1 game
	models = {
		bag = "prop_am_con_bag_player_duffle_01a", -- fallback model name
		bag_hash64 = "0xCC8B2EC5037E818D", -- exact native brown crossbody duffel bag hash caught via _GET_FIRST_ENTITY_PED_IS_CARRYING
		drill = "prop_am_tool_blowtorch_01a", -- verified live container-cutting blowtorch (alt: prop_am_ld_bank_drill_01a)
		bank_loot = "0xBD2A16E130122F21", -- REAL native bag-stuffable marked cash entity (passed to _STUFF_ROBBERY_ITEM_FROM_OBJECT)
		bank_loot_alt = "prop_am_com_cash_bundle_bagged_01b",
		bank_loot_cash_a = "prop_am_com_cash_bundle_bagged_01b", -- visible flush cash bundle left
		bank_loot_cash_b = "prop_am_com_cash_bundle_bagged_01b", -- visible flush cash bundle right
		existing_trolley_models = {
			"prop_am_cart_medical_01a",
			"prop_am_com_cash_trolley_01a",
			"prop_am_rob_vault_trolley_01a",
		},
		existing_trolley_top_z = 0.96,
		-- Exact world coords of existing silver trolley (prop_am_cart_medical_01a, guid=0x084638FBEBC5B0B0) across all 16 standard banks
		trolley_map_guid = "0x084638FBEBC5B0B0",
		-- 9 verified zero-clipping native bank-trolley Prop State hashes (43..67 slots, z=1.25 from unnamed_1beda000.pso)
		native_bank_trolley_states = {
			0x4A035959, -- 43 slots
			0x6C541DFA, -- 49 slots
			0x79A2B897, -- 46 slots
			0xF0583BDB, -- 64 slots
			0x8687E838, -- 67 slots
			0xED396306, -- 44 slots
			0xF622A4C6, -- 57 slots
			0x0FDFD840, -- 64 slots
			0xEF965018, -- 51 slots
		},
		known_trolley_pos = {
			["1389c9010_1"] = { x = -729.31, y = -155.99, z = 2.00 }, -- Fleeca Bank (dn20)
			["138b7b010_1"] = { x = -605.97, y = -296.15, z = 2.45 }, -- Lombank (dn27)
			["13f306010_1"] = { x = -951.80, y = -1089.10, z = 1.64 }, -- Fleeca Bank (ds09)
			["13f530010_1"] = { x = -1292.81, y = -1682.92, z = 2.98 }, -- Fleeca Bank (ds22)
			["13f59c010_1"] = { x = -1323.85, y = -1789.92, z = 3.01 }, -- Lombank (ds26)
			["16b450010_1"] = { x = 1515.25, y = 1827.61, z = 4.92 }, -- Fleeca Bank (nb23)
			["186564010_1"] = { x = 1761.92, y = 1309.61, z = 2.85 }, -- Lombank (sb47_1)
			["186596010_1"] = { x = 1786.06, y = 1170.48, z = 3.09 }, -- ShoreFront Bank (sb47_2)
			["18ac09010_1"] = { x = 1625.79, y = 43.60, z = 2.16 }, -- Lombank (sb31)
			["18ac87010_1"] = { x = 1703.27, y = 65.54, z = 2.36 }, -- Fleeca Bank (sb32)
			["19733b010_1"] = { x = -1368.35, y = 810.93, z = 3.66 }, -- ShoreFront Bank (sn36)
			["1a0ec8010_1"] = { x = -1744.77, y = -495.18, z = 3.71 }, -- Fleeca Bank (ss29)
			["1b3e5d010_1"] = { x = -6938.70, y = 292.31, z = 13.35 }, -- Bank (tw4_19)
			["1b6aa1010_1"] = { x = -1400.18, y = 2784.74, z = 9.82 }, -- Bank (tw5_07)
			["1ba85e010_1"] = { x = -5053.11, y = -3282.40, z = 2.24 }, -- ShoreFront Bank (tw7_12)
			["fa8a7010_1"] = { x = -371.14, y = 1612.00, z = 1.94 }, -- Lombank (int_bnk1b) #1
			["fa8a7010_2"] = { x = 1393.41, y = 372.64, z = 2.72 }, -- Lombank (int_bnk1b) #2
		},
		-- Vaults without a map-placed silver trolley: spawn a real prop_am_cart_medical_01a in the corner and populate native [F] marked cash
		spawn_native_trolley_pos = {
			["174cc7010_1"] = { x = -288.45, y = 2212.60, z = 2.11, hdg = 0.0 }, -- Jewelry Store (nm01b) back-left corner
		},
		-- Exact center of vault doorway (from MLO portal corners, z + 1.15m)
		known_door_prompt_pos = {
			["1389c9010_1"] = { x = -725.88, y = -157.01, z = 3.15 },
			["138b7b010_1"] = { x = -606.77, y = -292.64, z = 3.59 },
			["13f306010_1"] = { x = -948.02, y = -1089.58, z = 2.79 },
			["13f530010_1"] = { x = -1289.75, y = -1685.41, z = 4.13 },
			["13f59c010_1"] = { x = -1321.61, y = -1793.00, z = 4.16 },
			["16b450010_1"] = { x = 1516.48, y = 1830.70, z = 6.07 },
			["174cc7010_1"] = { x = -285.71, y = 2213.38, z = 3.26 },
			["186564010_1"] = { x = 1758.46, y = 1310.85, z = 4.00 },
			["186596010_1"] = { x = 1786.94, y = 1166.86, z = 4.24 },
			["18ac09010_1"] = { x = 1626.92, y = 40.11, z = 3.31 },
			["18ac87010_1"] = { x = 1704.37, y = 61.89, z = 3.51 },
			["19733b010_1"] = { x = -1365.59, y = 812.36, z = 4.81 },
			["1a0ec8010_1"] = { x = -1741.39, y = -496.84, z = 4.86 },
			["1b3e5d010_1"] = { x = -6939.56, y = 289.08, z = 14.54 },
			["1b6aa1010_1"] = { x = -1398.89, y = 2783.89, z = 10.97 },
			["1ba85e010_1"] = { x = -5053.14, y = -3283.75, z = 3.39 },
			["fa8a7010_1"] = { x = -368.35, y = 1614.56, z = 3.09 },
			["fa8a7010_2"] = { x = 1397.06, y = 371.66, z = 3.86 },
		},
		jewelry_loot = "prop_am_cs_jewel_tray_01a", -- visible jewelry display tray
	},

	-- Use native carry-slot detection instead of manual hip/waist ATTACH_ENTITY_TO_ENTITY
	use_native_carry_bag = true,
	-- Allow drilling any vault door directly with no prerequisite
	require_stash_bag = false,

	-- Attachment offsets for player ped (root/pelvis fallback when bone_id=-1)
	-- +Z = up toward upper back, -Y = behind the torso
	bag_attach = {
		bone_id = 0, -- root/pelvis index; adjust via F4 menu sliders if needed
		ox = 0.0,
		oy = -0.26,
		oz = 0.36,
		rx = 0.0,
		ry = 90.0,
		rz = 0.0,
	},
	drill_attach = {
		bone_id = 0, -- safe root/pelvis index; avoid GTA V placeholder bone IDs
		ox = 0.14,
		oy = 0.03,
		oz = -0.02,
		rx = 0.0,
		ry = 90.0,
		rz = 180.0,
	},

	-- Interaction radii (meters)
	vault_prompt_radius = 12.0,
	door_unlock_radius = 5.0, -- unlocks paired 01a/01b doors together
	loot_pickup_radius = 3.0,
	escape_leave_radius = 40.0,

	-- Non-interference with vanilla armored-truck bank vault robberies:
	-- Never modify game scripts or armored truck spawns; skip any vault whose door
	-- is already open or swinging open (controlled by the vanilla heist flow).
	respect_vanilla_open_vault = true,
	vanilla_open_threshold = 0.05,

	-- Drill / Native Minigame tuning
	minigame = {
		use_native_minigame = true, -- use native GTA VI minigame (0xC52AEB1E) at vault door instead of hold-U thermal bar
		native_minigame_hash = 0xC52AEB1E, -- verified live playable mtype=6 minigame
		native_anchor_model = "0xA8FDF57D9C40EC8C", -- compact solid non-interactable prop_am_phone_desk_02a (alpha=0 + invincible)
		progress_rate = 0.22, -- fallback thermal bar: full drill takes ~4.5 s of active drilling
		heat_rate = 0.34, -- heat gained per second while holding U
		cool_rate = 0.42, -- heat cooled per second while releasing U
		overheat_lock_sec = 2.0, -- jam duration when heat hits 100%
	},

	-- Loot & cooldown (set to 5s during testing; raise to 600 for final release)
	loot_spots_per_site = 3,
	cooldown_seconds = 5,

	-- Vault site IDs confirmed in-game to already contain native [F] marked cash.
	-- Smart mode skips spawning duplicate loot trolleys/prompts at these sites.
	sites_with_native_loot = {
		["18ac09010_1"] = true, -- Lombank (sb31) - confirmed native [F] 带标记的钞票
		["1a0ec8010_1"] = true, -- Fleeca Bank (ss29) - confirmed native [F] 带标记的钞票
		["186596010_1"] = true, -- ShoreFront Bank (sb47_2) - confirmed native [F] 带标记的钞票
	},

	-- Keys (chosen to avoid Suspect bindings.ini: F1/F4/F5/F6/F8/F10, E, F, Backspace)
	key_interact = "U",
	key_set_pickup = "O", -- optional: drop stash bag pickup spot when require_stash_bag = true
	key_abort = "P", -- customizable reset/cancel key (e.g. "P", "K", "F9", or set nil to disable)
	key_debug_tp = nil, -- disabled by default to prevent conflicts

	-- Original heist script / alarm / animation extension hooks.
	-- Native robbery site alarm (SCRIPT::_TRIGGER_ROBBERY_SITE_ALARM) and
	-- VISE::_BANK_CREDIT are wired automatically when resolved at runtime.
	hooks = {
		use_native_robbery_site_alarm = true,
		alarm_delay_min_sec = 10.0, -- random alarm delay range (seconds) after vault opens
		alarm_delay_max_sec = 30.0,
		use_vise_bank_credit = false, -- disabled: use real interactive vault/jewelry loot instead of instant credit
		-- Scenario hashes extracted from 530a87aa.txt (TASK_START_SCENARIO_IN_PLACE_HASH).
		-- Disabled by default until native struct-pointer API exists for PLAY_ENTITY_SCRIPTED_ANIM.
		use_cut_scenario = false,
		cut_scenario_hash = nil,
		use_cut_ptfx_fallback = false,
		cut_soundbank_hash = 0x6F37B583,
		cut_sound_hash = 0xA1524084,
		cut_audio_asset_hash = 0x76AA4CC9,
		cut_anim_dict_shared = 0x10DB3069,
		cut_anim_dict_a = 0x6F2DE9F7,
		cut_anim_dict_b = 0x8F645441,
		cut_interaction_type = 0x113A0446,
		drill_anim_dict = nil,
		drill_anim_name = nil,
		alarm_sound_name = nil,
		alarm_sound_set = nil,
		native_minigame_script_id = nil,
	},
}

return CONFIG
