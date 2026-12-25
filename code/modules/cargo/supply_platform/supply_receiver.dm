/obj/structure/machinery/supply_endpoint/receiver
	name = "shipboard pod dock"
	desc = "A shipboard dock capable of manufacturing and transferring cargo and personnel pods."

	var/obj/structure/supply_pod/active_pod
	var/stored_metal = 0
	var/pod_metal_cost = SUPPLY_POD_METAL_COST

/obj/structure/machinery/supply_endpoint/receiver/Destroy()
	if(active_pod)
		var/obj/structure/supply_pod/pod = active_pod
		if(pod.pod_state != SUPPLY_POD_DOCKED)
			pod.begin_recovery()
			pod.owning_receiver = null
		else
			pod.owning_receiver = null
			pod.emergency_decommission()
	return ..()

/obj/structure/machinery/supply_endpoint/receiver/is_valid_endpoint_type(obj/structure/machinery/supply_endpoint/target)
	return istype(target, /obj/structure/machinery/supply_endpoint/platform)

/obj/structure/machinery/supply_endpoint/receiver/register_supply_endpoint()
	GLOB.supply_receivers += src

/obj/structure/machinery/supply_endpoint/receiver/unregister_supply_endpoint()
	GLOB.supply_receivers -= src

/obj/structure/machinery/supply_endpoint/receiver/get_control_data(mob/user)
	. = ..()
	.["endpoint_type"] = "receiver"
	var/obj/structure/machinery/supply_endpoint/receiver/storage = get_metal_storage()
	.["stored_metal"] = storage.stored_metal
	.["metal_capacity"] = storage.get_metal_capacity()
	.["pod_metal_cost"] = pod_metal_cost
	.["drop_zones"] = list()
	var/list/zones = get_drop_zones()
	for(var/obj/effect/shuttle_landmark/zone in zones)
		var/obj/effect/overmap/visitable/site = get_drop_site(zone)
		.["drop_zones"] += list(list("name" = zone.clean_name, "site" = site.name, "ref" = REF(zone)))
	.["drop_beacons"] = list()
	for(var/obj/structure/machinery/bluespace_beacon/beacon in GLOB.bluespace_beacons)
		if(can_target_drop_beacon(beacon))
			var/obj/effect/overmap/visitable/site = get_drop_site(beacon)
			.["drop_beacons"] += list(list("name" = get_supply_drop_target_name(beacon), "site" = site.name, "ref" = REF(beacon)))

/obj/structure/machinery/supply_endpoint/receiver/get_assigned_pod()
	return active_pod

/// The shared controller advertised to planetside computers.
/obj/structure/machinery/supply_endpoint/receiver/proc/get_connection_receiver()
	return src

/obj/structure/machinery/supply_endpoint/receiver/proc/can_accept_platform(obj/structure/machinery/supply_endpoint/platform/platform)
	return is_operational() && !busy && !linked_endpoint && platform && !platform.busy && !platform.linked_endpoint && !platform.linked_horizon && within_supply_range(platform)

/obj/structure/machinery/supply_endpoint/receiver/proc/release_pod_route(obj/structure/supply_pod/pod)
	return

/obj/structure/machinery/supply_endpoint/receiver/handle_control_action(action, list/params, mob/user)
	if(!is_operational())
		return

	switch(action)
		if("manufacture")
			manufacture_pod(user)
			return TRUE
		if("manufacture_personnel")
			manufacture_pod(user, /obj/structure/supply_pod/personnel)
			return TRUE
		if("load")
			if(active_pod)
				active_pod.load_from_endpoint(src, user)
			return TRUE
		if("unload")
			if(active_pod)
				active_pod.unload_to_endpoint(src, user)
			return TRUE
		if("send")
			send_pod_to_platform(user)
			return TRUE
		if("disconnect")
			request_disconnect(user)
			return TRUE
		if("drop")
			launch_drop(locate(params["ref"]), user)
			return TRUE

/obj/structure/machinery/supply_endpoint/receiver/proc/get_drop_origin_sector()
	var/turf/origin = get_turf(src)
	return origin ? get_map_sector(origin) : null

/obj/structure/machinery/supply_endpoint/receiver/proc/get_drop_site(atom/zone)
	var/turf/target = get_turf(zone)
	return target ? get_map_sector(target) : null

/obj/structure/machinery/supply_endpoint/receiver/proc/can_target_drop_site(obj/effect/overmap/visitable/site, check_range = TRUE)
	var/obj/effect/overmap/visitable/origin = get_drop_origin_sector()
	if(!origin || !site || QDELETED(site) || site == origin || !isturf(origin.loc) || !isturf(site.loc))
		return FALSE
	return origin.z == site.z && (!check_range || get_dist(origin, site) <= SUPPLY_POD_DROP_RANGE)

/obj/structure/machinery/supply_endpoint/receiver/proc/can_target_drop_beacon(obj/structure/machinery/bluespace_beacon/beacon, check_range = TRUE)
	if(!istype(beacon) || QDELETED(beacon) || !(beacon in GLOB.bluespace_beacons) || !isturf(beacon.loc) || !beacon.anchored || beacon.z == z)
		return FALSE
	if((beacon.stat & BROKEN) || !beacon.beacon || QDELETED(beacon.beacon) || !(beacon.beacon in GLOB.teleportbeacons) || get_turf(beacon.beacon) != get_turf(beacon))
		return FALSE
	if(!isAdminLevel(z) && isAdminLevel(beacon.z))
		return FALSE
	var/obj/effect/overmap/visitable/site = get_drop_site(beacon)
	return can_target_drop_site(site, check_range) && (beacon.z in site.map_z)

/obj/structure/machinery/supply_endpoint/receiver/proc/is_valid_drop_target(atom/target)
	if(istype(target, /obj/structure/machinery/bluespace_beacon))
		return can_target_drop_beacon(target)
	if(!istype(target, /obj/effect/shuttle_landmark))
		return FALSE
	var/list/zones = get_drop_zones()
	return !!zones[target]

/// Use this ship's shuttle navpoints to define existing landing-zone footprints.
/obj/structure/machinery/supply_endpoint/receiver/proc/get_drop_shuttles()
	var/list/shuttles = list()
	var/obj/effect/overmap/visitable/origin = get_drop_origin_sector()
	for(var/shuttle_name in origin?.restricted_waypoints)
		var/datum/shuttle/shuttle = SSshuttle.shuttles[shuttle_name]
		if(shuttle && !QDELETED(shuttle) && get_turf(shuttle.current_location))
			shuttles += shuttle
	return shuttles

/// Association of existing shuttle landmarks to a compatible shuttle's footprint.
/obj/structure/machinery/supply_endpoint/receiver/proc/get_drop_zones()
	var/list/zones = list()
	var/obj/effect/overmap/visitable/origin = get_drop_origin_sector()
	if(!origin || !isturf(origin.loc))
		return zones
	var/list/shuttles = get_drop_shuttles()
	for(var/obj/effect/overmap/visitable/site in range(SUPPLY_POD_DROP_RANGE, origin))
		if(!can_target_drop_site(site))
			continue
		for(var/datum/shuttle/shuttle in shuttles)
			for(var/obj/effect/shuttle_landmark/zone in site.get_waypoints(shuttle.name))
				if(!QDELETED(zone) && (zone.z in site.map_z) && get_drop_site(zone) == site && !zones[zone] && !(get_area(zone) in SSshuttle.shuttle_areas))
					zones[zone] = shuttle
	return zones

/obj/structure/machinery/supply_endpoint/receiver/proc/launch_drop(atom/target, mob/user)
	if(!is_operational() || busy || !active_pod || active_pod.pod_state != SUPPLY_POD_DOCKED || active_pod.current_endpoint != src)
		to_chat(user, SPAN_WARNING("A supply pod must be docked at an operational, idle shipboard pod dock."))
		return FALSE
	if(!is_valid_drop_target(target))
		to_chat(user, SPAN_WARNING("That drop target is no longer available on a nearby ship or away site."))
		return FALSE
	if(!active_pod.can_launch_payload(user))
		return FALSE
	if(!active_pod.has_launch_fuel(src, null, user))
		return FALSE
	var/datum/shuttle/shuttle
	if(istype(target, /obj/effect/shuttle_landmark))
		var/list/zones = get_drop_zones()
		shuttle = zones[target]
	var/list/candidates = get_supply_drop_turfs(target, shuttle)
	if(!length(candidates))
		to_chat(user, SPAN_WARNING("There is no clear ground for a supply pod at that drop target."))
		return FALSE
	var/obj/effect/overmap/visitable/site = get_drop_site(target)
	if(!can_target_drop_site(site) || !active_pod.begin_drop(src, site, target, shuttle, pick(candidates)))
		return FALSE
	visible_message(SPAN_NOTICE("[src] launches a one-way supply delivery toward [site], [get_supply_drop_target_name(target)]."))
	log_game("[key_name(user)] launched [active_pod] on a one-way delivery to [site], [get_supply_drop_target_name(target)], from [get_area(src)] ([x], [y], [z]).")
	return TRUE

/obj/structure/machinery/supply_endpoint/receiver/proc/begin_alignment(obj/structure/machinery/supply_endpoint/platform/platform, mob/user)
	if(!can_connect_to(platform, user))
		return FALSE
	var/obj/structure/machinery/supply_console/computer = platform.linked_console
	if(!computer || !computer.has_linked_pad())
		return FALSE

	busy = TRUE
	platform.busy = TRUE

	visible_message(
		SPAN_NOTICE("[src] begins aligning its transfer array."),
		SPAN_NOTICE("You begin aligning [src] with [platform].")
	)

	var/completed = do_after(user, SUPPLY_RECEIVER_ALIGNMENT_TIME, target = computer)
	if(!QDELETED(src))
		busy = FALSE
	if(!QDELETED(platform))
		platform.busy = FALSE
	if(!completed)
		to_chat(user, SPAN_WARNING("Receiver alignment was interrupted."))
		return FALSE

	if(QDELETED(src) || QDELETED(platform) || QDELETED(computer) || !computer.has_linked_pad() || computer.linked_pad != platform)
		return FALSE
	if(!can_connect_to(platform, user))
		return FALSE

	if(!connect_endpoint(platform, user))
		return FALSE
	log_game("[key_name(user)] aligned [src] with [platform] at [get_area(platform)] ([platform.x], [platform.y], [platform.z]).")
	return TRUE

/obj/structure/machinery/supply_endpoint/receiver/proc/manufacture_pod(mob/user, pod_type = /obj/structure/supply_pod)
	if(!(pod_type in list(/obj/structure/supply_pod, /obj/structure/supply_pod/personnel)))
		return FALSE
	var/obj/structure/machinery/supply_console/computer = linked_console
	if(busy || !computer || !computer.controls_pad(src))
		return FALSE
	if(active_pod)
		to_chat(user, SPAN_WARNING("[src] already has an assigned supply pod."))
		return FALSE

	var/obj/structure/machinery/supply_endpoint/receiver/storage = get_metal_storage()
	if(storage.stored_metal < pod_metal_cost)
		to_chat(user, SPAN_WARNING("[src] requires [pod_metal_cost] sheets of steel. It currently contains [storage.stored_metal]."))
		return FALSE

	if(!has_clear_docking_area())
		to_chat(user, SPAN_WARNING("The pod dock's landing area is obstructed."))
		return FALSE

	busy = TRUE
	visible_message(SPAN_NOTICE("[src] begins manufacturing a supply pod."))

	var/completed = do_after(user, SUPPLY_POD_MANUFACTURE_TIME, target = computer)
	if(!QDELETED(src))
		busy = FALSE
	if(!completed)
		to_chat(user, SPAN_WARNING("Pod manufacturing was interrupted."))
		return FALSE

	if(QDELETED(src) || QDELETED(computer) || !computer.controls_pad(src) || QDELETED(storage))
		return FALSE
	if(!is_operational() || !computer.is_operational() || active_pod || storage.stored_metal < pod_metal_cost || !has_clear_docking_area())
		return FALSE

	storage.stored_metal -= pod_metal_cost

	active_pod = new pod_type(get_docking_turf())
	active_pod.construction_metal_cost = pod_metal_cost
	active_pod.owning_receiver = src
	active_pod.current_endpoint = src
	active_pod.update_icon()

	visible_message(SPAN_NOTICE("[src] completes the construction of a supply pod."))
	log_game("[key_name(user)] manufactured [active_pod] at [src] in [get_area(src)] ([x], [y], [z]).")
	return TRUE

/obj/structure/machinery/supply_endpoint/receiver/proc/send_pod_to_platform(mob/user)
	if(!linked_endpoint)
		to_chat(user, SPAN_WARNING("[src] is not connected to a planetside platform."))
		return

	if(!active_pod)
		to_chat(user, SPAN_WARNING("[src] has no supply pod."))
		return

	if(active_pod.current_endpoint != src)
		to_chat(user, SPAN_WARNING("The pod is not currently docked at this shipboard pod dock."))
		return

	launch_pod(src, linked_endpoint, user)

/obj/structure/machinery/supply_endpoint/receiver/proc/launch_pod(
	obj/structure/machinery/supply_endpoint/origin,
	obj/structure/machinery/supply_endpoint/destination,
	mob/user
)
	if(busy)
		to_chat(user, SPAN_WARNING("[src] is currently busy."))
		return FALSE

	if(!active_pod)
		to_chat(user, SPAN_WARNING("No pod is assigned to [src]."))
		return FALSE

	if(active_pod.pod_state != SUPPLY_POD_DOCKED)
		to_chat(user, SPAN_WARNING("The pod is already in transit."))
		return FALSE

	if(active_pod.current_endpoint != origin)
		to_chat(user, SPAN_WARNING("The pod is not docked at the selected origin."))
		return FALSE

	if(!origin.has_valid_connection(destination))
		to_chat(user, SPAN_WARNING("The transfer connection is no longer valid."))
		return FALSE

	if(!active_pod.can_launch_payload(user))
		return FALSE
	if(!active_pod.has_launch_fuel(origin, destination, user))
		return FALSE

	busy = TRUE
	origin.busy = TRUE
	destination.busy = TRUE

	if(!active_pod.begin_transit(origin, destination))
		busy = FALSE
		origin.busy = FALSE
		destination.busy = FALSE
		return FALSE

	visible_message(SPAN_NOTICE("[src] launches its supply pod toward [destination]."))
	log_game("[key_name(user)] launched [active_pod] from [origin] toward [destination] at [get_area(origin)] ([origin.x], [origin.y], [origin.z]).")

	return TRUE

/obj/structure/machinery/supply_endpoint/receiver/proc/request_disconnect(mob/user)
	if(!linked_endpoint)
		to_chat(user, SPAN_WARNING("[src] is not connected."))
		return

	if(active_pod && active_pod.pod_state != SUPPLY_POD_DOCKED)
		to_chat(user, SPAN_WARNING("The connection cannot be broken while the pod is in transit."))
		return
	if(active_pod && active_pod.current_endpoint != src)
		to_chat(user, SPAN_WARNING("Return the supply pod to this shipboard pod dock before disconnecting."))
		return

	var/obj/structure/machinery/supply_endpoint/old_endpoint = linked_endpoint
	disconnect_endpoint()
	log_game("[key_name(user)] disconnected [src] from [old_endpoint] at [get_area(src)] ([x], [y], [z]).")
	to_chat(user, SPAN_NOTICE("The supply connection has been terminated."))

/obj/structure/machinery/supply_endpoint/receiver/proc/insert_metal(obj/item/attacking_item, mob/user)
	var/obj/structure/machinery/supply_endpoint/receiver/storage = get_metal_storage()
	if(istype(attacking_item, /obj/item/stack/material/steel))
		var/obj/item/stack/material/steel/steel = attacking_item
		var/needed = max(storage.get_metal_capacity() - storage.stored_metal, 0)

		if(!needed)
			to_chat(user, SPAN_WARNING("[src] already contains enough steel."))
			return TRUE

		var/inserted = min(steel.amount, needed)

		if(!steel.use(inserted))
			return TRUE

		storage.stored_metal += inserted

		to_chat(user, SPAN_NOTICE("You insert [inserted] steel sheet\s into [src]. It now contains [storage.stored_metal]/[storage.get_metal_capacity()]."))
		return TRUE

	return FALSE

/obj/structure/machinery/supply_endpoint/receiver/proc/get_metal_storage()
	return src

/obj/structure/machinery/supply_endpoint/receiver/proc/get_metal_capacity()
	return pod_metal_cost
