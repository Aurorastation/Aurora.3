#define ASTEROID_TETHER_INITIAL_RANGE 1
#define ASTEROID_TETHER_DEPLOY_TIME (10 SECONDS)
#define ASTEROID_TETHER_ANCHOR_TIME (5 SECONDS)

#define ASTEROID_TETHER_OFF 0
#define ASTEROID_TETHER_READY 1
#define ASTEROID_TETHER_ACTIVE 2
#define ASTEROID_TETHER_ERROR 3

/obj/structure/machinery/asteroid_tether_beacon
	name = "gravitational tether beacon"
	desc = "A heavy gravitic beacon used to establish a towing lock between a mineral asteroid and the SCCV Horizon."
	icon = 'icons/obj/machinery/resupply/mining_tether.dmi'
	icon_state = "mining_tether"
	anchored = FALSE
	density = TRUE
	use_power = POWER_USE_OFF
	interact_offline = TRUE
	pixel_x = -16
	pixel_y = -16
	var/anchor_range = ASTEROID_TETHER_INITIAL_RANGE

	var/tether_state = ASTEROID_TETHER_OFF
	var/obj/effect/overmap/visitable/sector/exoplanet/barren/asteroid/linked_asteroid
	var/obj/effect/overmap/visitable/ship/sccv_horizon/linked_horizon
	var/busy = FALSE

/obj/structure/machinery/asteroid_tether_beacon/Initialize()
	. = ..()
	tether_state = anchored ? ASTEROID_TETHER_READY : ASTEROID_TETHER_OFF
	update_icon()

/obj/structure/machinery/asteroid_tether_beacon/Destroy()
	if(linked_asteroid && !QDELETED(linked_asteroid))
		if(linked_asteroid.tether_beacon == src)
			linked_asteroid.disconnect_tether("tether beacon destroyed")
		else
			linked_asteroid = null
	return ..()

/obj/structure/machinery/asteroid_tether_beacon/update_icon()
	. = ..()
	switch(tether_state)
		if(ASTEROID_TETHER_OFF)
			icon_state = "mining_tether"
		if(ASTEROID_TETHER_ACTIVE)
			icon_state = "mining_tether_active"
		if(ASTEROID_TETHER_READY)
			icon_state = "mining_tether_braced"
		if(ASTEROID_TETHER_ERROR)
			icon_state = "mining_tether_error"
		// Not expected but just in case
		else
			icon_state = "mining_tether"

/obj/structure/machinery/asteroid_tether_beacon/attack_hand(mob/user)
	. = ..()
	if(.)
		return
	ui_interact(user)

/obj/structure/machinery/asteroid_tether_beacon/powered(chan = -1, area/check_area = null)
	// The beacon is self-powered, including for the inherited machinery interaction checks.
	return TRUE

/obj/structure/machinery/asteroid_tether_beacon/proc/is_operational()
	if(QDELETED(src) || !anchored)
		return FALSE
	if(stat & BROKEN)
		return FALSE
	return TRUE

/obj/structure/machinery/asteroid_tether_beacon/attackby(obj/item/attacking_item, mob/user)
	if(stat & BROKEN)
		return TRUE

	if(attacking_item.tool_behaviour == TOOL_WRENCH)
		if(tether_state == ASTEROID_TETHER_ACTIVE)
			to_chat(user, SPAN_WARNING("[src] cannot be unsecured while its tether is active."))
			return TRUE
		if(busy)
			return TRUE

		busy = TRUE
		to_chat(user, SPAN_NOTICE("You begin [anchored ? "releasing" : "securing"] [src]'s anchoring clamps."))
		if(!attacking_item.use_tool(src, user, ASTEROID_TETHER_ANCHOR_TIME, volume = 50))
			busy = FALSE
			return TRUE
		anchored = !anchored
		busy = FALSE
		tether_state = anchored ? ASTEROID_TETHER_READY : ASTEROID_TETHER_OFF
		if(!anchored && linked_asteroid && linked_asteroid.tether_beacon == src)
			linked_asteroid.tether_beacon = null
			linked_asteroid = null
		if(!anchored)
			linked_horizon = null
		update_icon()
		to_chat(user, "You [anchored ? "" : "un"]secure \the [src].")
		return TRUE

	return ..()

/// Resolve the local asteroid without reserving it until activation succeeds.
/obj/structure/machinery/asteroid_tether_beacon/proc/find_local_asteroid()
	var/my_sector = GLOB.map_sectors["[GET_Z(src)]"]
	if (!istype(my_sector, /obj/effect/overmap/visitable/sector/exoplanet/barren/asteroid))
		src.visible_message("\The [src] beeps as it is not on an appropriate asteroid to tether.")
		return FALSE

	var/obj/effect/overmap/visitable/sector/exoplanet/barren/asteroid/asteroid = my_sector
	if(asteroid.tether_beacon && asteroid.tether_beacon != src)
		src.visible_message("\The [src] beeps as another beacon already controls this asteroid.")
		return FALSE

	linked_asteroid = asteroid
	return TRUE

/obj/structure/machinery/asteroid_tether_beacon/proc/connect_to_horizon()
	var/list/possible_station_levels = SSmapping.levels_by_all_traits(list(ZTRAIT_STATION))
	var/obj/effect/overmap/visitable/ship/sccv_horizon/target_sector
	for(var/station_z in possible_station_levels)
		var/obj/effect/overmap/visitable/possible_target = GLOB.map_sectors["[station_z]"]
		if(istype(possible_target, /obj/effect/overmap/visitable/ship/sccv_horizon))
			target_sector = possible_target
			break

	if(!linked_asteroid || !target_sector)
		src.visible_message("\The [src] beeps as it can't locate its target.")
		return FALSE

	if(linked_asteroid.get_tether_distance(target_sector) > anchor_range)
		src.visible_message("\The [src] beeps as its target is out of range.")
		return FALSE

	linked_horizon = target_sector
	src.visible_message("\The [src] starts to hum as it activates.")
	return TRUE

/obj/structure/machinery/asteroid_tether_beacon/proc/activate_tether()
	if(!is_operational() || !linked_asteroid || !linked_horizon)
		return FALSE
	if(!linked_horizon.connect_asteroid_tether(linked_asteroid, src))
		tether_state = ASTEROID_TETHER_ERROR
		update_icon()
		return FALSE

	return TRUE

/// Called only after the asteroid has accepted the connection, regardless of which endpoint requested it.
/obj/structure/machinery/asteroid_tether_beacon/proc/on_tether_connected(obj/effect/overmap/visitable/sector/exoplanet/barren/asteroid/asteroid, obj/effect/overmap/visitable/ship/sccv_horizon/horizon)
	linked_asteroid = asteroid
	linked_horizon = horizon
	tether_state = ASTEROID_TETHER_ACTIVE
	update_icon()

/obj/structure/machinery/asteroid_tether_beacon/proc/on_tether_disconnected()
	linked_asteroid = null
	linked_horizon = null
	tether_state = anchored && !(stat & BROKEN) ? ASTEROID_TETHER_READY : ASTEROID_TETHER_OFF
	update_icon()

/obj/structure/machinery/asteroid_tether_beacon/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "AsteroidTether", name, 460, 390)
		ui.open()

/obj/structure/machinery/asteroid_tether_beacon/ui_data(mob/user)
	var/list/data = list()
	data["anchored"] = anchored
	data["operational"] = is_operational()
	data["busy"] = busy
	data["state"] = tether_state
	data["asteroid"] = linked_asteroid?.name
	data["horizon"] = linked_horizon?.name
	return data

/obj/structure/machinery/asteroid_tether_beacon/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return

	switch(action)
		if("connect")
			if(tether_state == ASTEROID_TETHER_ACTIVE || busy || !is_operational())
				return
			if(!find_local_asteroid() || !connect_to_horizon() || !activate_tether())
				linked_asteroid = null
				linked_horizon = null
				visible_message("\The [src] beeps twice as the tether fails to connect.")
				return TRUE
			visible_message("\The [src] blips once as the tether connects.")
			log_game("[key_name(ui.user)] activated [src], tethering [linked_asteroid] to [linked_horizon] at [get_area(src)] ([x], [y], [z]).")
			return TRUE
		if("disconnect")
			if(tether_state != ASTEROID_TETHER_ACTIVE || !linked_asteroid)
				return
			var/obj/effect/overmap/visitable/sector/exoplanet/barren/asteroid/old_asteroid = linked_asteroid
			var/obj/effect/overmap/visitable/ship/sccv_horizon/old_horizon = linked_horizon
			linked_asteroid.disconnect_tether()
			visible_message("\The [src] winds down as the tether disconnects.")
			log_game("[key_name(ui.user)] deactivated [src], disconnecting [old_asteroid] from [old_horizon] at [get_area(src)] ([x], [y], [z]).")
			return TRUE

/obj/item/asteroid_tether_beacon_kit/attack_self(mob/user)
	var/turf/deploy_turf = get_step(user, user.dir)

	if(!deploy_turf || deploy_turf.density)
		return

	for(var/atom/movable/thing in deploy_turf)
		if(thing.density)
			to_chat(user, SPAN_WARNING("There is not enough room to deploy [src] here."))
			return

	to_chat(user, SPAN_NOTICE("You begin unpacking [src]."))

	if(!do_after(user, ASTEROID_TETHER_DEPLOY_TIME, target = deploy_turf))
		return

	if(QDELETED(src))
		return
	if(!deploy_turf || deploy_turf.density)
		return
	for(var/atom/movable/thing in deploy_turf)
		if(thing.density)
			to_chat(user, SPAN_WARNING("There is no longer enough room to deploy [src] here."))
			return

	new /obj/structure/machinery/asteroid_tether_beacon(deploy_turf)
	qdel(src)

/obj/item/asteroid_tether_beacon_kit
	name = "packed gravitational tether beacon"
	desc = "A bulky, internally charged gravitic beacon for securing a mineral asteroid to the SCCV Horizon. It must be unpacked and anchored before use."
	icon = 'icons/obj/hoists.dmi'
	icon_state = "hoist_case"
	w_class = WEIGHT_CLASS_BULKY

#undef ASTEROID_TETHER_INITIAL_RANGE
#undef ASTEROID_TETHER_DEPLOY_TIME
#undef ASTEROID_TETHER_ANCHOR_TIME
#undef ASTEROID_TETHER_OFF
#undef ASTEROID_TETHER_READY
#undef ASTEROID_TETHER_ACTIVE
#undef ASTEROID_TETHER_ERROR
