/obj/structure/machinery/supply_endpoint
	name = "supply endpoint"
	desc = "The central control unit of a cargo transfer platform."
	icon = 'icons/obj/machinery/resupply/supply_platform.dmi'
	icon_state = "endpoint"
	anchored = TRUE
	density = TRUE

	var/network_id
	var/obj/structure/machinery/supply_endpoint/linked_endpoint
	var/busy = FALSE
	var/max_teleport_range = 1

/obj/structure/machinery/supply_endpoint/Initialize()
	. = ..()

	if(!network_id)
		network_id = generate_supply_network_id()

	register_supply_endpoint()
	update_icon()

/obj/structure/machinery/supply_endpoint/Destroy()
	disconnect_endpoint(FALSE)
	unregister_supply_endpoint()
	return ..()

/obj/structure/machinery/supply_endpoint/proc/generate_supply_network_id()
	return uppertext(copytext(md5("\ref[src]-[world.time]-[rand()]"), 1, 7))

/obj/structure/machinery/supply_endpoint/proc/register_supply_endpoint()
	return

/obj/structure/machinery/supply_endpoint/proc/unregister_supply_endpoint()
	return

/obj/structure/machinery/supply_endpoint/proc/is_operational()
	if(QDELETED(src))
		return FALSE
	if(stat & BROKEN)
		return FALSE
	if(stat & NOPOWER)
		return FALSE
	return TRUE

/obj/structure/machinery/supply_endpoint/proc/is_valid_endpoint_type(obj/structure/machinery/supply_endpoint/target)
	return FALSE

/obj/structure/machinery/supply_endpoint/proc/within_supply_range(obj/structure/machinery/supply_endpoint/target)
	if(!target)
		return FALSE

	// In case of admin shenanigans
	// if(ignore_distance)
	// 	return TRUE

	/*
	 * Default implementation:
	 * endpoints must be on different z-levels.
	 *
	 * Replace this proc with Aurora's shuttle/comms range check if required.
	 */
	// return get_z(src) != get_z(target)

	var/turf/T = get_turf(target)
	if(T)
		if (AreConnectedZLevels(z, T.z))
			return TRUE
		else if(SSatlas.current_map.use_overmap)
			var/my_sector = GLOB.map_sectors["[z]"]
			var/target_sector = GLOB.map_sectors["[T.z]"]
			if (istype(my_sector, /obj/effect/overmap/visitable) && istype(target_sector, /obj/effect/overmap/visitable))
				if(!(get_dist(my_sector, target_sector) > max_teleport_range))
					return TRUE
	else
		return FALSE

/obj/structure/machinery/supply_endpoint/proc/can_connect_to(obj/structure/machinery/supply_endpoint/target, mob/user)
	if(!target || QDELETED(target))
		return FALSE

	if(target == src)
		to_chat(user, SPAN_WARNING("You cannot connect the endpoint to itself."))
		return FALSE

	if(!is_operational() || !target.is_operational())
		to_chat(user, SPAN_WARNING("One of the endpoints is not operational."))
		return FALSE

	if(busy || target.busy)
		to_chat(user, SPAN_WARNING("One of the endpoints is currently busy."))
		return FALSE

	if(linked_endpoint)
		to_chat(user, SPAN_WARNING("[src] is already connected to another endpoint."))
		return FALSE

	if(target.linked_endpoint)
		to_chat(user, SPAN_WARNING("[target] is already connected to another endpoint."))
		return FALSE

	if(!is_valid_endpoint_type(target))
		to_chat(user, SPAN_WARNING("[target] is not a compatible endpoint."))
		return FALSE

	if(!within_supply_range(target))
		to_chat(user, SPAN_WARNING("[target] is outside operational transfer range."))
		return FALSE

	return TRUE

/obj/structure/machinery/supply_endpoint/proc/connect_endpoint(obj/structure/machinery/supply_endpoint/target, mob/user)
	if(!can_connect_to(target, user))
		return FALSE

	linked_endpoint = target
	target.linked_endpoint = src

	update_icon()
	target.update_icon()

	visible_message(
		SPAN_NOTICE("[src] emits a steady confirmation tone."),
		SPAN_NOTICE("Connection established with [target].")
	)

	return TRUE

/obj/structure/machinery/supply_endpoint/proc/disconnect_endpoint(notify_other = TRUE)
	var/obj/structure/machinery/supply_endpoint/old_endpoint = linked_endpoint

	linked_endpoint = null
	update_icon()

	if(old_endpoint && old_endpoint.linked_endpoint == src)
		old_endpoint.linked_endpoint = null
		old_endpoint.update_icon()

		if(notify_other)
			old_endpoint.visible_message(
				SPAN_WARNING("[old_endpoint] emits a connection-loss warning.")
			)

	return old_endpoint

/obj/structure/machinery/supply_endpoint/proc/get_docking_turf()
	return get_step(src, dir)

/obj/structure/machinery/supply_endpoint/proc/get_loading_radius()
	return 0

/obj/structure/machinery/supply_endpoint/proc/get_loading_turfs()
	var/list/loading_turfs = list()
	var/turf/centre = get_docking_turf()

	if(!centre)
		return loading_turfs

	for(var/turf/T in RANGE_TURFS(get_loading_radius(), centre))
		loading_turfs += T

	return loading_turfs

/obj/structure/machinery/supply_endpoint/proc/has_clear_docking_area()
	var/turf/docking_turf = get_docking_turf()

	if(!docking_turf || docking_turf.density)
		return FALSE

	for(var/atom/movable/thing in docking_turf)
		if(thing.density)
			return FALSE

	return TRUE
