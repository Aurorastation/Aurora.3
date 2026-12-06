/turf/simulated/var/datum/gas_mixture/milla_planet_air

/turf/simulated/var/tmp/milla_epoch = 0
/turf/simulated/var/tmp/milla_registered = FALSE
/turf/simulated/var/tmp/milla_watch_temperature
/turf/simulated/var/tmp/milla_watch_ignition
/turf/simulated/var/tmp/obj/particle_emitter/conducted_heat/milla_heat_particles
/turf/simulated/var/tmp/milla_conducted_heat_direction
/turf/simulated/var/tmp/milla_conducted_heat_until
/atom/movable/var/tmp/milla_push_epoch

// Rust owns each committed frame. DM materializes a tile only for a caller or effect.
/datum/controller/subsystem/air
	var/list/milla_dirty = list()
	var/list/milla_protected = list()
	var/list/milla_rows = list()
	var/list/milla_machine_reads = list()
	var/list/milla_prefetch = list()
	var/list/milla_effect_page
	var/milla_effect_index = 1
	var/milla_effect_total = 0
	var/milla_batch_total = 0
	var/milla_batched_tiles = 0
	var/list/milla_gases
	var/list/milla_gas_indices
	var/milla_library
	var/milla_changed = 0
	var/milla_pending = FALSE
	var/milla_publishing = FALSE
	var/milla_epoch = 0
	var/milla_retries = 0
	var/milla_frames = 0

/datum/controller/subsystem/air/proc/milla_call(operation, data = "")
	var/result = call_ext(milla_library, "milla")(operation, data)
	if(isnull(result) || findtext(result, "ERR ") == 1)
		can_fire = FALSE
		milla_pending = FALSE
		milla_publishing = FALSE
		CRASH("MILLA [operation] failed: [result]")
	return result

/datum/controller/subsystem/air/proc/milla_flush()
	if(length(milla_rows))
		milla_call("put", jointext(milla_rows, "\n"))
		milla_rows.Cut()

/datum/controller/subsystem/air/proc/milla_queue(row)
	milla_rows += row
	if(length(milla_rows) >= 32)
		milla_flush()

/turf/proc/milla_key()
	return "[x],[y],[z]"

/datum/controller/subsystem/air/proc/milla_mixture(datum/gas_mixture/mix)
	return milla_gas_record(mix.temperature, mix.gas)

/datum/controller/subsystem/air/proc/milla_gas_record(temp, list/gases)
	var/list/fields = list(num2text(temp, 20))
	for(var/g in gases)
		fields += "[milla_gas_indices[g]]:[num2text(gases[g], 20)]"
	return jointext(fields, " ")

/turf/simulated/proc/milla_ignition()
	if(fire_protection && world.time < fire_protection + 300)
		return -1
	return !QDELETED(hotspot)

/datum/controller/subsystem/air/proc/milla_geometry(turf/T)
	var/key = T.milla_key()
	var/turf/simulated/S = T
	if(istype(S))
		S.open_directions = 0
	if(T.blocks_air & AIR_BLOCKED)
		milla_queue("[key] X")
		return
	if(!istype(S))
		milla_queue("[key] [milla_reservoir(T)]")
		return
	if(S.milla_registered && S.milla_epoch != milla_epoch)
		S.milla_read_air()
	S.milla_registered = TRUE
	var/list/ports = list()
	for(var/d in GLOB.gzn_check)
		var/turf/N = get_zstep(S, d)
		var/conductivity = N ? milla_face(S, N, d) : 0
		if(conductivity < 1)
			ports += conductivity > 0 && istype(N, /turf/simulated) ? "[conductivity]@[N.milla_key()]" : "-"
			continue
		S.open_directions |= d
		ports += N.milla_key()
		if(!istype(N, /turf/simulated))
			milla_queue("[N.milla_key()] [milla_reservoir(N)]")
	var/area/A = S.loc
	// A newly mapped tile can seed Rust directly from the map.
	var/seed = S.air ? milla_mixture(S.air) : milla_gas_record(S.temperature, S.initial_gas)
	milla_queue("[key] M [S.milla_ignition()] [A.has_gravity() ? 1 : 0] [jointext(ports, " ")] [seed]")
	if(S.milla_planet_air)
		milla_queue("[key] P [milla_mixture(S.milla_planet_air)]")

/datum/controller/subsystem/air/proc/milla_reservoir(turf/T)
	var/mode = istype(T, /turf/space) ? "V" : "F"
	return "[mode] [milla_mixture(T.return_air())]"

/datum/controller/subsystem/air/proc/milla_can_flow(turf/T, turf/N, direction)
	return milla_face(T, N, direction) == 1

/// One denotes a gas port, zero an insulator, intermediate values a heat-only face.
/datum/controller/subsystem/air/proc/milla_face(turf/T, turf/N, direction)
	if((T.blocks_air | N.blocks_air) & AIR_BLOCKED)
		return 0 // Aurora's mapped solid walls are insulating.
	var/conductivity = min(T.milla_obstacle_conductivity(N), N.milla_obstacle_conductivity(T))
	if(conductivity && (direction == UP || direction == DOWN))
		var/turf/upper = direction == UP ? N : T
		if(!(upper.z_flags & ZM_ALLOW_ATMOS))
			conductivity = min(conductivity, upper.milla_deck_conductivity())
	return conductivity

/turf/proc/milla_deck_conductivity()
	return thermal_conductivity

/turf/simulated/floor/milla_deck_conductivity()
	return isnull(flooring?.apply_thermal_conductivity) ? thermal_conductivity : flooring.apply_thermal_conductivity

/turf/proc/milla_obstacle_conductivity(turf/neighbor)
	var/conductivity = 1
	for(var/atom/movable/obstacle in contents)
		switch(obstacle.atmos_canpass)
			if(CANPASS_NEVER)
				return 0
			if(CANPASS_DENSITY)
				if(obstacle.density)
					return 0
			if(CANPASS_PROC)
				if(obstacle.c_airblock(neighbor) & AIR_BLOCKED)
					if(!istype(obstacle, /obj/structure/window))
						return 0
					conductivity = WINDOW_HEAT_TRANSFER_COEFFICIENT
	return conductivity

/datum/controller/subsystem/air/proc/milla_setup_registry()
	milla_library = world.system_type == UNIX ? "./libaurora_milla.so" : "aurora_milla.dll"
	milla_gases = gas_data.gases.Copy()
	milla_gas_indices = list()
	var/list/heats = list()
	var/list/visuals = list(CARBON_LIFEFORM_FIRE_RESISTANCE, FOGGING_TEMPERATURE, ONE_ATMOSPHERE * CELL_VOLUME / (4 * R_IDEAL_GAS_EQUATION))
	for(var/i in 1 to length(milla_gases))
		var/g = milla_gases[i]
		milla_gas_indices[g] = i - 1
		visuals += isnull(gas_data.overlay_limit[g]) ? -1 : gas_data.overlay_limit[g]
		heats += "[num2text(gas_data.specific_heat[g], 20)]:[gas_data.flags[g] & (XGM_GAS_FUEL | XGM_GAS_OXIDIZER)]"
	milla_call("init", "[milla_gas_indices[GAS_CO2]] [PHORON_FLASHPOINT] [FIRE_REACTION_OXIDIZER_AMOUNT / FIRE_REACTION_FUEL_AMOUNT] [FIRE_GAS_MIN_BURNRATE] [jointext(heats, " ")]")
	milla_call("visuals", jointext(visuals, " "))

/datum/controller/subsystem/air/proc/milla_initialize(settle)
	milla_finish()
	if(milla_epoch)
		// Preserve even never-observed tile changes across administrator reinitialization.
		for(var/turf/simulated/T in world)
			if(!(T.blocks_air & AIR_BLOCKED))
				T.milla_read_air()
			CHECK_TICK
	milla_setup_registry()
	milla_rows.Cut()
	for(var/turf/simulated/T in world)
		if(!(T.blocks_air & AIR_BLOCKED))
			milla_geometry(T)
			if(!T.air)
				if(T.temperature >= CARBON_LIFEFORM_FIRE_RESISTANCE || (T.temperature <= FOGGING_TEMPERATURE && length(T.initial_gas)))
					T.make_air()
				else
					for(var/g in T.initial_gas)
						if(!isnull(gas_data.overlay_limit[g]) && T.initial_gas[g] > gas_data.overlay_limit[g])
							T.make_air()
							break
			T.milla_update_effects()
		CHECK_TICK
	milla_flush()
	if(settle)
		milla_frame()
	return SS_INIT_SUCCESS

/datum/controller/subsystem/air/proc/milla_frame(async = FALSE)
	milla_finish()
	milla_begin()
	if(!async)
		milla_finish()

/datum/controller/subsystem/air/proc/milla_begin()
	var/list/geometry = tiles_to_update
	tiles_to_update = list()
	var/list/refresh = list()
	for(var/turf/T as anything in geometry)
		T.needs_air_update = FALSE
		refresh[T] = TRUE
		for(var/d in GLOB.gzn_check)
			var/turf/N = get_zstep(T, d)
			if(istype(N, /turf/simulated))
				refresh[N] = TRUE
	for(var/turf/T as anything in refresh)
		milla_geometry(T)
	for(var/turf/simulated/T as anything in milla_protected)
		if(!istype(T) || T.milla_ignition() != -1)
			milla_protected -= T
			if(istype(T))
				T.milla_read_air()
				milla_dirty[T] = TRUE
	milla_flush()
	milla_collect_edits("put")
	milla_call("begin", "[GLOB.vsc.fire_consuption_rate] [num2text(GLOB.vsc.fire_fuel_energy_release, 20)] [GLOB.vsc.airflow_lightest_pressure]")
	milla_pending = TRUE

/// XGM exposes mutable mixtures even to readers. Save the small gas list on
/// first access so an analyzer read does not upload a tile or wake its neighbors.
/datum/controller/subsystem/air/proc/milla_watch(turf/simulated/T)
	if(!milla_dirty[T])
		milla_dirty[T] = T.air.gas.Copy()
		T.milla_watch_temperature = T.air.temperature
		T.milla_watch_ignition = T.milla_ignition()

/datum/controller/subsystem/air/proc/milla_modified(turf/simulated/T, list/original)
	if(!islist(original) || T.milla_watch_temperature != T.air.temperature || T.milla_watch_ignition != T.milla_ignition() || length(original) != length(T.air.gas))
		return TRUE
	for(var/g in original)
		if(original[g] != T.air.gas[g])
			return TRUE
	return FALSE

/datum/controller/subsystem/air/proc/milla_collect_edits(command)
	var/list/rows = list()
	var/list/dirty = milla_dirty
	milla_dirty = list()
	for(var/turf/simulated/T as anything in dirty)
		if(!istype(T) || !T.air || (T.blocks_air & AIR_BLOCKED) || !milla_modified(T, dirty[T]))
			continue
		rows += "[T.milla_key()] S [T.milla_ignition()] [milla_mixture(T.air)]"
		T.milla_update_effects()
		if(length(rows) >= 32)
			milla_call(command, jointext(rows, "\n"))
			rows.Cut()
	if(length(rows))
		milla_call(command, jointext(rows, "\n"))

/datum/controller/subsystem/air/proc/milla_publish()
	milla_collect_edits("edit")
	if(milla_call("finish") == "retry")
		milla_retries++
		return FALSE
	milla_pending = FALSE
	milla_publishing = TRUE
	milla_epoch++
	milla_changed = 0
	milla_prefetch = milla_machine_reads
	milla_machine_reads = list()
	return TRUE

/// Explicit flush for initialization, reinitialization and deterministic tests.
/datum/controller/subsystem/air/proc/milla_finish()
	while(milla_pending)
		milla_publish()
	while(milla_publishing)
		milla_drain_page()

/datum/controller/subsystem/air/proc/milla_pull(turf/simulated/T)
	var/list/row = json_decode(milla_call("tile", T.milla_key()))
	if(length(row))
		milla_install(T, row)
	else
		T.milla_epoch = milla_epoch

/datum/controller/subsystem/air/proc/milla_install(turf/simulated/T, list/row)
	T.milla_epoch = milla_epoch
	var/datum/gas_mixture/mix = T.air
	mix.temperature = row[4]
	mix.gas.Cut()
	var/total = 0
	for(var/i = 5, i < length(row), i += 2)
		var/amount = row[i+1]
		mix.gas[milla_gases[row[i]]] = amount
		total += amount
	mix.total_moles = total

/// Warm the views actually used by machinery in the last epoch. Any machine that
/// moves, starts up or runs ahead of this slice can still read its tile immediately.
/datum/controller/subsystem/air/proc/milla_prefetch_machines()
	// Bound the response even when every registered gas occurs on every tile.
	var/count = min(32, max(1, round(12000 / (64 + 32 * length(milla_gases)))), length(milla_prefetch))
	var/list/keys = list()
	for(var/i in 1 to count)
		var/turf/simulated/T = milla_prefetch[length(milla_prefetch) - i + 1]
		if(istype(T) && T.air && T.milla_epoch != milla_epoch)
			keys += T.milla_key()
			T.milla_epoch = milla_epoch
	milla_prefetch.Cut(length(milla_prefetch) - count + 1)
	if(!length(keys))
		return
	var/list/rows = json_decode(milla_call("tiles", jointext(keys, " ")))
	milla_batch_total++
	milla_batched_tiles += length(keys)
	for(var/list/row as anything in rows)
		var/turf/simulated/T = locate(row[1], row[2], row[3])
		milla_install(T, row)

/datum/controller/subsystem/air/proc/milla_drain_page(budgeted = FALSE)
	if(length(milla_prefetch))
		milla_prefetch_machines()
		return
	if(!milla_effect_page)
		milla_effect_page = json_decode(milla_call("page"))
		milla_effect_index = 1
		if(!length(milla_effect_page))
			milla_effect_page = null
			milla_publishing = FALSE
			milla_frames++
			return
	while(milla_effect_index <= length(milla_effect_page))
		milla_apply_effect(milla_effect_page[milla_effect_index++])
		if(budgeted && TICK_CHECK)
			return
	milla_effect_page = null

/// Rust can discard unread effects. A page already fetched by DM can also span a turf replacement.
/datum/controller/subsystem/air/proc/milla_discard(turf/T)
	milla_call("discard", T.milla_key())
	var/turf/simulated/S = T
	if(istype(S))
		S.milla_hide_conducted_heat()
	for(var/i = milla_effect_index, i <= length(milla_effect_page), i++)
		var/list/row = milla_effect_page[i]
		if(row[1] == T.x && row[2] == T.y && row[3] == T.z)
			milla_effect_page.Cut(i, i + 1)
			break

/datum/controller/subsystem/air/proc/milla_apply_effect(list/row)
	var/turf/simulated/T = locate(row[1], row[2], row[3])
	if(!istype(T))
		return
	milla_changed++
	milla_effect_total++
	if(row[7])
		T.milla_read_air()
		T.milla_update_effects()
	var/level = row[6]
	if(level > 0 && T.milla_ignition() >= 0)
		if(QDELETED(T.hotspot))
			T.create_fire(level)
		if(!QDELETED(T.hotspot))
			T.hotspot.firelevel = level
			T.hotspot.process()
	else if(level == 0 && !QDELETED(T.hotspot) && T.hotspot.milla_created_epoch != milla_epoch)
		qdel(T.hotspot)
	if(length(row) >= 8 && row[8])
		T.milla_show_conducted_heat(row[8])
	if(row[5] >= GLOB.vsc.airflow_lightest_pressure && length(T.contents))
		T.milla_push(row[4], row[5])

/datum/controller/subsystem/air/proc/milla_apply_mixture(datum/gas_mixture/mix, list/fields, temp_index, gas_start)
	mix.temperature = text2num(fields[temp_index])
	mix.gas.Cut()
	for(var/j in gas_start to length(fields))
		var/pair = fields[j]
		var/colon = findtext(pair, ":")
		var/g = milla_gases[1 + text2num(copytext(pair, 1, colon))]
		mix.gas[g] = text2num(copytext(pair, colon + 1))
	mix.update_values()

/datum/controller/subsystem/air/proc/milla_react_mixture(operation, datum/gas_mixture/mix, rate, energy)
	if(!milla_gases)
		milla_setup_registry()
	var/response = milla_call(operation, "[mix.volume] [num2text(rate, 20)] [num2text(energy, 20)] [milla_mixture(mix)]")
	if(response == "0")
		return 0
	var/list/fields = splittext(response, " ")
	milla_apply_mixture(mix, fields, 2, 3)
	return text2num(fields[1])

/turf/simulated/proc/milla_show_conducted_heat(direction)
	if(!QDELETED(hotspot) || !QDELETED(turf_fire) || !milla_has_conductive_face(direction))
		milla_hide_conducted_heat()
		return
	milla_conducted_heat_direction = direction
	milla_conducted_heat_until = world.time + 2 SECONDS
	if(!is_station_level(z) && SSair.suppress_nonhorizon_temperature_graphics)
		QDEL_NULL(milla_heat_particles)
		return
	if(QDELETED(milla_heat_particles))
		milla_heat_particles = new(src)
	milla_heat_particles.pixel_x = 12 * ((direction == EAST) - (direction == WEST))
	milla_heat_particles.pixel_y = 12 * ((direction == NORTH) - (direction == SOUTH))
	addtimer(CALLBACK(src, PROC_REF(milla_hide_conducted_heat)), 2 SECONDS, TIMER_UNIQUE | TIMER_OVERRIDE)

/turf/simulated/proc/milla_has_conductive_face(direction)
	var/turf/N = get_zstep(src, direction)
	var/conductivity = N ? SSair.milla_face(src, N, direction) : 0
	return conductivity > 0 && conductivity < 1

/turf/simulated/proc/milla_hide_conducted_heat()
	milla_conducted_heat_direction = null
	milla_conducted_heat_until = null
	QDEL_NULL(milla_heat_particles)

/turf/simulated/proc/milla_update_effects()
	if(!air)
		return
	var/list/added = list()
	var/list/removed = list()
	if(air.check_tile_graphic(added, removed))
		update_graphic(added, removed)

/turf/simulated/proc/milla_push(direction, force)
	var/turf/destination = get_zstep(src, direction)
	if(!destination || !SSair.milla_can_flow(src, destination, direction))
		return
	for(var/atom/movable/M in contents)
		if(!M.simulated || M.anchored || istype(M, /obj/effect) || (M.last_airflow == world.time || M.milla_push_epoch == SSair.milla_epoch))
			continue
		if(!M.check_airflow_movable(force) || !M.AirflowCanMove(force))
			continue
		if(direction == UP || direction == DOWN)
			if(!CanZPass(M, direction) || !destination.CanZPass(M, direction))
				continue
		M.milla_push_epoch = SSair.milla_epoch
		M.last_airflow = world.time
		if(M.Move(destination, direction) && ismob(M) && force >= GLOB.vsc.airflow_stun_pressure)
			var/mob/blown = M
			blown.airflow_stun()
