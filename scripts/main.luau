-- Open All Vaults Heist (VISE Luau single-folder package)
-- Flow:
--   1. IDLE          -> Go to tool pickup point, press E to grab drill (duffel bag on back)
--   2. HAS_DRILL     -> Go to any of the 31 vault sites (bank / jewelry / special / warehouse)
--   3. DRILLING      -> Hold/release E in thermal drill mini-game to unlock & open vault door(s)
--   4. ALARM_LOOTING -> Alarm + wanted stars trigger; spawn marked cash or jewelry props inside
--   5. ESCAPE        -> Leave vault & lose wanted level to finish payout and start cooldown

local CONFIG = require("@/config")
local VAULT_SITES = require("@/vault_catalog")
local Prompt = require("@/prompt_helpers")

local STATE_IDLE = "IDLE"
local STATE_HAS_DRILL = "HAS_DRILL"
local STATE_DRILLING = "DRILLING"
local STATE_LOOTING = "ALARM_LOOTING"
local STATE_ESCAPE = "ESCAPE"

local state = {
	ready = false,
	phase = STATE_IDLE,
	status = "Initializing...",
	pickup = {
		name = CONFIG.default_pickup.name,
		x = CONFIG.default_pickup.x,
		y = CONFIG.default_pickup.y,
		z = CONFIG.default_pickup.z,
		radius = CONFIG.default_pickup.radius,
	},

	active_site = nil, -- VaultSite currently being drilled / looted
	nearest_site = nil,
	nearest_site_dist = 99999.0,
	dist_to_pickup = 99999.0,

	-- Drill mini-game state
	drill_progress = 0.0,
	drill_heat = 0.0,
	overheat_timer = 0.0,

	-- Spawned props / loot state
	ground_bag_entity = nil,
	ground_bag_prompt = nil,
	vault_prompt = nil,
	vault_prompt_site_id = nil,
	vault_prompt_door_open = false,
	vault_prompt_door_open_site_id = nil,
	vault_prompt_door_open_poll = 0.0,
	held_open_doors = {}, -- { door_id_str } kept open during ALARM_LOOTING
	held_open_locked = {}, -- { [door_id_str] = true } once locked wide open
	last_door_hold_poll = 0.0,
	bag_entity = nil,
	bag_attached = false,
	drill_entity = nil,
	cut_ptfx_handle = nil,
	cut_ptfx_started = false,
	cut_ptfx_elapsed = 0.0,
	cut_ptfx_last_log = 0.0,
	cut_fx_asset_requested = false,
	cut_anim_started = false,
	cut_soundbank_id = nil,
	cut_sound_id = nil,
	cut_sound_started = false,
	pending_spawns = {}, -- { { req_id, kind ("ground_bag" | "bag" | "loot"), model, loot_index, elapsed } }
	loot_items = {}, -- { { x, y, z, entity, prompt, collected, value, label } }
	spawned_trolleys = {}, -- { [site_id] = entity_handle }
	total_collected = 0,
	lifetime_earnings = 0,
	cooldowns = {}, -- site_id -> os.time() expiry (unix seconds)

	-- Thread-safe UI/command queue (never call vise.native.call from UI callbacks)
	pending_action = nil, -- "reset" | "clear_cooldowns"
	show_hud = false,
	elapsed_sec = 0.0,
	last_wanted_poll = 0.0,
	current_wanted = 0,
	alarm_pending = false,
	alarm_fire_at = 0.0,
	alarm_site = nil :: any,
}

local function log_msg(msg: string)
	vise.log("[open_all_vaults] " .. msg)
end

local function dist3(ax: number, ay: number, az: number, bx: number, by: number, bz: number): number
	local dx = ax - bx
	local dy = ay - by
	local dz = az - bz
	return math.sqrt(dx * dx + dy * dy + dz * dz)
end

local function is_nonzero_id(id: any): boolean
	if type(id) ~= "string" then
		return false
	end
	return id ~= "" and id ~= "0x0000000000000000" and id ~= "0x0"
end

local function load_persisted()
	local saved_pickup = vise.storage.get("pickup")
	if type(saved_pickup) == "table" and type(saved_pickup.x) == "number" then
		state.pickup.x = saved_pickup.x
		state.pickup.y = saved_pickup.y
		state.pickup.z = saved_pickup.z
	end
	local saved_earn = vise.storage.get("lifetime_earnings")
	if type(saved_earn) == "number" then
		state.lifetime_earnings = saved_earn
	end
	local saved_cd = vise.storage.get("cooldowns")
	if type(saved_cd) == "table" then
		state.cooldowns = saved_cd
	end
end

local function save_pickup()
	vise.storage.set("pickup", {
		x = state.pickup.x,
		y = state.pickup.y,
		z = state.pickup.z,
	})
end

local function save_cooldowns()
	vise.storage.set("cooldowns", state.cooldowns)
end

local function save_earnings()
	vise.storage.set("lifetime_earnings", state.lifetime_earnings)
end

local function is_on_cooldown(site_id: string): (boolean, number)
	local rem = state.cooldowns[site_id]
	if type(rem) ~= "number" or rem <= 0 then
		state.cooldowns[site_id] = nil
		return false, 0
	end
	return true, math.ceil(rem)
end

local function tick_cooldowns(dt: number)
	local changed = false
	for id, rem in pairs(state.cooldowns) do
		if type(rem) == "number" then
			local next_rem = rem - dt
			if next_rem <= 0 then
				state.cooldowns[id] = nil
				changed = true
			else
				state.cooldowns[id] = next_rem
			end
		end
	end
	if changed then
		save_cooldowns()
	end
end

local function get_player()
	local ok_ped, ped = pcall(vise.native.call, "PLAYER::PLAYER_PED_ID", "->h")
	if not ok_ped or not ped then
		return nil, false, 0, 0, 0, 0
	end
	local ok_pos, x, y, z = pcall(vise.native.call, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", ped, true)
	if not ok_pos or type(x) ~= "number" then
		return ped, false, 0, 0, 0, 0
	end
	local ok_h, hdg = pcall(vise.native.call, "ENTITY::GET_ENTITY_HEADING", "h->f32", ped)
	return ped, true, x, y, z, (ok_h and type(hdg) == "number") and hdg or 0.0
end

local SPAWN_STATE_PENDING = 1
local SPAWN_STATE_READY = 2
local SPAWN_STATE_FAILED = 3

local function delete_prop(handle: any, was_attached: boolean?)
	if not handle or not vise.native.handle_valid(handle) then
		return
	end
	if was_attached then
		pcall(vise.native.call, "PED::DETACH_CARRIABLE_ENTITY", "h,b,b->", handle, true, true)
		pcall(vise.native.call, "ENTITY::DETACH_ENTITY", "h,b,b->", handle, true, true)
	end
	pcall(vise.native.call, "ENTITY::SET_ENTITY_VISIBLE", "h,b,b->", handle, false, false)
	pcall(vise.native.call, "ENTITY::SET_ENTITY_COLLISION", "h,b,b->", handle, false, false)
end

local function release_spawn_req(req_id: number)
	if req_id and req_id > 0 and vise.native.resolve("VISE::_CREATE_RELEASE") ~= nil then
		pcall(vise.native.call, "VISE::_CREATE_RELEASE", "u32->", req_id)
	end
end

local function queue_object_spawn(kind: string, model_name_or_hash: string, x: number, y: number, z: number, loot_index: number?)
	if vise.native.resolve("VISE::_CREATE_OBJECT_TRACKED") == nil or vise.native.resolve("VISE::_CREATE_RESULT") == nil then
		log_msg("Tracked object spawn API unavailable; skipping " .. model_name_or_hash)
		return nil
	end
	-- Support direct 64-bit hex hash (e.g. "0xCC8B2EC5037E818D") or name via vise.mm3_64
	local model_hash = model_name_or_hash
	if string.sub(model_name_or_hash, 1, 2) ~= "0x" and string.sub(model_name_or_hash, 1, 2) ~= "0X" then
		model_hash = vise.mm3_64(model_name_or_hash)
	end
	local ok, req_id = pcall(
		vise.native.call,
		"VISE::_CREATE_OBJECT_TRACKED",
		"u64,v3,b->u32",
		model_hash,
		x,
		y,
		z,
		false
	)
	if ok and type(req_id) == "number" and req_id ~= 0 then
		table.insert(state.pending_spawns, {
			req_id = req_id,
			kind = kind,
			model = model_name_or_hash,
			loot_index = loot_index,
			elapsed = 0.0,
		})
		log_msg(string.format("Queued %s '%s' (req=%d)", kind, model_name_or_hash, req_id))
		return req_id
	end
	log_msg(string.format("Spawn refused for %s '%s' (ok=%s, req=%s)", kind, model_name_or_hash, tostring(ok), tostring(req_id)))
	return nil
end

local function attach_bag_handle_to_player(bag: any, ped: any)
	if not ped or not vise.native.handle_valid(ped) or not vise.native.handle_valid(bag) then
		return
	end
	local bone = CONFIG.bag_attach.bone_id
	local a = CONFIG.bag_attach
	local ok_att = pcall(
		vise.native.call,
		"ENTITY::ATTACH_ENTITY_TO_ENTITY",
		"h,h,i32,v3,v3,b,b,b,b,i32,b->",
		bag,
		ped,
		bone,
		a.ox,
		a.oy,
		a.oz,
		a.rx,
		a.ry,
		a.rz,
		true,
		true,
		false,
		true,
		1,
		true
	)
	state.bag_entity = bag
	state.bag_attached = ok_att == true
	log_msg(
		string.format(
			"Bag attached (bone=%d pos=%.2f,%.2f,%.2f rot=%.1f,%.1f,%.1f ok=%s)",
			bone,
			a.ox,
			a.oy,
			a.oz,
			a.rx,
			a.ry,
			a.rz,
			tostring(ok_att)
		)
	)
end

local function clear_ground_bag_prop()
	if state.ground_bag_prompt then
		Prompt.remove(state.ground_bag_prompt)
		state.ground_bag_prompt = nil
	end
	delete_prop(state.ground_bag_entity, false)
	state.ground_bag_entity = nil
end

local function spawn_ground_pickup_bag(px: number, py: number, pz: number)
	clear_ground_bag_prop()
	local ground_z = pz - 0.85
	state.pickup.x = math.floor(px * 100 + 0.5) / 100
	state.pickup.y = math.floor(py * 100 + 0.5) / 100
	state.pickup.z = math.floor(pz * 100 + 0.5) / 100
	save_pickup()
	local bag_target = (CONFIG.use_native_carry_bag and CONFIG.models.bag_hash64) or CONFIG.models.bag
	queue_object_spawn("ground_bag", bag_target, px, py, ground_z, nil)
	state.status = string.format("Bag dropped at (%.1f, %.1f) - Press [F/%s] to pick up", state.pickup.x, state.pickup.y, CONFIG.key_interact)
	log_msg(string.format("Ground pickup bag spawned (%s) at (%.2f, %.2f, %.2f)", bag_target, px, py, ground_z))
end

local function attach_bag_to_player(ped: any, px: number, py: number, pz: number)
	if CONFIG.use_native_carry_bag then
		-- Avoid manual waist/hip ATTACH_ENTITY_TO_ENTITY; keep native shoulder carry clean.
		local ok_cs, is_carrying = pcall(vise.native.call, "ENTITY::_GET_IS_CARRYING_SOMETHING", "h->b", ped)
		log_msg(string.format("Using native carry bag (already_carrying=%s ok=%s)", tostring(is_carrying), tostring(ok_cs)))
		return
	end
	delete_prop(state.bag_entity, state.bag_attached)
	state.bag_entity = nil
	state.bag_attached = false
	if not ped then
		return
	end
	queue_object_spawn("bag", CONFIG.models.bag, px, py, pz + 0.5, nil)
end

local function poll_pending_spawns(dt: number, ped: any)
	if #state.pending_spawns == 0 then
		return
	end
	local i = 1
	while i <= #state.pending_spawns do
		local entry = state.pending_spawns[i]
		entry.elapsed += dt
		local ok, res_state, handle = pcall(vise.native.call, "VISE::_CREATE_RESULT", "u32->i32,h", entry.req_id)
		if not ok then
			release_spawn_req(entry.req_id)
			table.remove(state.pending_spawns, i)
		elseif res_state == SPAWN_STATE_PENDING then
			if entry.elapsed > 15.0 then
				log_msg(string.format("Spawn timed out for %s '%s' (req=%d)", entry.kind, entry.model, entry.req_id))
				release_spawn_req(entry.req_id)
				table.remove(state.pending_spawns, i)
			else
				i += 1
			end
		elseif res_state == SPAWN_STATE_READY then
			release_spawn_req(entry.req_id)
			table.remove(state.pending_spawns, i)
			local valid = vise.native.handle_valid(handle)
			log_msg(string.format("Spawn READY: %s '%s' (handle_valid=%s)", entry.kind, entry.model, tostring(valid)))
			if valid then
				if entry.kind == "ground_bag" then
					state.ground_bag_entity = handle
					pcall(vise.native.call, "OBJECT::PLACE_OBJECT_ON_GROUND_PROPERLY", "h->", handle)
					local ok_p1 = pcall(vise.native.call, "ENTITY::_SET_PORTABLE_ENTITY_CARRY_ENABLED", "h,b->", handle, true)
					local ok_p2 = pcall(vise.native.call, "ENTITY::_SET_ENTITY_CARRIABLE_FLAG", "h,u64,b->", handle, 1, true)
					local ok_p3 = pcall(vise.native.call, "OBJECT::_SET_ENTITY_PICKUP_REGISTERED", "h,b->", handle, true)
					local ok_p4 = pcall(vise.native.call, "ENTITY::_SET_ENTITY_CARRYING_FLAG", "h,u64,b->", handle, 1, true)
					log_msg(string.format("Stash bag flags: portable=%s carriable=%s pickup_reg=%s carrying_flag=%s", tostring(ok_p1), tostring(ok_p2), tostring(ok_p3), tostring(ok_p4)))
				elseif entry.kind == "bag" then
					attach_bag_handle_to_player(handle, ped)
				elseif entry.kind == "drill" then
					if ped and vise.native.handle_valid(ped) then
						local a = CONFIG.drill_attach
						pcall(
							vise.native.call,
							"ENTITY::ATTACH_ENTITY_TO_ENTITY",
							"h,h,i32,v3,v3,b,b,b,b,i32,b->",
							handle,
							ped,
							a.bone_id,
							a.ox,
							a.oy,
							a.oz,
							a.rx,
							a.ry,
							a.rz,
							true,
							true,
							false,
							true,
							1,
							true
						)
					end
					state.drill_entity = handle
					log_msg("Blowtorch prop attached to hand")
				elseif entry.kind == "loot_deco" and entry.loot_index and state.loot_items[entry.loot_index] then
					local item = state.loot_items[entry.loot_index]
					if item.collected then
						delete_prop(handle, false)
					else
						item.extra_entities = item.extra_entities or {}
						table.insert(item.extra_entities, handle)
						pcall(vise.native.call, "ENTITY::SET_ENTITY_VISIBLE", "h,b,b->", handle, true, false)
					end
				elseif entry.kind == "loot" and entry.loot_index and state.loot_items[entry.loot_index] then
					local item = state.loot_items[entry.loot_index]
					item.entity = handle
					if not item.on_trolley then
						pcall(vise.native.call, "OBJECT::PLACE_OBJECT_ON_GROUND_PROPERLY", "h->", handle)
					end
					pcall(vise.native.call, "ENTITY::SET_ENTITY_VISIBLE", "h,b,b->", handle, true, false)
					if item.is_bank and item.on_trolley then
						if CONFIG.models.bank_loot_cash_a then
							queue_object_spawn("loot_deco", CONFIG.models.bank_loot_cash_a, item.x - 0.16, item.y, item.z, entry.loot_index)
						end
						if CONFIG.models.bank_loot_cash_b then
							queue_object_spawn("loot_deco", CONFIG.models.bank_loot_cash_b, item.x + 0.16, item.y, item.z, entry.loot_index)
						end
					elseif item.is_bank and CONFIG.models.bank_loot_cash_a then
						queue_object_spawn("loot_deco", CONFIG.models.bank_loot_cash_a, item.x, item.y, item.z, entry.loot_index)
					end
					if item.prompt then
						Prompt.remove(item.prompt)
						item.prompt = nil
					end
					local ptext = (state.active_site and state.active_site.kind == "jewelry") and "GRAB JEWELRY" or "GRAB MARKED CASH"
					local pz_off = item.on_trolley and 0.15 or 0.85
					local lpid = Prompt.on(handle, ptext, 0.0, 0.0, pz_off)
					if lpid then
						item.prompt = lpid
					end
				end
			end
		else
			log_msg(string.format("Spawn FAILED (state=%s) for %s '%s'", tostring(res_state), entry.kind, entry.model))
			release_spawn_req(entry.req_id)
			table.remove(state.pending_spawns, i)
		end
	end
end

local function stop_cut_audio()
	if state.cut_sound_id and state.cut_sound_id > 0 then
		pcall(vise.native.call, "AUDIO::_AUDIO_SOUNDBANK_SOUND_STOP", "i32->", state.cut_sound_id)
		pcall(vise.native.call, "AUDIO::_AUDIO_SOUNDBANK_SOUND_CLEANUP", "i32->", state.cut_sound_id)
		state.cut_sound_id = nil
	end
	if state.cut_soundbank_id and state.cut_soundbank_id > 0 then
		pcall(vise.native.call, "AUDIO::_AUDIO_SOUNDBANK_CLEANUP", "i32->", state.cut_soundbank_id)
		state.cut_soundbank_id = nil
	end
	state.cut_sound_started = false
end

local function update_cut_audio()
	-- Disabled: AUDIO::_AUDIO_SOUNDBANK_CREATE expects a struct pointer (newobj 0x7fcc in bf544a02),
	-- passing integer 0 causes a native crash/freeze.
	return
end

local function stop_cut_ptfx()
	stop_cut_audio()
	if state.cut_ptfx_handle then
		pcall(vise.native.call, "GRAPHICS::STOP_PARTICLE_FX_LOOPED", "i32->", state.cut_ptfx_handle)
		state.cut_ptfx_handle = nil
	end
	state.cut_ptfx_started = false
	state.cut_ptfx_elapsed = 0.0
	state.cut_ptfx_last_log = 0.0
	state.cut_fx_asset_requested = false
	state.cut_anim_started = false
end

local function start_cut_ptfx_at(x: number, y: number, z: number): boolean
	if state.cut_ptfx_handle then
		pcall(vise.native.call, "GRAPHICS::STOP_PARTICLE_FX_LOOPED", "i32->", state.cut_ptfx_handle)
		state.cut_ptfx_handle = nil
	end
	if not CONFIG.hooks.use_cut_ptfx_fallback then
		return
	end
	local asset = CONFIG.hooks.cut_ptfx_asset_hash
	local fx = CONFIG.hooks.cut_ptfx_effect_coord_a
	if not asset or not fx then
		return false
	end
	local ok_use = pcall(vise.native.call, "GRAPHICS::USE_PARTICLE_FX_ASSET", "u32->", asset)
	local ok, handle = pcall(
		vise.native.call,
		"GRAPHICS::_START_PTFX_LOOPED_AT_COORD",
		"u32,v3,v3,f32,b,b,b,b,i32->i32",
		fx,
		x,
		y,
		z,
		0.0,
		0.0,
		0.0,
		1.0,
		false,
		false,
		false,
		true,
		0
	)
	log_msg(
		string.format(
			"PTFX start attempt fx=0x%08X asset=0x%08X use_ok=%s call_ok=%s handle=%s pos=%.2f,%.2f,%.2f",
			fx,
			asset,
			tostring(ok_use),
			tostring(ok),
			tostring(handle),
			x,
			y,
			z
		)
	)
	if ok and type(handle) == "number" and handle ~= 0 then
		state.cut_ptfx_handle = handle
		state.cut_ptfx_started = true
		pcall(vise.native.call, "GRAPHICS::SET_PARTICLE_FX_LOOPED_EVOLUTION", "i32,u32,f32->", handle, 0x5DCCB711, 1.0)
		return true
	end
	return false
end

local function update_cut_fx(dt: number, px: number, py: number, pz: number, heading_rad: number)
	if not CONFIG.hooks.use_cut_ptfx_fallback then
		return
	end
	local asset = CONFIG.hooks.cut_ptfx_asset_hash
	if not asset then
		return
	end
	if not state.cut_fx_asset_requested then
		local ok_req = pcall(vise.native.call, "STREAMING::REQUEST_NAMED_PTFX_ASSET", "u32->", asset)
		state.cut_fx_asset_requested = true
		log_msg(string.format("Requested PTFX asset 0x%08X (ok=%s)", asset, tostring(ok_req)))
	end
	if state.cut_ptfx_started then
		return
	end
	state.cut_ptfx_elapsed += dt
	local ok_ld, loaded = pcall(vise.native.call, "STREAMING::HAS_NAMED_PTFX_ASSET_LOADED", "u32->b", asset)
	if (ok_ld and loaded == true) or state.cut_ptfx_elapsed >= 1.5 then
		local fx_x = px - math.sin(heading_rad) * 0.75
		local fx_y = py + math.cos(heading_rad) * 0.75
		local fx_z = pz + 0.15
		if state.cut_ptfx_elapsed >= 1.5 and not (ok_ld and loaded == true) then
			log_msg(string.format("PTFX asset 0x%08X still not loaded after %.1fs (ok=%s loaded=%s), trying start anyway", asset, state.cut_ptfx_elapsed, tostring(ok_ld), tostring(loaded)))
		end
		start_cut_ptfx_at(fx_x, fx_y, fx_z)
		if not state.cut_ptfx_started then
			-- Avoid spamming every frame if the effect call failed
			state.cut_ptfx_started = true
		end
	elseif state.cut_ptfx_elapsed - state.cut_ptfx_last_log >= 0.5 then
		state.cut_ptfx_last_log = state.cut_ptfx_elapsed
		pcall(vise.native.call, "STREAMING::REQUEST_NAMED_PTFX_ASSET", "u32->", asset)
		log_msg(string.format("Waiting PTFX asset 0x%08X (%.1fs ok=%s loaded=%s)", asset, state.cut_ptfx_elapsed, tostring(ok_ld), tostring(loaded)))
	end
end

local function start_cut_scenario(ped: any)
	if not CONFIG.hooks.use_cut_scenario or not CONFIG.hooks.cut_scenario_hash then
		return
	end
	if not ped or not vise.native.handle_valid(ped) then
		return
	end
	local sh = CONFIG.hooks.cut_scenario_hash
	local ok, err = pcall(
		vise.native.call,
		"TASK::TASK_START_SCENARIO_IN_PLACE_HASH",
		"h,u32,i32,b,i32,f32,b->",
		ped,
		sh,
		-1,
		false,
		0,
		-1.0,
		false
	)
	state.cut_anim_started = ok == true
	log_msg(string.format("Started cut scenario 0x%08X (ok=%s err=%s)", sh, tostring(ok), tostring(err)))
end

local function stop_cut_scenario(ped: any)
	if state.cut_anim_started and ped and vise.native.handle_valid(ped) then
		pcall(vise.native.call, "TASK::CLEAR_PED_TASKS", "h->", ped)
	end
	state.cut_anim_started = false
end

local function clear_drill_prop()
	stop_cut_ptfx()
	delete_prop(state.drill_entity, true)
	state.drill_entity = nil
end

local function clear_vault_prompt()
	if state.vault_prompt then
		Prompt.remove(state.vault_prompt)
		state.vault_prompt = nil
	end
	state.vault_prompt_site_id = nil
end

local function is_any_door_open_near(x: number, y: number, z: number, radius: number): boolean
	if not CONFIG.respect_vanilla_open_vault then
		return false
	end
	local ok, id = pcall(vise.native.call, "VISE::_DOOR_FIND_NEAREST", "f32,f32,f32,f32->u64", x, y, z, radius)
	if not ok or not is_nonzero_id(id) then
		return false
	end
	local thr = CONFIG.vanilla_open_threshold
	local ok_i, found_i, _flags, open_ratio, target_ratio =
		pcall(vise.native.call, "VISE::_DOOR_GET_INFO", "u64->b,u32,f32,f32", id)
	if ok_i and found_i then
		if (open_ratio or 0) > thr or (target_ratio or 0) > thr then
			return true
		end
	end
	return false
end

local function update_vault_prompt(site, dist: number, px: number, py: number, pz: number)
	if not site or dist > 15.0 then
		clear_vault_prompt()
		return
	end
	local cd = is_on_cooldown(site.id)
	if cd then
		clear_vault_prompt()
		return
	end
	local now = state.elapsed_sec
	if state.vault_prompt_door_open_site_id ~= site.id or (now - state.vault_prompt_door_open_poll) >= 0.35 then
		state.vault_prompt_door_open_site_id = site.id
		state.vault_prompt_door_open_poll = now
		state.vault_prompt_door_open = is_any_door_open_near(site.x, site.y, site.z, 2.5)
	end
	if state.vault_prompt_door_open then
		clear_vault_prompt()
		return
	end
	-- Snap prompt to the exact center of the outer vault door leaf (not the left/right hinge pivot)
	local tx, ty, tz = site.x, site.y, site.z + 1.1
	local key = site.id
	local kdp = CONFIG.models.known_door_prompt_pos and CONFIG.models.known_door_prompt_pos[site.id]
	if kdp then
		tx, ty, tz = kdp.x, kdp.y, kdp.z
		key = site.id .. "_center"
	else
		local ok_n, nid = pcall(vise.native.call, "VISE::_DOOR_FIND_NEAREST", "f32,f32,f32,f32->u64", site.x, site.y, site.z, 3.0)
		if ok_n and is_nonzero_id(nid) then
			local ok_p, found_p, dx, dy, dz = pcall(vise.native.call, "VISE::_DOOR_GET_POS", "u64->b,v3", nid)
			if ok_p and found_p and type(dx) == "number" then
				tx, ty, tz = dx, dy, dz + 1.1
				key = nid
			end
		end
	end
	if state.vault_prompt_site_id == key and state.vault_prompt and Prompt.exists(state.vault_prompt) then
		return
	end
	clear_vault_prompt()
	local pid, perr = Prompt.at(tx, ty, tz, "DRILL VAULT")
	if pid then
		state.vault_prompt = pid
		state.vault_prompt_site_id = key
		local pd = dist3(px, py, pz, tx, ty, tz)
		log_msg(string.format("Vault door prompt attached at %s (key=%s id=%d pos=%.2f,%.2f,%.2f player_dist=%.2f)", site.name, key, pid, tx, ty, tz, pd))
	else
		log_msg("Vault door prompt failed: " .. tostring(perr))
	end
end

local function clear_loot_props()
	for _, item in ipairs(state.loot_items) do
		if item.prompt then
			Prompt.remove(item.prompt)
			item.prompt = nil
		end
		if item.entity then
			delete_prop(item.entity, false)
			item.entity = nil
		end
		if item.extra_entities then
			for _, eh in ipairs(item.extra_entities) do
				delete_prop(eh, false)
			end
			item.extra_entities = nil
		end
	end
	state.loot_items = {}
end

local function clear_bag_prop()
	delete_prop(state.bag_entity, state.bag_attached)
	state.bag_entity = nil
	state.bag_attached = false
end

local function unlock_and_open_doors_near(x: number, y: number, z: number, radius: number): number
	-- Single C++ nearest lookup (fast; avoids 1,250-door Lua loop hitch)
	local matched = {}
	local ok_n, nearest_id = pcall(vise.native.call, "VISE::_DOOR_FIND_NEAREST", "f32,f32,f32,f32->u64", x, y, z, radius)
	if ok_n and is_nonzero_id(nearest_id) then
		table.insert(matched, nearest_id)
	end
	state.held_open_doors = matched
	state.held_open_locked = {}
	state.last_door_hold_poll = 0.0
	for _, id in ipairs(matched) do
		pcall(vise.native.call, "OBJECT::_REQUEST_SET_DOOR_FLAGS", "u64,b,i32,i32,i32->", id, true, 1, 0, 0)
	end
	if #matched > 0 then
		vise.timer.after(200, function()
			for _, id in ipairs(matched) do
				pcall(vise.native.call, "OBJECT::_SET_DOOR_OPEN_RATIO", "u64,f32,b,i32->", id, 1.0, false, 2)
			end
			log_msg(string.format("Opened %d vault door(s) near (%.2f, %.2f, %.2f)", #matched, x, y, z))
		end)
	else
		log_msg(string.format("No streamed vault door found within %.1fm of (%.2f, %.2f, %.2f)", radius, x, y, z))
	end
	return #matched
end

local function maintain_held_open_doors(now: number)
	if #state.held_open_doors == 0 then
		return
	end
	if now - state.last_door_hold_poll < 0.35 then
		return
	end
	state.last_door_hold_poll = now
	for _, id in ipairs(state.held_open_doors) do
		local ok_i, found_i, _flags, open_ratio =
			pcall(vise.native.call, "VISE::_DOOR_GET_INFO", "u64->b,u32,f32,f32", id)
		if ok_i and found_i and type(open_ratio) == "number" then
			if open_ratio >= 0.85 then
				if not state.held_open_locked[id] then
					pcall(vise.native.call, "OBJECT::_REQUEST_SET_DOOR_FLAGS", "u64,b,i32,i32,i32->", id, true, 1, 1, 0)
					state.held_open_locked[id] = true
					log_msg(string.format("Vault door %s locked WIDE OPEN (ratio=%.2f)", id, open_ratio))
				end
			elseif (not state.held_open_locked[id]) or open_ratio < 0.70 then
				-- Door hasn't reached full open or swung back noticeably -> unlock, drive open, and re-lock once wide open
				state.held_open_locked[id] = nil
				pcall(vise.native.call, "OBJECT::_REQUEST_SET_DOOR_FLAGS", "u64,b,i32,i32,i32->", id, true, 1, 0, 0)
				pcall(vise.native.call, "OBJECT::_SET_DOOR_OPEN_RATIO", "u64,f32,b,i32->", id, 1.0, false, 2)
			end
		elseif not state.held_open_locked[id] then
			pcall(vise.native.call, "OBJECT::_SET_DOOR_OPEN_RATIO", "u64,f32,b,i32->", id, 1.0, false, 2)
		end
	end
end

local function clear_held_open_doors()
	state.held_open_doors = {}
	state.held_open_locked = {}
end

local function trigger_alarm_and_wanted(ped: any, site)
	if ped then
		-- GTA VI 1.0.2.1: wanted natives use ped handle ABI (not player index)
		local ok_w = pcall(vise.native.call, "PLAYER::SET_PLAYER_WANTED_LEVEL", "h,i32,b->", ped, site.wanted_level, false)
		log_msg(string.format("Alarm triggered at %s -> wanted=%d (ok=%s)", site.name, site.wanted_level, tostring(ok_w)))
	end
	-- Try original GTA VI robbery-site alarm native (verified ABI: v3,f32,i32,i32->u32 and u32,h->)
	if CONFIG.hooks.use_native_robbery_site_alarm and vise.native.resolve("SCRIPT::_TRIGGER_ROBBERY_SITE_ALARM") ~= nil then
		local ok_site, site_handle = pcall(
			vise.native.call,
			"SCRIPT::_GET_NEAREST_ROBBERY_SITE",
			"v3,f32,i32,i32->u32",
			site.x,
			site.y,
			site.z,
			25.0,
			0,
			0
		)
		if ok_site and type(site_handle) == "number" and site_handle ~= 0 then
			local ok_alarm = pcall(vise.native.call, "SCRIPT::_TRIGGER_ROBBERY_SITE_ALARM", "u32,h->", site_handle, ped)
			log_msg(
				string.format(
					"Native robbery site 0x%08X alarm ok=%s at %s",
					site_handle,
					tostring(ok_alarm),
					site.name
				)
			)
		else
			log_msg(string.format("No active native robbery site handle at %s (ok=%s handle=%s)", site.name, tostring(ok_site), tostring(site_handle)))
		end
	end
	-- Optional explicit soundbank hook if custom sound/set configured
	if CONFIG.hooks.alarm_sound_name and CONFIG.hooks.alarm_sound_set then
		pcall(
			vise.native.call,
			"AUDIO::_AUDIO_SOUNDBANK_SOUND_PLAY",
			"i32,str,str,b->",
			-1,
			CONFIG.hooks.alarm_sound_name,
			CONFIG.hooks.alarm_sound_set,
			true
		)
	end
end

local function find_existing_trolley_near(x: number, y: number, z: number, radius: number): (boolean, number, number, number, string?)
	local models = CONFIG.models.existing_trolley_models
	if not models then
		return false, 0, 0, 0, nil
	end
	for _, mname in ipairs(models) do
		local mhash = vise.mm3_64(mname)
		local ok, obj = pcall(
			vise.native.call,
			"OBJECT::GET_CLOSEST_OBJECT_OF_TYPE",
			"v3,f32,u64,b,b,b->h",
			x,
			y,
			z,
			radius,
			mhash,
			false,
			false,
			false
		)
		if ok and obj and vise.native.handle_valid(obj) then
			local ok_p, tx, ty, tz = pcall(vise.native.call, "ENTITY::GET_ENTITY_COORDS", "h,b->v3", obj, true)
			if ok_p and type(tx) == "number" then
				log_msg(string.format("Found existing trolley '%s' at (%.2f, %.2f, %.2f)", mname, tx, ty, tz))
				return true, tx, ty, tz, mname
			end
		end
	end
	return false, 0, 0, 0, nil
end

local function spawn_vault_loot(site, heading_rad: number)
	clear_loot_props()
	local is_jewelry = (site.kind == "jewelry")
	local model_name = is_jewelry and CONFIG.models.jewelry_loot or CONFIG.models.bank_loot
	local label = is_jewelry and "Stolen Jewelry" or "Marked Cash"
	local n = CONFIG.loot_spots_per_site
	local per_value = math.floor(site.base_payout / n)

	-- For banks, try placing cash directly on top of the existing empty trolley (no new trolley spawned)
	local found_trolley, tx, ty, tz = false, 0, 0, 0
	if not is_jewelry then
		local kt = CONFIG.models.known_trolley_pos and CONFIG.models.known_trolley_pos[site.id]
		if kt then
			found_trolley, tx, ty, tz = true, kt.x, kt.y, kt.z
			log_msg(string.format("Using known trolley coords for %s: (%.2f, %.2f, %.2f)", site.name, tx, ty, tz))
		else
			found_trolley, tx, ty, tz = find_existing_trolley_near(site.x, site.y, site.z, 7.0)
		end
	end

	if found_trolley then
		n = 1
		per_value = site.base_payout
		local top_z = tz + (CONFIG.models.existing_trolley_top_z or 0.88)
		table.insert(state.loot_items, {
			x = tx,
			y = ty,
			z = top_z,
			entity = nil,
			extra_entities = {},
			is_bank = true,
			on_trolley = true,
			prompt = nil,
			collected = false,
			value = per_value,
			label = label,
		})
		queue_object_spawn("loot", model_name, tx, ty, top_z, 1)
		log_msg(string.format("Spawned cash directly on existing trolley at %s (z=%.2f)", site.name, top_z))
		return
	end

	-- Fallback: place loot spots slightly behind/beside the vault entrance
	local fwd_x = -math.sin(heading_rad)
	local fwd_y = math.cos(heading_rad)
	local right_x = math.cos(heading_rad)
	local right_y = math.sin(heading_rad)

	for i = 1, n do
		local lat = (i - (n + 1) * 0.5) * 1.15
		local lx = site.x + fwd_x * 2.2 + right_x * lat
		local ly = site.y + fwd_y * 2.2 + right_y * lat
		local lz = site.z + 0.05
		local item_idx = i
		table.insert(state.loot_items, {
			x = lx,
			y = ly,
			z = lz,
			entity = nil,
			extra_entities = {},
			is_bank = not is_jewelry,
			on_trolley = false,
			prompt = nil,
			collected = false,
			value = per_value,
			label = label,
		})
		-- Stagger spawns by 200ms each to avoid a single-frame streaming hitch
		if i == 1 then
			queue_object_spawn("loot", model_name, lx, ly, lz, item_idx)
		else
			vise.timer.after((i - 1) * 200, function()
				if state.phase == STATE_LOOTING then
					queue_object_spawn("loot", model_name, lx, ly, lz, item_idx)
				end
			end)
		end
	end
	log_msg(string.format("Spawned %d %s spot(s) at %s (model=%s)", n, label, site.name, model_name))
end

local function reset_robbery(reason: string)
	clear_drill_prop()
	clear_loot_props()
	clear_bag_prop()
	clear_ground_bag_prop()
	clear_vault_prompt()
	if not string.find(reason, "ESCAPED", 1, true) then
		clear_held_open_doors()
	end
	state.phase = CONFIG.require_stash_bag and STATE_IDLE or STATE_HAS_DRILL
	state.active_site = nil
	state.drill_progress = 0.0
	state.drill_heat = 0.0
	state.overheat_timer = 0.0
	state.total_collected = 0
	state.alarm_pending = false
	state.alarm_site = nil
	state.status = reason
	log_msg("Reset: " .. reason)
end

local function find_nearest_site(px: number, py: number, pz: number)
	local best = nil
	local best_d = 999999.0
	for _, s in ipairs(VAULT_SITES) do
		local d = dist3(px, py, pz, s.x, s.y, s.z)
		if d < best_d then
			best_d = d
			best = s
		end
	end
	return best, best_d
end

local native_mg = {
	id = 0,
	ent = nil :: any,
	req = 0,
	ready = false,
	last_prog = -1.0,
	base_prog = -1.0,
	heading_deg = 0.0,
}

local function clear_native_minigame()
	if native_mg.id ~= 0 then
		pcall(vise.native.call, "PLAYER::_UNREGISTER_STANDALONE_INTERACTION", "i32->", native_mg.id)
		native_mg.id = 0
	end
	if native_mg.req ~= 0 then
		pcall(vise.native.call, "VISE::_CREATE_RELEASE", "u32->b", native_mg.req)
		native_mg.req = 0
	end
	if native_mg.ent and vise.native.handle_valid(native_mg.ent) then
		local ent = native_mg.ent
		native_mg.ent = nil
		pcall(vise.native.call, "ENTITY::SET_ENTITY_VISIBLE", "h,b,b->", ent, false, false)
		pcall(vise.native.call, "ENTITY::SET_ENTITY_COLLISION", "h,b,b->", ent, false, false)
		delete_prop(ent, false)
	else
		native_mg.ent = nil
	end
	native_mg.ready = false
	native_mg.last_prog = -1.0
	native_mg.base_prog = -1.0
end

local function start_native_minigame(site: any, px: number, py: number, pz: number, heading_rad: number)
	clear_native_minigame()
	-- Align minigame (R) icon with the exact [F] DRILL VAULT doorway center, nudged 0.22m toward player so door collision doesn't occlude LOS
	local dx, dy, dz = site.x, site.y, site.z + 1.15
	local kdp = CONFIG.models.known_door_prompt_pos and CONFIG.models.known_door_prompt_pos[site.id]
	if kdp then
		dx, dy, dz = kdp.x, kdp.y, kdp.z
	end
	local vx, vy = px - dx, py - dy
	local dlen = math.sqrt(vx * vx + vy * vy)
	local tx, ty, tz = dx, dy, dz + 0.30
	if dlen > 0.05 then
		local nudge = math.max(0.22, math.min(0.42, dlen - 0.55))
		tx = dx + (vx / dlen) * nudge
		ty = dy + (vy / dlen) * nudge
	end
	native_mg.heading_deg = (math.deg(heading_rad) + 180.0) % 360.0
	local anchor_model = CONFIG.minigame.native_anchor_model or "0xA8FDF57D9C40EC8C"
	local ok_c, req = pcall(vise.native.call, "VISE::_CREATE_OBJECT_TRACKED", "u64,v3,b->u32", anchor_model, tx, ty, tz, true)
	if ok_c and type(req) == "number" and req ~= 0 then
		native_mg.req = req
		log_msg(string.format("Native minigame 0x%08X anchor queued at (%.2f, %.2f, %.2f) door=(%.2f,%.2f,%.2f) req=%d",
			CONFIG.minigame.native_minigame_hash or 0xC52AEB1E, tx, ty, tz, dx, dy, dz, req))
	else
		log_msg("Native minigame anchor spawn failed -> falling back to thermal bar")
	end
end

local function tick_native_minigame(): boolean
	if native_mg.req ~= 0 then
		local ok_r, st, ent = pcall(vise.native.call, "VISE::_CREATE_RESULT", "u32->i32,h", native_mg.req)
		if ok_r and st == 2 and ent and vise.native.handle_valid(ent) then
			pcall(vise.native.call, "VISE::_CREATE_RELEASE", "u32->b", native_mg.req)
			native_mg.req = 0
			native_mg.ent = ent
			pcall(vise.native.call, "ENTITY::FREEZE_ENTITY_POSITION", "h,b->", ent, true)
			pcall(vise.native.call, "ENTITY::SET_ENTITY_INVINCIBLE", "h,b->", ent, true)
			pcall(vise.native.call, "ENTITY::SET_ENTITY_ALPHA", "h,i32,b->", ent, 0, false)
			local mg_hash = CONFIG.minigame.native_minigame_hash or 0xC52AEB1E
			local ok_reg, id = pcall(
				vise.native.call,
				"PLAYER::_REGISTER_STANDALONE_INTERACTION",
				"u32,v3,h,v3,b,b,i32,b->i32",
				mg_hash,
				0.0,
				0.0,
				0.0,
				ent,
				0.0,
				0.0,
				-0.30,
				true,
				false,
				0,
				false
			)
			if ok_reg and type(id) == "number" and id ~= 0 then
				native_mg.id = id
				pcall(vise.native.call, "PLAYER::_REQUEST_INTERACTION_PRIORITY", "i32,u32->", id, 0x904757EF)
				for _, fl in ipairs({ 0xF9B887A1, 0x832C49A4, 0xA2A940D6, 0xC489216E, 0x22BF81F1 }) do
					pcall(vise.native.call, "PLAYER::_ADD_INTERACTION_OPTION_FLAG", "i32,u32->", id, fl)
				end
				pcall(vise.native.call, "PLAYER::_GRANT_INTERACTION", "i32->", id)
				native_mg.ready = true
				log_msg(string.format("Native minigame 0x%08X registered (id=%d)", mg_hash, id))
			else
				log_msg("Native minigame register failed -> aborting")
				clear_native_minigame()
				return false
			end
		elseif ok_r and st ~= 0 and st ~= 1 then
			pcall(vise.native.call, "VISE::_CREATE_RELEASE", "u32->b", native_mg.req)
			native_mg.req = 0
			return false
		end
		return true
	end

	if native_mg.id ~= 0 then
		local ok_p, prog = pcall(vise.native.call, "PLAYER::_GET_MINIGAME_INTERACTION_PROGRESS", "i32->f32", native_mg.id)
		local ok_done, done = pcall(vise.native.call, "PLAYER::_GET_HAS_INTERACTION_BEEN_COMPLETED", "i32->b", native_mg.id)
		if ok_p and type(prog) == "number" and prog >= 0 then
			if native_mg.base_prog < 0 or prog < native_mg.base_prog then
				native_mg.base_prog = prog
			end
			local span = 1.0 - native_mg.base_prog
			local norm = (span > 0.05) and math.clamp((prog - native_mg.base_prog) / span, 0.0, 1.0) or prog
			state.drill_progress = norm
			if math.abs(prog - native_mg.last_prog) > 0.05 then
				native_mg.last_prog = prog
				log_msg(string.format("Native minigame raw=%.2f display=%.2f (id=%d)", prog, norm, native_mg.id))
			end
		end
		if (ok_done and done) or (ok_p and type(prog) == "number" and prog >= 0.99) then
			state.drill_progress = 1.0
			clear_native_minigame()
		end
		return true
	end
	return false
end

local queue_native_trolley_fill: (site: any, kt: any, heading_rad: number, only_if_looted: boolean) -> ()
local queue_spawned_native_trolley: (site: any, stp: any, heading_rad: number) -> ()

local function update_drill_minigame(dt: number, ped: any, px: number, py: number, pz: number, heading_rad: number)
	if CONFIG.key_abort and vise.input.just_pressed(CONFIG.key_abort) then
		clear_native_minigame()
		stop_cut_scenario(ped)
		clear_drill_prop()
		state.phase = STATE_HAS_DRILL
		state.drill_progress = 0.0
		state.drill_heat = 0.0
		state.overheat_timer = 0.0
		state.status = "Drilling aborted"
		return
	end

	if CONFIG.minigame.use_native_minigame and (native_mg.req ~= 0 or native_mg.id ~= 0) then
		tick_native_minigame()
		state.status = string.format(
			"Native Minigame %s: %d%% ([F] Play | [%s] Cancel)",
			state.active_site and state.active_site.name or "Vault",
			math.floor(state.drill_progress * 100),
			CONFIG.key_abort or "None"
		)
	else
		update_cut_fx(dt, px, py, pz, heading_rad)
		update_cut_audio()

		local mg = CONFIG.minigame
		if state.overheat_timer > 0 then
			state.overheat_timer = math.max(0, state.overheat_timer - dt)
			state.drill_heat = math.max(0, state.drill_heat - mg.cool_rate * 0.8 * dt)
			state.status = string.format("DRILL OVERHEATED! Cooling (%.1fs)", state.overheat_timer)
			return
		end

		local holding = vise.input.is_down(CONFIG.key_interact)
		if holding then
			state.drill_progress = math.min(1.0, state.drill_progress + mg.progress_rate * dt)
			state.drill_heat = math.min(1.0, state.drill_heat + mg.heat_rate * dt)
			if state.drill_heat >= 1.0 then
				state.overheat_timer = mg.overheat_lock_sec
			end
		else
			state.drill_heat = math.max(0, state.drill_heat - mg.cool_rate * dt)
		end

		state.status = string.format(
			"Drilling %s: %d%% | Heat: %d%% (Hold %s)",
			state.active_site and state.active_site.name or "Vault",
			math.floor(state.drill_progress * 100),
			math.floor(state.drill_heat * 100),
			CONFIG.key_interact
		)
	end

	if state.drill_progress >= 1.0 and state.active_site then
		local site = state.active_site
		clear_native_minigame()
		stop_cut_scenario(ped)
		clear_drill_prop()
		if is_any_door_open_near(site.x, site.y, site.z, 2.5) then
			state.phase = STATE_HAS_DRILL
			state.active_site = nil
			state.drill_progress = 0.0
			state.drill_heat = 0.0
			state.status = "Vault already open (vanilla flow active) - skipped"
			log_msg("Skipped " .. site.name .. ": door already opened by vanilla flow")
			return
		end
		unlock_and_open_doors_near(site.x, site.y, site.z, CONFIG.door_unlock_radius)
		local _, hp, ppx, ppy, ppz = get_player()
		if hp and dist3(ppx, ppy, ppz, site.x, site.y, site.z) > 3.0 then
			unlock_and_open_doors_near(ppx, ppy, ppz, 4.0)
		end
		clear_bag_prop()
		local min_d = (CONFIG.hooks and CONFIG.hooks.alarm_delay_min_sec) or 10.0
		local max_d = (CONFIG.hooks and CONFIG.hooks.alarm_delay_max_sec) or 30.0
		if max_d > 0.0 then
			local delay = min_d + math.random() * math.max(0.0, max_d - min_d)
			state.alarm_pending = true
			state.alarm_fire_at = state.elapsed_sec + delay
			state.alarm_site = site
			log_msg(string.format("Scheduled alarm at %s in %.1fs", site.name, delay))
		else
			state.alarm_pending = false
			state.alarm_site = nil
			trigger_alarm_and_wanted(ped, site)
		end
		state.total_collected = 0
		local kt = (site.kind == "bank") and CONFIG.models.known_trolley_pos and CONFIG.models.known_trolley_pos[site.id] or nil
		local stp = CONFIG.models.spawn_native_trolley_pos and CONFIG.models.spawn_native_trolley_pos[site.id] or nil
		local is_native_site = CONFIG.sites_with_native_loot and CONFIG.sites_with_native_loot[site.id]
		if kt and CONFIG.models.native_bank_trolley_states and #CONFIG.models.native_bank_trolley_states > 0 then
			-- Pin the silver trolley (prop_am_cart_medical_01a) and populate native [F] marked cash via Prop State.
			-- For confirmed vanilla-loot banks, only refill if already fully looted.
			state.loot_items = {}
			state.phase = STATE_ESCAPE
			state.status = "VAULT OPEN! Grab native [F] Marked Cash inside, then lose wanted"
			queue_native_trolley_fill(site, kt, heading_rad, is_native_site == true)
		elseif stp and CONFIG.models.native_bank_trolley_states and #CONFIG.models.native_bank_trolley_states > 0 then
			-- Spawn a real silver trolley in the vault corner and populate native [F] marked cash via Prop State.
			state.loot_items = {}
			state.phase = STATE_ESCAPE
			state.status = "VAULT OPEN! Grab native [F] Marked Cash inside, then lose wanted"
			queue_spawned_native_trolley(site, stp, heading_rad)
		elseif is_native_site then
			state.loot_items = {}
			state.phase = STATE_ESCAPE
			state.status = "VAULT OPEN! Grab native loot inside, then lose wanted"
			log_msg("Smart mode: skipped duplicate loot spawn at " .. site.name .. " (native loot present)")
		else
			spawn_vault_loot(site, heading_rad)
			state.phase = STATE_LOOTING
			state.status = string.format("VAULT OPEN! Grab %s (%s)", site.kind == "jewelry" and "Jewelry" or "Marked Cash", CONFIG.key_interact)
		end
	end
end

local function update_looting(px: number, py: number, pz: number, ped: any)
	local remaining = 0
	local near_item = nil
	local force_grab = false
	for _, item in ipairs(state.loot_items) do
		if not item.collected then
			remaining += 1
			if item.prompt and Prompt.pressed(item.prompt) then
				near_item = item
				force_grab = true
			elseif dist3(px, py, pz, item.x, item.y, item.z) <= CONFIG.loot_pickup_radius then
				near_item = item
			end
		end
	end

	if near_item and (force_grab or vise.input.just_pressed(CONFIG.key_interact)) then
		near_item.collected = true
		if near_item.prompt then
			Prompt.remove(near_item.prompt)
			near_item.prompt = nil
		end
		if near_item.entity and vise.native.handle_valid(near_item.entity) then
			local stuff_ent = near_item.entity
			near_item.entity = nil
			if ped then
				local ok_stuff = pcall(vise.native.call, "TASK::_STUFF_ROBBERY_ITEM_FROM_OBJECT", "h,h->", ped, stuff_ent)
				log_msg(string.format("STUFF_ROBBERY_ITEM_FROM_OBJECT ok=%s (%s)", tostring(ok_stuff), near_item.label))
			end
			-- Delay hiding the real robbery entity by 1.5s so the async stuff-into-bag task completes cleanly
			vise.timer.after(1500, function()
				delete_prop(stuff_ent, false)
			end)
		end
		if near_item.extra_entities then
			local extras = near_item.extra_entities
			near_item.extra_entities = nil
			vise.timer.after(400, function()
				for _, eh in ipairs(extras) do
					delete_prop(eh, false)
				end
			end)
		end
		-- Cancel any still-pending loot/loot_deco spawns so nothing pops in after grabbing
		local idx_keep = 1
		while idx_keep <= #state.pending_spawns do
			local pe = state.pending_spawns[idx_keep]
			if pe.kind == "loot_deco" and state.loot_items[pe.loot_index] == near_item then
				release_spawn_req(pe.req_id)
				table.remove(state.pending_spawns, idx_keep)
			else
				idx_keep += 1
			end
		end
		state.total_collected += near_item.value
		remaining -= 1
		log_msg(string.format("Collected %s (+$%d, total=$%d)", near_item.label, near_item.value, state.total_collected))
	end

	if remaining == 0 then
		state.phase = STATE_ESCAPE
		state.status = string.format("Looted $%d! Lose wanted level to finish", state.total_collected)
		return
	end

	if state.active_site and dist3(px, py, pz, state.active_site.x, state.active_site.y, state.active_site.z) >= CONFIG.escape_leave_radius then
		state.phase = STATE_ESCAPE
		state.status = string.format("Escaping with $%d! Lose wanted level", state.total_collected)
		return
	end

	state.status = string.format(
		"Loot %d left | $%d %s",
		remaining,
		state.total_collected,
		near_item and (string.format("[%s] Grab %s", CONFIG.key_interact, near_item.label)) or ""
	)
end

local function update_escape(now: number, ped: any)
	if state.alarm_pending then
		return
	end
	if ped and now - state.last_wanted_poll >= 0.5 then
		state.last_wanted_poll = now
		local ok, wl = pcall(vise.native.call, "PLAYER::GET_PLAYER_WANTED_LEVEL", "h->i32", ped)
		if ok and type(wl) == "number" then
			state.current_wanted = wl
		end
	end

	if state.current_wanted == 0 then
		local earned = state.total_collected
		if earned > 0 and CONFIG.hooks.use_vise_bank_credit and vise.native.resolve("VISE::_BANK_CREDIT") ~= nil then
			local ok_cr = pcall(vise.native.call, "VISE::_BANK_CREDIT", "i64->i64", earned)
			log_msg(string.format("VISE::_BANK_CREDIT +$%d (ok=%s)", earned, tostring(ok_cr)))
		end
		state.lifetime_earnings += earned
		save_earnings()
		if state.active_site then
			state.cooldowns[state.active_site.id] = CONFIG.cooldown_seconds
			save_cooldowns()
		end
		reset_robbery(string.format("ESCAPED! Loot value: $%d (use fence/launder flow)", earned))
	else
		state.status = string.format("ESCAPE! Wanted=%d* | Haul=$%d", state.current_wanted, state.total_collected)
	end
end

local function init()
	load_persisted()
	if not vise.native.available() then
		state.status = "Offline stub (native bridge unavailable)"
		log_msg(state.status)
		return
	end
	state.ready = true
	state.phase = CONFIG.require_stash_bag and STATE_IDLE or STATE_HAS_DRILL
	state.status = CONFIG.require_stash_bag
		and string.format("Ready (%d vault sites) | Pick up stash bag", #VAULT_SITES)
		or string.format("Ready (%d vault sites) | Go to any vault door", #VAULT_SITES)
	log_msg(state.status)
end

local native_trolley_job = {
	active = false,
	mode = "pin", -- "pin" | "spawn"
	pin_id = 0,
	req_id = 0,
	spawn_pos = nil :: any,
	site = nil :: any,
	heading_rad = 0.0,
	only_if_looted = false,
	timer = 0.0,
}

local function pick_native_trolley_state(): number
	local pool = CONFIG.models.native_bank_trolley_states
	local idx = (math.floor(state.elapsed_sec * 1000) % #pool) + 1
	return pool[idx]
end

local function apply_native_trolley_prop_state(cart_h: any, site_name: string)
	local sh = pick_native_trolley_state()
	local ok_cl = pcall(vise.native.call, "OBJECT::_CLEAR_PROP_STATE", "h->", cart_h)
	local ok_fs = pcall(vise.native.call, "OBJECT::_FORCE_PROP_STATE", "h,u32->", cart_h, sh)
	local ok_up = pcall(vise.native.call, "ENTITY::_REQUEST_ENTITY_PROP_STATE_UPDATE", "h,i32,i32,i32->", cart_h, 0, 0, 0)
	log_msg(string.format("Refilled native trolley at %s with PropState 0x%08X (cl=%s fs=%s up=%s)",
		site_name, sh, tostring(ok_cl), tostring(ok_fs), tostring(ok_up)))
end

queue_spawned_native_trolley = function(site: any, stp: any, heading_rad: number)
	local existing = state.spawned_trolleys[site.id]
	if existing and vise.native.handle_valid(existing) then
		apply_native_trolley_prop_state(existing, site.name)
		return
	end
	local guid = CONFIG.models.trolley_map_guid or "0x084638FBEBC5B0B0"
	local ok_c, req = pcall(vise.native.call, "VISE::_CREATE_OBJECT_TRACKED", "u64,v3,b->u32", guid, stp.x, stp.y, stp.z, true)
	if ok_c and type(req) == "number" and req ~= 0 then
		native_trolley_job.active = true
		native_trolley_job.mode = "spawn"
		native_trolley_job.pin_id = 0
		native_trolley_job.req_id = req
		native_trolley_job.spawn_pos = stp
		native_trolley_job.site = site
		native_trolley_job.heading_rad = heading_rad
		native_trolley_job.only_if_looted = false
		native_trolley_job.timer = 0.0
		log_msg(string.format("Queued spawned native trolley at %s (%.2f, %.2f, %.2f) req=%d", site.name, stp.x, stp.y, stp.z, req))
	else
		log_msg(string.format("Spawned native trolley create failed at %s -> fallback loot", site.name))
		spawn_vault_loot(site, heading_rad)
		state.phase = STATE_LOOTING
	end
end

queue_native_trolley_fill = function(site: any, kt: any, heading_rad: number, only_if_looted: boolean)
	if native_trolley_job.pin_id ~= 0 then
		pcall(vise.native.call, "ENTITY::_UNPIN_MAP_ENTITY", "i32->", native_trolley_job.pin_id)
		native_trolley_job.pin_id = 0
	end
	local guid = CONFIG.models.trolley_map_guid or "0x084638FBEBC5B0B0"
	local ok_pin, pin_id = pcall(
		vise.native.call,
		"ENTITY::PIN_CLOSEST_MAP_ENTITY",
		"u64,v3,i32->i32",
		guid,
		kt.x,
		kt.y,
		kt.z,
		5
	)
	if ok_pin and type(pin_id) == "number" and pin_id ~= 0 then
		native_trolley_job.active = true
		native_trolley_job.mode = "pin"
		native_trolley_job.pin_id = pin_id
		native_trolley_job.req_id = 0
		native_trolley_job.spawn_pos = nil
		native_trolley_job.site = site
		native_trolley_job.heading_rad = heading_rad
		native_trolley_job.only_if_looted = only_if_looted
		native_trolley_job.timer = 0.0
		log_msg(string.format("Queued native trolley fill at %s (pin_id=%d only_if_looted=%s)", site.name, pin_id, tostring(only_if_looted)))
	else
		log_msg(string.format("Native trolley pin failed at %s -> fallback loot", site.name))
		if not only_if_looted then
			spawn_vault_loot(site, heading_rad)
			state.phase = STATE_LOOTING
		end
	end
end

local function tick_native_trolley_job(dt: number)
	if not native_trolley_job.active then
		return
	end
	native_trolley_job.timer += dt

	if native_trolley_job.mode == "spawn" then
		if native_trolley_job.req_id == 0 then
			native_trolley_job.active = false
			return
		end
		local ok_r, st, ent = pcall(vise.native.call, "VISE::_CREATE_RESULT", "u32->i32,h", native_trolley_job.req_id)
		if ok_r and st == 2 and ent and vise.native.handle_valid(ent) then
			pcall(vise.native.call, "VISE::_CREATE_RELEASE", "u32->b", native_trolley_job.req_id)
			local s = native_trolley_job.site
			local stp = native_trolley_job.spawn_pos
			native_trolley_job.active = false
			native_trolley_job.req_id = 0
			native_trolley_job.spawn_pos = nil
			native_trolley_job.site = nil
			if stp then
				pcall(vise.native.call, "ENTITY::SET_ENTITY_COORDS_NO_OFFSET", "h,v3,b,b,b,f32->", ent, stp.x, stp.y, stp.z, false, false, false, 0.0)
				pcall(vise.native.call, "ENTITY::SET_ENTITY_HEADING", "h,f32->", ent, stp.hdg or 0.0)
			end
			pcall(vise.native.call, "ENTITY::FREEZE_ENTITY_POSITION", "h,b->", ent, true)
			if s then
				state.spawned_trolleys[s.id] = ent
			end
			apply_native_trolley_prop_state(ent, s and s.name or "?")
		elseif (ok_r and st ~= 0 and st ~= 1) or native_trolley_job.timer > 5.0 then
			pcall(vise.native.call, "VISE::_CREATE_RELEASE", "u32->b", native_trolley_job.req_id)
			local s = native_trolley_job.site
			local hdg = native_trolley_job.heading_rad
			native_trolley_job.active = false
			native_trolley_job.req_id = 0
			native_trolley_job.spawn_pos = nil
			native_trolley_job.site = nil
			log_msg("Spawned native trolley failed/timeout at " .. (s and s.name or "?") .. " -> fallback")
			if s then
				spawn_vault_loot(s, hdg)
				state.phase = STATE_LOOTING
			end
		end
		return
	end

	if native_trolley_job.pin_id == 0 then
		native_trolley_job.active = false
		return
	end
	local ok_isp, is_pinned = pcall(vise.native.call, "ENTITY::IS_MAP_ENTITY_PINNED", "i32->b", native_trolley_job.pin_id)
	if not (ok_isp and is_pinned) then
		if native_trolley_job.timer > 3.5 then
			local pid_to = native_trolley_job.pin_id
			local s = native_trolley_job.site
			local hdg = native_trolley_job.heading_rad
			local oif = native_trolley_job.only_if_looted
			native_trolley_job.active = false
			native_trolley_job.pin_id = 0
			native_trolley_job.site = nil
			pcall(vise.native.call, "ENTITY::_UNPIN_MAP_ENTITY", "i32->", pid_to)
			log_msg("Native trolley pin timeout at " .. (s and s.name or "?") .. " -> fallback")
			if s and not oif then
				spawn_vault_loot(s, hdg)
				state.phase = STATE_LOOTING
			end
		end
		return
	end

	local pid = native_trolley_job.pin_id
	local s = native_trolley_job.site
	local hdg = native_trolley_job.heading_rad
	local oif = native_trolley_job.only_if_looted
	native_trolley_job.active = false
	native_trolley_job.pin_id = 0
	native_trolley_job.site = nil

	local ok_get, cart_h = pcall(vise.native.call, "ENTITY::_GET_PINNED_MAP_ENTITY", "i32->h", pid)
	if not (ok_get and cart_h and vise.native.handle_valid(cart_h)) then
		pcall(vise.native.call, "ENTITY::_UNPIN_MAP_ENTITY", "i32->", pid)
		if s and not oif then
			spawn_vault_loot(s, hdg)
			state.phase = STATE_LOOTING
		end
		return
	end

	if oif then
		local ok_fl, fully_looted = pcall(vise.native.call, "ENTITY::_IS_ENTITY_FULLY_LOOTED", "h->b", cart_h)
		if ok_fl and not fully_looted then
			pcall(vise.native.call, "ENTITY::_UNPIN_MAP_ENTITY", "i32->", pid)
			log_msg("Native trolley at " .. (s and s.name or "?") .. " still has vanilla loot (skipped refill)")
			return
		end
	end

	apply_native_trolley_prop_state(cart_h, s and s.name or "?")
	pcall(vise.native.call, "ENTITY::_UNPIN_MAP_ENTITY", "i32->", pid)
end

vise.on_tick(function(dt_seconds: number)
	local dt = math.min(0.1, math.max(0.0, type(dt_seconds) == "number" and dt_seconds or 0.016))
	state.elapsed_sec += dt
	local now = state.elapsed_sec
	tick_cooldowns(dt)

	if not state.ready then
		return
	end

	local ped, has_pos, px, py, pz, heading = get_player()

	poll_pending_spawns(dt, ped)
	tick_native_trolley_job(dt)
	maintain_held_open_doors(now)
	if state.alarm_pending and now >= state.alarm_fire_at then
		local a_site = state.alarm_site
		state.alarm_pending = false
		state.alarm_site = nil
		if a_site and ped then
			state.current_wanted = a_site.wanted_level or 3
			state.last_wanted_poll = now
			trigger_alarm_and_wanted(ped, a_site)
		end
	end

	-- Handle queued UI / menu actions safely on script tick
	if state.pending_action then
		local act = state.pending_action
		state.pending_action = nil
		if act == "set_pickup" and has_pos then
			clear_vault_prompt()
			spawn_ground_pickup_bag(px, py, pz)
			state.phase = STATE_IDLE
		elseif act == "give_drill" then
			attach_bag_to_player(ped, px, py, pz)
			state.phase = STATE_HAS_DRILL
			state.status = "Heist drill equipped (duffel bag on back)"
		elseif act == "reattach_bag" and state.bag_entity and ped then
			attach_bag_handle_to_player(state.bag_entity, ped)
		elseif act == "force_unlock" and state.nearest_site then
			unlock_and_open_doors_near(state.nearest_site.x, state.nearest_site.y, state.nearest_site.z, CONFIG.door_unlock_radius)
		elseif act == "clear_cooldowns" then
			state.cooldowns = {}
			save_cooldowns()
			state.status = "All vault cooldowns cleared"
			log_msg(state.status)
		elseif act == "reset" then
			reset_robbery("Robbery reset by user")
		end
	end

	if not has_pos then
		return
	end

	if CONFIG.key_abort and vise.input.just_pressed(CONFIG.key_abort) and state.phase ~= STATE_DRILLING then
		reset_robbery("Reset by user (P)")
		state.cooldowns = {}
		save_cooldowns()
		local cx, cy, cz, rad = px, py, pz, 4.0
		if state.nearest_site and state.nearest_site_dist <= 15.0 then
			cx, cy, cz, rad = state.nearest_site.x, state.nearest_site.y, state.nearest_site.z, 3.0
		end
		local ok_cd, cid = pcall(vise.native.call, "VISE::_DOOR_FIND_NEAREST", "f32,f32,f32,f32->u64", cx, cy, cz, rad)
		if ok_cd and is_nonzero_id(cid) then
			pcall(vise.native.call, "OBJECT::_REQUEST_SET_DOOR_FLAGS", "u64,b,i32,i32,i32->", cid, true, 1, 0, 0)
			pcall(vise.native.call, "OBJECT::_SET_DOOR_OPEN_RATIO", "u64,f32,b,i32->", cid, 0.0, true, 0)
			log_msg("Reset vault door CLOSED via P: " .. cid)
		end
	end

	if vise.input.just_pressed(CONFIG.key_set_pickup) then
		clear_vault_prompt()
		spawn_ground_pickup_bag(px, py, pz)
		state.phase = STATE_IDLE
	end

	state.dist_to_pickup = dist3(px, py, pz, state.pickup.x, state.pickup.y, state.pickup.z)
	state.nearest_site, state.nearest_site_dist = find_nearest_site(px, py, pz)

	if state.phase == STATE_IDLE then
		-- Detect when the player picks up the native stash bag (0xCC8B2EC5037E818D)
		local ok_cs, is_carrying = pcall(vise.native.call, "ENTITY::_GET_IS_CARRYING_SOMETHING", "h->b", ped)
		if ok_cs and is_carrying then
			local ok_ce, carried_ent = pcall(vise.native.call, "PED::_GET_FIRST_ENTITY_PED_IS_CARRYING", "h->h", ped)
			if ok_ce and vise.native.handle_valid(carried_ent) then
				state.bag_entity = carried_ent
				state.bag_attached = true
				state.ground_bag_entity = nil
				state.phase = STATE_HAS_DRILL
				state.status = "Stash bag equipped! Go to any vault door"
				log_msg("Detected native stash bag equipped -> HAS_DRILL")
				return
			end
		end
		if state.dist_to_pickup <= state.pickup.radius then
			state.status = "Pick up the stash bag [F] on ground"
		end
	elseif state.phase == STATE_HAS_DRILL then
		local site = state.nearest_site
		update_vault_prompt(site, state.nearest_site_dist, px, py, pz)
		local v_prompt_pressed = false
		if state.vault_prompt and Prompt.pressed(state.vault_prompt) then
			v_prompt_pressed = true
		end
		if site and (v_prompt_pressed or state.nearest_site_dist <= CONFIG.vault_prompt_radius) then
			local cd, rem = is_on_cooldown(site.id)
			if cd then
				state.status = string.format("%s on cooldown (%ds)", site.name, rem)
			else
				state.status = string.format("[%s / Prompt] Drill %s (%s)", CONFIG.key_interact, site.name, site.kind)
				if v_prompt_pressed or vise.input.just_pressed(CONFIG.key_interact) then
					if is_any_door_open_near(site.x, site.y, site.z, 2.5) then
						state.status = site.name .. " already open (vanilla flow active)"
						log_msg("Skipped prompt at " .. site.name .. ": door already open")
					else
						clear_vault_prompt()
						stop_cut_ptfx()
						-- Preload verified container-cutting anim/ptfx assets from bf544a02/530a87aa
						if CONFIG.hooks.cut_ptfx_asset_hash then
							pcall(vise.native.call, "STREAMING::REQUEST_NAMED_PTFX_ASSET", "u32->", CONFIG.hooks.cut_ptfx_asset_hash)
							state.cut_fx_asset_requested = true
						end
						if CONFIG.hooks.cut_anim_dict_shared then
							pcall(vise.native.call, "STREAMING::REQUEST_ANIM_DICT", "u32->", CONFIG.hooks.cut_anim_dict_shared)
						end
						if CONFIG.hooks.cut_anim_dict_a then
							pcall(vise.native.call, "STREAMING::REQUEST_ANIM_DICT", "u32->", CONFIG.hooks.cut_anim_dict_a)
						end
						state.active_site = site
						state.drill_progress = 0.0
						state.drill_heat = 0.0
						state.overheat_timer = 0.0
						state.phase = STATE_DRILLING
						if CONFIG.minigame.use_native_minigame then
							start_native_minigame(site, px, py, pz, heading)
							log_msg("Started native minigame (0xC52AEB1E) at " .. site.name)
						else
							start_cut_scenario(ped)
							log_msg("Started drilling/cutting " .. site.name)
						end
					end
				end
			end
		end
	elseif state.phase == STATE_DRILLING then
		update_drill_minigame(dt, ped, px, py, pz, heading)
	elseif state.phase == STATE_LOOTING then
		update_looting(px, py, pz, ped)
	elseif state.phase == STATE_ESCAPE then
		update_escape(now, ped)
	end
end)

if vise.ui and vise.ui.on_menu then
	vise.ui.on_menu(function()
		vise.ui.text(string.format("Open All Vaults | %d sites | Phase: %s", #VAULT_SITES, state.phase))
		if state.nearest_site then
			vise.ui.text(string.format("Nearest: %s (%.1fm)", state.nearest_site.name, state.nearest_site_dist))
		end
		if vise.ui.button("Clear All Cooldowns") then
			state.pending_action = "clear_cooldowns"
		end
		if vise.ui.button("Reset Robbery State") then
			state.pending_action = "reset"
		end
		if vise.ui.button("Toggle Status HUD") then
			state.show_hud = not state.show_hud
		end
	end)
end

local hud_font_title = nil
local hud_font_body = nil
local hud_font_tried = false

if vise.ui and vise.ui.on_hud then
	vise.ui.on_hud(function()
		if not state.show_hud then
			return
		end
		if not hud_font_tried and vise.ui.load_font then
			hud_font_tried = true
			hud_font_title = vise.ui.load_font("seguisb.ttf", 30)
			hud_font_body = vise.ui.load_font("seguisb.ttf", 24)
			log_msg(string.format("HUD fonts (root): title=%s body=%s", tostring(hud_font_title), tostring(hud_font_body)))
		end
		local x, y, w = 32, 110, 640
		local h = (state.phase == STATE_DRILLING) and 196 or 148
		vise.ui.draw_rect(x, y, w, h, 0.04, 0.07, 0.10, 0.88, 14.0)
		vise.ui.draw_rect(x, y, w, 5, 0.96, 0.68, 0.18, 0.98, 2.5)

		local header = string.format("VAULT HEIST  |  %s", state.phase)
		vise.ui.draw_text(x + 20, y + 16, header, 0.98, 0.82, 0.36, 1.0, hud_font_title)
		vise.ui.draw_text(x + 20, y + 48, state.status, 0.96, 0.96, 0.96, 1.0, hud_font_body)

		local near_line = "Nearest vault: scanning..."
		if state.nearest_site then
			near_line = string.format("Nearest: %s (%.1fm)  |  Bag: %.1fm", state.nearest_site.name, state.nearest_site_dist, state.dist_to_pickup)
		end
		vise.ui.draw_text(x + 20, y + 78, near_line, 0.62, 0.88, 0.96, 1.0, hud_font_body)

		local footer_y = y + 110
		if state.phase == STATE_DRILLING then
			local bar_w = w - 40
			vise.ui.draw_rect(x + 20, y + 110, bar_w, 14, 0.16, 0.20, 0.24, 0.95, 5.0)
			vise.ui.draw_rect(x + 20, y + 110, math.max(4, bar_w * state.drill_progress), 14, 0.22, 0.86, 0.52, 1.0, 5.0)
			vise.ui.draw_rect(x + 20, y + 132, bar_w, 14, 0.16, 0.20, 0.24, 0.95, 5.0)
			vise.ui.draw_rect(x + 20, y + 132, math.max(4, bar_w * state.drill_heat), 14, 0.98, 0.34, 0.24, 1.0, 5.0)
			footer_y = y + 158
		end

		local keys = string.format("[%s] Act  [%s] Reset", CONFIG.key_interact, CONFIG.key_abort or "Off")
		vise.ui.draw_text(x + 20, footer_y, keys, 0.78, 0.82, 0.86, 0.92, hud_font_body)
	end)
end

if type(vise.on_unload) == "function" then
	pcall(vise.on_unload, function(reason: string)
		if reason ~= "shutdown" then
			clear_native_minigame()
			clear_drill_prop()
			clear_loot_props()
			clear_bag_prop()
			clear_ground_bag_prop()
			clear_vault_prompt()
		end
	end)
end

init()
