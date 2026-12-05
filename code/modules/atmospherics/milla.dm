/turf/simulated/var/datum/gas_mixture/milla_planet_air

/turf/simulated/var/tmp/milla_epoch = 0
/turf/simulated/var/tmp/milla_watch_temperature
/turf/simulated/var/tmp/milla_watch_ignition
/atom/movable/var/tmp/milla_push_epoch

// Gameplay reads the last published frame. A tile requested during publication
// can fetch its own result before the budgeted background drain reaches it.
/datum/controller/subsystem/air
	var/list/milla_dirty = list()
	var/list/milla_protected = list()
	var/list/milla_rows = list()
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
	var/list/fields = list(num2text(mix.temperature, 20))
	for(var/g in mix.gas)
		fields += "[milla_gas_indices[g]]:[num2text(mix.gas[g], 20)]"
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
		milla_queue("[key] F [milla_mixture(T.return_air())]")
		return
	if(!S.air)
		S.make_air()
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
			milla_queue("[N.milla_key()] F [milla_mixture(N.return_air())]")
	var/area/A = S.loc
	milla_queue("[key] M [S.milla_ignition()] [A.has_gravity() ? 1 : 0] [jointext(ports, " ")] [milla_mixture(S.air)]")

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
	var/list/visuals = list(CARBON_LIFEFORM_FIRE_RESISTANCE, FOGGING_TEMPERATURE)
	for(var/i in 1 to length(milla_gases))
		var/g = milla_gases[i]
		milla_gas_indices[g] = i - 1
		visuals += isnull(gas_data.overlay_limit[g]) ? -1 : gas_data.overlay_limit[g]
		heats += "[num2text(gas_data.specific_heat[g], 20)]:[gas_data.flags[g] & (XGM_GAS_FUEL | XGM_GAS_OXIDIZER)]"
	milla_call("init", "[milla_gas_indices[GAS_CO2]] [PHORON_FLASHPOINT] [FIRE_REACTION_OXIDIZER_AMOUNT / FIRE_REACTION_FUEL_AMOUNT] [FIRE_GAS_MIN_BURNRATE] [jointext(heats, " ")]")
	milla_call("visuals", jointext(visuals, " "))

/datum/controller/subsystem/air/proc/milla_initialize(settle)
	milla_finish()
	milla_setup_registry()
	milla_rows.Cut()
	for(var/turf/simulated/T in world)
		if(!(T.blocks_air & AIR_BLOCKED))
			milla_geometry(T)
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
				milla_dirty[T] = TRUE
	milla_flush()
	milla_collect_edits("put")
	milla_call("begin", "[GLOB.vsc.fire_consuption_rate] [num2text(GLOB.vsc.fire_fuel_energy_release, 20)]")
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
	for(var/i = 9, i < length(row), i += 2)
		var/amount = row[i+1]
		mix.gas[milla_gases[row[i]]] = amount
		total += amount
	mix.total_moles = total
	if(T.milla_planet_air && !mix.compare(T.milla_planet_air))
		mix.remove_ratio(0.05)
		var/datum/gas_mixture/makeup = new
		makeup.copy_from(T.milla_planet_air)
		makeup.multiply(0.05)
		mix.merge(makeup)
		milla_dirty[T] = TRUE

/datum/controller/subsystem/air/proc/milla_drain_page()
	var/list/rows = json_decode(milla_call("page"))
	if(!length(rows))
		milla_publishing = FALSE
		milla_frames++
		return
	// Install every mixture in this page before a fire or movement callback
	// can read it. Other pages are still individually accessible in Rust.
	for(var/list/row as anything in rows)
		var/turf/simulated/T = locate(row[1], row[2], row[3])
		if(istype(T) && T.air && T.milla_epoch != milla_epoch)
			milla_install(T, row)
	for(var/list/row as anything in rows)
		var/turf/simulated/T = locate(row[1], row[2], row[3])
		if(!istype(T) || !T.air || T.milla_epoch != milla_epoch)
			continue
		milla_changed++
		if(row[8] || length(T.air.graphic) || milla_dirty[T])
			T.milla_update_effects()
		var/level = row[7]
		if(level > 0 && T.milla_ignition() >= 0)
			if(QDELETED(T.hotspot))
				T.create_fire(level)
			if(!QDELETED(T.hotspot))
				T.hotspot.firelevel = level
				T.hotspot.process()
		else if(level == 0 && !QDELETED(T.hotspot) && T.hotspot.milla_created_epoch != milla_epoch)
			qdel(T.hotspot)
		if(row[6] >= GLOB.vsc.airflow_lightest_pressure && length(T.contents))
			T.milla_push(row[5], row[6])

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
