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
	pixel_x = -16
	pixel_y = -16
	var/anchor_range = 1

	var/tether_state = ASTEROID_TETHER_OFF
	var/obj/effect/overmap/visitable/sector/exoplanet/barren/asteroid/linked_asteroid
	var/obj/effect/overmap/visitable/ship/sccv_horizon/linked_horizon
	var/busy = FALSE

/obj/structure/machinery/asteroid_tether_beacon/Initialize()
	. = ..()
	update_icon()

/obj/structure/machinery/asteroid_tether_beacon/Destroy()
	linked_asteroid.disconnect_tether()
	// disconnect_tether()
	// unregister_from_asteroid()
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
	if(!is_operational())
		return
	find_local_asteroid()
	connect_to_horizon()
	if(activate_tether())
		visible_message("\The [src] blips once as the tether connects.")
	else
		visible_message("\The [src] beeps twice as the tether fails to connect.")

/obj/structure/machinery/asteroid_tether_beacon/proc/is_operational()
	if(QDELETED(src) || !anchored)
		return FALSE
	if(stat & BROKEN)
		return FALSE
	// if(stat & NOPOWER)
	// 	return FALSE
	return TRUE

/obj/structure/machinery/asteroid_tether_beacon/attackby(obj/item/attacking_item, mob/user)
	if(stat & BROKEN)
		return TRUE

	if(attacking_item.tool_behaviour == TOOL_WRENCH)
		anchored = !anchored
		to_chat(user, "You [anchored ? "" : "un"]secure \the [src].")
		attacking_item.play_tool_sound(src, 50)
		return TRUE

/*
 * Integration point: resolve the asteroid overmap object that owns src.z.
 *
 * This default expects GLOB.overmap_objects and a map_z variable that is
 * either a z-level number or a list of z-level numbers.
 */
/obj/structure/machinery/asteroid_tether_beacon/proc/find_local_asteroid()
	var/my_sector = GLOB.map_sectors["[GET_Z(src)]"]
	if (!istype(my_sector, /obj/effect/overmap/visitable/sector/exoplanet/barren/asteroid))
		src.visible_message("\The [src] beeps as it is not on an appropriate asteroid to tether.")
		return FALSE

	linked_asteroid = my_sector
	return TRUE

/obj/structure/machinery/asteroid_tether_beacon/proc/connect_to_horizon()
	var/list/possible_station_levels = SSmapping.levels_by_all_traits(list(ZTRAIT_STATION))
	var/target_sector = GLOB.map_sectors["[pick(possible_station_levels)]"] // GLOB.map_sectors["[pick("SCCV Horizon")]"]
	if(!target_sector)
		src.visible_message("\The [src] beeps as it can't locate its target.")
		return FALSE

	if((get_dist(linked_asteroid, target_sector) > anchor_range))
		src.visible_message("\The [src] beeps as its target is out of range.")
		return FALSE

	linked_horizon = target_sector
	src.visible_message("\The [src] starts to hum as it activates.")
	return TRUE

/obj/structure/machinery/asteroid_tether_beacon/proc/activate_tether()
	return linked_asteroid.connect_tether(linked_horizon)

/obj/item/asteroid_tether_beacon_kit/attack_self(mob/user)
	var/turf/deploy_turf = get_turf(user)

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

	new /obj/structure/machinery/asteroid_tether_beacon(deploy_turf)
	qdel(src)

#undef ASTEROID_TETHER_INITIAL_RANGE
#undef ASTEROID_TETHER_DEPLOY_TIME
#undef ASTEROID_TETHER_ANCHOR_TIME
#undef ASTEROID_TETHER_OFF
#undef ASTEROID_TETHER_READY
#undef ASTEROID_TETHER_ACTIVE
