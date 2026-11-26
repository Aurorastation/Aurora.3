/turf/simulated/var/datum/gas_mixture/milla_planet_air

// Native tile transport. A frame commits without yielding so machinery can keep
// reading and mutating its local XGM mixture between frames.
/datum/controller/subsystem/air
	var/list/milla_dirty = list()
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
		if(!N || !milla_can_flow(S, N, d))
			ports += "-"
			continue
		S.open_directions |= d
		ports += N.milla_key()
		if(!istype(N, /turf/simulated))
			milla_queue("[N.milla_key()] F [milla_mixture(N.return_air())]")
	milla_queue("[key] M [jointext(ports, " ")] [milla_mixture(S.air)]")

/datum/controller/subsystem/air/proc/milla_can_flow(turf/T, turf/N, direction)
	if((T.blocks_air | N.blocks_air) & AIR_BLOCKED)
		return FALSE
	if(direction == UP || direction == DOWN)
		var/turf/upper = direction == UP ? N : T
		// Reservation decks can be adjacent logically while sharing a physical z.
		if(!(upper.z_flags & ZM_ALLOW_ATMOS))
			return FALSE
	return !T.milla_obstructed(N) && !N.milla_obstructed(T)

/turf/proc/milla_obstructed(turf/neighbor)
	for(var/atom/movable/obstacle in contents)
		switch(obstacle.atmos_canpass)
			if(CANPASS_NEVER)
				return TRUE
			if(CANPASS_DENSITY)
				if(obstacle.density)
					return TRUE
			if(CANPASS_PROC)
				if(obstacle.c_airblock(neighbor) & AIR_BLOCKED)
					return TRUE
	return FALSE

/datum/controller/subsystem/air/proc/milla_initialize(settle)
	milla_finish()
	milla_library = world.system_type == UNIX ? "./libaurora_milla.so" : "aurora_milla.dll"
	milla_gases = gas_data.gases.Copy()
	milla_gas_indices = list()
	var/list/heats = list()
	for(var/i in 1 to length(milla_gases))
		var/g = milla_gases[i]
		milla_gas_indices[g] = i - 1
		heats += num2text(gas_data.specific_heat[g], 20)
	milla_call("init", jointext(heats, " "))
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
	var/list/dirty = milla_dirty
	milla_dirty = list()
	for(var/turf/simulated/T as anything in dirty)
		if(istype(T) && T.air && !(T.blocks_air & AIR_BLOCKED))
			milla_queue("[T.milla_key()] S [milla_mixture(T.air)]")
			T.milla_update_effects()
	milla_flush()
	milla_call("begin")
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
			T.air.temperature = text2num(fields[2])
			T.air.gas.Cut()
			for(var/j in 5 to length(fields))
				var/pair = fields[j]
				var/colon = findtext(pair, ":")
				var/g = milla_gases[1 + text2num(copytext(pair, 1, colon))]
				T.air.gas[g] = text2num(copytext(pair, colon + 1))
			T.air.update_values()
			if(T.milla_planet_air && !T.air.compare(T.milla_planet_air))
				T.air.remove_ratio(0.05)
				var/datum/gas_mixture/makeup = new
				makeup.copy_from(T.milla_planet_air)
				makeup.multiply(0.05)
				T.air.merge(makeup)
				milla_dirty[T] = TRUE
			effects += T
			milla_changed++
			var/force = text2num(fields[4])
			if(force >= GLOB.vsc.airflow_lightest_pressure && length(T.contents))
				pushes[T] = list(text2num(fields[3]), force)
	// Movement may read another tile or trigger a pressure door. Publish all gas first.
	for(var/turf/simulated/T as anything in effects)
		T.milla_update_effects()
	for(var/turf/simulated/T as anything in pushes)
		var/list/push = pushes[T]
		T.milla_push(push[1], push[2])
	for(var/obj/hotspot/H as anything in active_hotspots.Copy())
		if(!QDELETED(H))
			H.process()

/turf/simulated/proc/milla_update_effects()
	if(!air)
		return
	var/list/added = list()
	var/list/removed = list()
	if(air.check_tile_graphic(added, removed))
		update_graphic(added, removed)
	if(!hotspot && air.temperature >= PHORON_FLASHPOINT)
		var/combustible = FALSE
		CHECK_COMBUSTIBLE(combustible, air)
		if(combustible)
			create_fire(GLOB.vsc.fire_firelevel_multiplier)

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
