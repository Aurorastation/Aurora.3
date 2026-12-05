/turf/simulated/var/datum/gas_mixture/milla_planet_air

// Native tile transport. A frame commits without yielding so machinery can keep
// reading and mutating its local XGM mixture between frames.
/datum/controller/subsystem/air
	var/list/milla_dirty = list()
	var/list/milla_protected = list()
	var/list/milla_rows = list()
	var/list/milla_gases
	var/list/milla_gas_indices
	var/milla_library
	var/milla_changed = 0
	var/milla_pending = FALSE

/datum/controller/subsystem/air/proc/milla_call(operation, data = "")
	var/result = call_ext(milla_library, "milla")(operation, data)
	if(isnull(result) || findtext(result, "ERR ") == 1)
		can_fire = FALSE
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
	for(var/i in 1 to length(milla_gases))
		var/g = milla_gases[i]
		milla_gas_indices[g] = i - 1
		heats += "[num2text(gas_data.specific_heat[g], 20)]:[gas_data.flags[g] & (XGM_GAS_FUEL | XGM_GAS_OXIDIZER)]"
	milla_call("init", "[milla_gas_indices[GAS_CO2]] [PHORON_FLASHPOINT] [FIRE_REACTION_OXIDIZER_AMOUNT / FIRE_REACTION_FUEL_AMOUNT] [FIRE_GAS_MIN_BURNRATE] [jointext(heats, " ")]")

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
	var/list/dirty = milla_dirty
	milla_dirty = list()
	for(var/turf/simulated/T as anything in dirty)
		if(istype(T) && T.air && !(T.blocks_air & AIR_BLOCKED))
			milla_queue("[T.milla_key()] S [T.milla_ignition()] [milla_mixture(T.air)]")
			T.milla_update_effects()
	milla_flush()
	milla_call("begin", "[GLOB.vsc.fire_consuption_rate] [num2text(GLOB.vsc.fire_fuel_energy_release, 20)]")
	milla_pending = TRUE
	if(!async)
		milla_finish()

/// The worker owns only native data. A read or map change fences the pending
/// frame before exposing live XGM mixtures to DM. No DM callback runs on Rust's thread.
/datum/controller/subsystem/air/proc/milla_finish()
	if(!milla_pending)
		return
	milla_pending = FALSE
	milla_changed = 0
	var/pages = text2num(milla_call("finish"))
	var/list/effects = list()
	var/list/pushes = list()
	for(var/i in 1 to pages)
		var/list/rows = splittext(milla_call("page"), "\n")
		for(var/row in rows)
			var/list/fields = splittext(row, " ")
			var/list/xyz = splittext(fields[1], ",")
			var/turf/simulated/T = locate(text2num(xyz[1]), text2num(xyz[2]), text2num(xyz[3]))
			if(!istype(T) || !T.air)
				continue
			milla_apply_mixture(T.air, fields, 2, 6)
			if(T.milla_planet_air && !T.air.compare(T.milla_planet_air))
				T.air.remove_ratio(0.05)
				var/datum/gas_mixture/makeup = new
				makeup.copy_from(T.milla_planet_air)
				makeup.multiply(0.05)
				T.air.merge(makeup)
				milla_dirty[T] = TRUE
			effects[T] = text2num(fields[5])
			milla_changed++
			var/force = text2num(fields[4])
			if(force >= GLOB.vsc.airflow_lightest_pressure && length(T.contents))
				pushes[T] = list(text2num(fields[3]), force)
	// Movement may read another tile or trigger a pressure door. Publish all gas first.
	for(var/turf/simulated/T as anything in effects)
		T.milla_update_effects()
		var/level = effects[T]
		if(level > 0 && T.milla_ignition() >= 0)
			if(QDELETED(T.hotspot))
				T.create_fire(level)
			if(!QDELETED(T.hotspot))
				T.hotspot.firelevel = level
				T.hotspot.process()
		else if(!QDELETED(T.hotspot))
			qdel(T.hotspot)
	for(var/turf/simulated/T as anything in pushes)
		var/list/push = pushes[T]
		T.milla_push(push[1], push[2])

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
		if(!M.simulated || M.anchored || istype(M, /obj/effect) || M.last_airflow == world.time)
			continue
		if(!M.check_airflow_movable(force) || !M.AirflowCanMove(force))
			continue
		if(direction == UP || direction == DOWN)
			if(!CanZPass(M, direction) || !destination.CanZPass(M, direction))
				continue
		M.last_airflow = world.time
		if(M.Move(destination, direction) && ismob(M) && force >= GLOB.vsc.airflow_stun_pressure)
			var/mob/blown = M
			blown.airflow_stun()
