SUBSYSTEM_DEF(air)
	name = "Air"
	priority = SS_PRIORITY_AIR
	init_order = INIT_ORDER_AIR
	wait = 1 SECOND
	flags = NONE
	runlevels = RUNLEVELS_PLAYING

	var/list/tiles_to_update = list()
	var/list/active_hotspots = list()
	var/suppress_nonhorizon_temperature_graphics = FALSE

/datum/controller/subsystem/air/proc/reboot()
	set waitfor = FALSE
	can_fire = FALSE
	UNTIL(state == SS_IDLE)
	milla_initialize(FALSE)
	can_fire = TRUE

/datum/controller/subsystem/air/stat_entry(msg)
	msg = "MILLA effect tiles: [milla_changed], geometry updates: [length(tiles_to_update)], hotspots: [length(active_hotspots)]"
	return ..()

/datum/controller/subsystem/air/Initialize(timeofday, simulate = TRUE)
	return milla_initialize(simulate)

/datum/controller/subsystem/air/Shutdown()
	can_fire = FALSE
	// A soft reboot retains the native bridge, so consume any in-flight frame first.
	milla_finish()
	return ..()

/datum/controller/subsystem/air/fire(resumed = FALSE, no_mc_tick = FALSE)
	if(!milla_pending && !milla_publishing)
		milla_begin()
	// A paused subsystem can run again in the same tick. Yield while the worker
	// is busy so the master controller doesn't spend its remaining budget polling.
	while(milla_pending && (milla_call("ready") != "1" || !milla_publish()))
		sleep(1 TICKS)
	while(milla_publishing)
		milla_drain_page(TRUE)
		if(milla_publishing && MC_TICK_CHECK)
			return

/// Suppresses or restores temperature graphics on every currently loaded non-station z-level.
/datum/controller/subsystem/air/proc/set_nonhorizon_temperature_graphics_suppressed(suppress)
	suppress_nonhorizon_temperature_graphics = suppress
	. = 0

	for(var/z_level in 1 to world.maxz)
		if(is_station_level(z_level))
			continue

		for(var/turf/simulated/T in Z_TURFS(z_level))
			var/list/temperature_graphics

			if(suppress)
				for(var/obj/gas_overlay/graphic in T.vis_contents)
					if(graphic.gas_id == GAS_HEAT || graphic.gas_id == GAS_COLD)
						LAZYADD(temperature_graphics, graphic)
			else if(T.air)
				for(var/obj/gas_overlay/graphic in T.air.graphic)
					if(graphic.gas_id == GAS_HEAT || graphic.gas_id == GAS_COLD)
						LAZYADD(temperature_graphics, graphic)

			if(LAZYLEN(temperature_graphics))
				if(suppress)
					T.update_graphic(graphic_remove = temperature_graphics)
				else
					T.update_graphic(graphic_add = temperature_graphics)
				. += length(temperature_graphics)

			CHECK_TICK

/datum/controller/subsystem/air/proc/mark_for_update(turf/T)
	#ifdef MILLA_DEBUG
	ASSERT(isturf(T))
	#endif
	// A door can close and reopen before the solver sees either change.
	if(length(T.air?.graphic))
		var/turf/simulated/room = T
		if(istype(room))
			room.update_graphic(room.air.graphic)
	if(T.needs_air_update)
		return
	tiles_to_update += T
	#ifdef MILLA_DEBUG
	T.AddOverlays(GLOB.mark)
	#endif
	T.needs_air_update = 1

/datum/controller/subsystem/air/ExplosionStart()
	can_fire = FALSE

/datum/controller/subsystem/air/ExplosionEnd()
	can_fire = TRUE
