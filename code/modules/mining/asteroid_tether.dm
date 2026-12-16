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
	var/obj/effect/overmap/visitable/sector/linked_sector
	var/obj/effect/overmap/visitable/ship/sccv_horizon/linked_horizon
	var/busy = FALSE

/obj/structure/machinery/asteroid_tether_beacon/Initialize()
	. = ..()
	tether_state = anchored ? ASTEROID_TETHER_READY : ASTEROID_TETHER_OFF
	update_icon()

/obj/structure/machinery/asteroid_tether_beacon/Destroy()
	if(linked_sector && !QDELETED(linked_sector))
		if(linked_sector.tether_beacon == src)
			linked_sector.disconnect_tether("tether beacon destroyed")
		else
			linked_sector = null
	return ..()

/obj/structure/machinery/asteroid_tether_beacon/Moved(atom/old_loc, movement_dir, forced, list/old_locs)
	. = ..()
	if(tether_state == ASTEROID_TETHER_ACTIVE && linked_sector && !is_operational())
		linked_sector.disconnect_tether("tether beacon moved outside its sector")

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
	if(!isturf(loc) || (get_area(src) in SSshuttle.shuttle_areas))
		return FALSE
	if(linked_sector && (QDELETED(linked_sector) || !linked_sector.check_ownership(src)))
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
		if(!anchored && linked_sector && linked_sector.tether_beacon == src)
			linked_sector.tether_beacon = null
			linked_sector = null
		if(!anchored)
			linked_horizon = null
		update_icon()
		to_chat(user, "You [anchored ? "" : "un"]secure \the [src].")
		return TRUE

	return ..()

/// Resolve the local sector without reserving it until activation succeeds.
/obj/structure/machinery/asteroid_tether_beacon/proc/find_local_sector()
	var/obj/effect/overmap/visitable/sector/my_sector = GLOB.map_sectors["[GET_Z(src)]"]
	if(!istype(my_sector) || !my_sector.tractorable || !my_sector.check_ownership(src))
		src.visible_message("\The [src] beeps as it is not in a sector that can be tethered.")
		return FALSE

	if(my_sector.tether_beacon && my_sector.tether_beacon != src)
		src.visible_message("\The [src] beeps as another beacon already controls this sector.")
		return FALSE

	linked_sector = my_sector
	return TRUE

/obj/structure/machinery/asteroid_tether_beacon/proc/connect_to_horizon()
	var/list/possible_station_levels = SSmapping.levels_by_all_traits(list(ZTRAIT_STATION))
	var/obj/effect/overmap/visitable/ship/sccv_horizon/target_sector
	for(var/station_z in possible_station_levels)
		var/obj/effect/overmap/visitable/possible_target = GLOB.map_sectors["[station_z]"]
		if(istype(possible_target, /obj/effect/overmap/visitable/ship/sccv_horizon))
			target_sector = possible_target
			break

	if(!linked_sector || !target_sector)
		src.visible_message("\The [src] beeps as it can't locate its target.")
		return FALSE

	if(linked_sector.get_tether_distance(target_sector) > anchor_range)
		src.visible_message("\The [src] beeps as its target is out of range.")
		return FALSE

	linked_horizon = target_sector
	src.visible_message("\The [src] starts to hum as it activates.")
	return TRUE

/obj/structure/machinery/asteroid_tether_beacon/proc/activate_tether()
	if(!is_operational() || !linked_sector || !linked_horizon)
		return FALSE
	if(!linked_horizon.connect_sector_tether(linked_sector, src))
		tether_state = ASTEROID_TETHER_ERROR
		update_icon()
		return FALSE

	return TRUE

/// Called only after the sector has accepted the connection, regardless of which endpoint requested it.
/obj/structure/machinery/asteroid_tether_beacon/proc/on_tether_connected(obj/effect/overmap/visitable/sector/sector, obj/effect/overmap/visitable/ship/sccv_horizon/horizon)
	linked_sector = sector
	linked_horizon = horizon
	tether_state = ASTEROID_TETHER_ACTIVE
	update_icon()

/obj/structure/machinery/asteroid_tether_beacon/proc/on_tether_disconnected()
	linked_sector = null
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
	data["sector"] = linked_sector?.name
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
			if(!find_local_sector() || !connect_to_horizon() || !activate_tether())
				linked_sector = null
				linked_horizon = null
				visible_message("\The [src] beeps twice as the tether fails to connect.")
				return TRUE
			visible_message("\The [src] blips once as the tether connects.")
			log_game("[key_name(ui.user)] activated [src], tethering [linked_sector] to [linked_horizon] at [get_area(src)] ([x], [y], [z]).")
			return TRUE
		if("disconnect")
			if(tether_state != ASTEROID_TETHER_ACTIVE || !linked_sector)
				return
			var/obj/effect/overmap/visitable/sector/old_sector = linked_sector
			var/obj/effect/overmap/visitable/ship/sccv_horizon/old_horizon = linked_horizon
			linked_sector.disconnect_tether()
			visible_message("\The [src] winds down as the tether disconnects.")
			log_game("[key_name(ui.user)] deactivated [src], disconnecting [old_sector] from [old_horizon] at [get_area(src)] ([x], [y], [z]).")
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

/// Chebyshev distance on the wrapping overmap, whose playable coordinates are 1 through size - 1.
/obj/effect/overmap/visitable/sector/proc/get_tether_distance(atom/target)
	var/turf/target_turf = isturf(target) ? target : target?.loc
	if(!target || QDELETED(target) || !isturf(loc) || !istype(target_turf) || z != target_turf.z)
		return INFINITY
	var/map_span = SSatlas.current_map.overmap_size - 1
	var/delta_x = abs(x - target_turf.x)
	var/delta_y = abs(y - target_turf.y)
	return max(min(delta_x, map_span - delta_x), min(delta_y, map_span - delta_y))

/obj/effect/overmap/visitable/sector/Moved(atom/old_loc, movement_dir, forced, list/old_locs)
	. = ..()
	if(!tethered_to)
		return
	if(!tether_beacon || QDELETED(tether_beacon) || !tether_beacon.is_operational())
		disconnect_tether("tether beacon no longer operational")
		return
	if(get_tether_distance(tethered_to) > tether_beacon.anchor_range)
		disconnect_tether("tethered sector moved outside towing range")
		return
	update_tether_beam()

/obj/effect/overmap/visitable/sector/proc/connect_tether(obj/effect/overmap/visitable/ship/sccv_horizon/horizon, obj/structure/machinery/asteroid_tether_beacon/beacon)
	if(!tractorable || !horizon || QDELETED(horizon) || !beacon || QDELETED(beacon))
		return FALSE

	if(tethered_to)
		return FALSE

	if(horizon.tethered_sector)
		return FALSE

	if(get_tether_distance(horizon) > beacon.anchor_range)
		return FALSE
	if(beacon.linked_sector != src || !beacon.is_operational() || beacon.busy)
		return FALSE

	tethered_to = horizon
	tether_beacon = beacon
	horizon.tethered_sector = src
	beacon.on_tether_connected(src, horizon)

	RegisterSignal(horizon, COMSIG_MOVABLE_MOVED, PROC_REF(on_horizon_moved))
	RegisterSignal(horizon, COMSIG_SHIP_BLUESPACE_JUMP, PROC_REF(on_horizon_bluespace_jump))
	update_tether_beam()

	return TRUE

/obj/effect/overmap/visitable/sector/proc/on_horizon_bluespace_jump(obj/effect/overmap/visitable/ship/sccv_horizon/source)
	SIGNAL_HANDLER
	if(source == tethered_to)
		disconnect_tether("bluespace jump initiated")

/// A normal beam cannot draw across the map seam. Hide it there and restore it once both ends are adjacent on screen.
/obj/effect/overmap/visitable/sector/proc/update_tether_beam()
	var/obj/effect/overmap/visitable/ship/sccv_horizon/horizon = tethered_to
	if(!horizon || QDELETED(horizon))
		return
	var/beam_range = tether_beacon.anchor_range
	if(get_dist(src, horizon) > beam_range)
		if(horizon.tether_beam && !QDELETED(horizon.tether_beam))
			horizon.tether_beam.End()
		horizon.tether_beam = null
		return
	if(!horizon.tether_beam || QDELETED(horizon.tether_beam))
		horizon.tether_beam = horizon.Beam(src, "explore_beam", 'icons/effects/beam.dmi', -1, beam_range + 1)

/obj/effect/overmap/visitable/sector/proc/on_horizon_moved(obj/effect/overmap/visitable/ship/sccv_horizon/source, atom/old_location, forced)
	SIGNAL_HANDLER

	if(source != tethered_to)
		return

	if(!isturf(old_location) || !isturf(source.loc) || old_location.z != source.z)
		disconnect_tether("Horizon left the overmap")
		return
	if(old_location == source.loc)
		return

	if(!tether_beacon || QDELETED(tether_beacon) || !tether_beacon.is_operational())
		disconnect_tether("tether beacon no longer operational")
		return

	// Horizon has already moved; check the separation before its step, then after towing.
	if(get_tether_distance(old_location) > tether_beacon.anchor_range)
		disconnect_tether("tethered sector moved outside towing range")
		return

	var/movement_direction = get_tether_movement_direction(old_location, source.loc)

	if(!movement_direction)
		disconnect_tether("Horizon moved outside towing range")
		return

	// Leave slack in the tether until Horizon moves beyond its range.
	if(get_tether_distance(source) <= tether_beacon.anchor_range)
		update_tether_beam()
		return

	var/turf/destination = get_tether_destination(movement_direction)
	if(!destination || !Move(destination))
		disconnect_tether("tethered sector could not follow the Horizon")
		return
	if(tethered_to != source)
		return
	if(get_tether_distance(source) > tether_beacon.anchor_range)
		disconnect_tether("tethered sector moved outside towing range")
		return
	update_tether_beam()

/obj/effect/overmap/visitable/sector/proc/get_tether_movement_direction(turf/old_location, turf/new_location)
	if(!old_location || !new_location || old_location.z != new_location.z)
		return NONE

	var/delta_x = new_location.x - old_location.x
	var/delta_y = new_location.y - old_location.y
	var/low_edge = 1
	var/high_edge = SSatlas.current_map.overmap_size - 1
	if(old_location.x == low_edge && new_location.x == high_edge)
		delta_x = -1
	else if(old_location.x == high_edge && new_location.x == low_edge)
		delta_x = 1
	if(old_location.y == low_edge && new_location.y == high_edge)
		delta_y = -1
	else if(old_location.y == high_edge && new_location.y == low_edge)
		delta_y = 1
	// Nonlocal moves are teleports, not towing steps. Edge wrapping above is still a single step.
	if(abs(delta_x) > 1 || abs(delta_y) > 1)
		return NONE

	var/movement_direction = NONE
	if(delta_x > 0)
		movement_direction |= EAST
	else if(delta_x < 0)
		movement_direction |= WEST
	if(delta_y > 0)
		movement_direction |= NORTH
	else if(delta_y < 0)
		movement_direction |= SOUTH
	return movement_direction

/obj/effect/overmap/visitable/sector/proc/get_tether_destination(movement_direction)
	var/new_x = x
	var/new_y = y
	var/low_edge = 1
	var/high_edge = SSatlas.current_map.overmap_size - 1

	if(movement_direction & EAST)
		new_x = x >= high_edge ? low_edge : x + 1
	else if(movement_direction & WEST)
		new_x = x <= low_edge ? high_edge : x - 1
	if(movement_direction & NORTH)
		new_y = y >= high_edge ? low_edge : y + 1
	else if(movement_direction & SOUTH)
		new_y = y <= low_edge ? high_edge : y - 1

	return locate(new_x, new_y, z)

/// Supplying a reason reports an automatic release over Operations. Manual releases remain silent.
/obj/effect/overmap/visitable/sector/proc/disconnect_tether(reason)
	var/obj/effect/overmap/visitable/ship/sccv_horizon/horizon = tethered_to

	if(!horizon)
		if(tether_beacon && !QDELETED(tether_beacon))
			tether_beacon.on_tether_disconnected()
		tethered_to = null
		tether_beacon = null
		return FALSE

	var/reason_text = reason ? " Reason: [reason]." : ""
	log_game("Gravitational tether between [horizon] and [src] disconnected at overmap position ([x], [y], [z]).[reason_text]")

	if(horizon.tether_beam && !QDELETED(horizon.tether_beam))
		horizon.tether_beam.End()
	horizon.tether_beam = null
	UnregisterSignal(horizon, COMSIG_MOVABLE_MOVED)
	UnregisterSignal(horizon, COMSIG_SHIP_BLUESPACE_JUMP)

	if(horizon.tethered_sector == src)
		horizon.tethered_sector = null

	tethered_to = null
	if(tether_beacon && !QDELETED(tether_beacon))
		tether_beacon.on_tether_disconnected()
	tether_beacon = null

	if(reason)
		horizon.announce_sector_tether_loss(src, reason)

	return TRUE

/obj/effect/overmap/visitable/sector/Destroy()
	disconnect_tether("tethered sector no longer available")
	. = ..()
