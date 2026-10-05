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
	/// Deployable planetside endpoints carry an internal charge and ignore area power.
	var/requires_external_power = TRUE

/obj/structure/machinery/supply_endpoint/Initialize()
	. = ..()

	if(!network_id)
		network_id = generate_supply_network_id()

	register_supply_endpoint()
	update_icon()

/obj/structure/machinery/supply_endpoint/Destroy()
	var/obj/structure/machinery/supply_endpoint/receiver/receiver
	if(istype(src, /obj/structure/machinery/supply_endpoint/receiver))
		receiver = src
	else if(istype(linked_endpoint, /obj/structure/machinery/supply_endpoint/receiver))
		receiver = linked_endpoint
	if(receiver?.active_pod?.transit_destination == src)
		receiver.active_pod.begin_recovery()
	else if(receiver && receiver != src && receiver.active_pod?.pod_state == SUPPLY_POD_DOCKED && receiver.active_pod.current_endpoint == src)
		receiver.active_pod.begin_emergency_recall(receiver)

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
	if(requires_external_power && (stat & NOPOWER))
		return FALSE
	return TRUE

/obj/structure/machinery/supply_endpoint/proc/is_valid_endpoint_type(obj/structure/machinery/supply_endpoint/target)
	return FALSE

/obj/structure/machinery/supply_endpoint/proc/within_supply_range(obj/structure/machinery/supply_endpoint/target)
	if(!target || QDELETED(target))
		return FALSE

	var/turf/our_turf = get_turf(src)
	var/turf/target_turf = get_turf(target)
	if(!our_turf || !target_turf)
		return FALSE

	if(SSatlas.current_map.allow_local_supply_transfers)
		return TRUE

	if(!SSatlas.current_map.use_overmap)
		return our_turf.z != target_turf.z && AreConnectedZLevels(our_turf.z, target_turf.z)

	var/obj/effect/overmap/visitable/our_sector = GLOB.map_sectors["[our_turf.z]"]
	var/obj/effect/overmap/visitable/target_sector = GLOB.map_sectors["[target_turf.z]"]
	if(!istype(our_sector) || !istype(target_sector) || our_sector == target_sector)
		return FALSE
	if(our_sector.z != target_sector.z)
		return FALSE

	return get_dist(our_sector, target_sector) <= max_teleport_range

/obj/structure/machinery/supply_endpoint/proc/has_valid_connection(obj/structure/machinery/supply_endpoint/target = linked_endpoint)
	if(!target || QDELETED(target))
		return FALSE
	if(linked_endpoint != target || target.linked_endpoint != src)
		return FALSE
	if(!is_valid_endpoint_type(target) || !target.is_valid_endpoint_type(src))
		return FALSE
	if(!is_operational() || !target.is_operational())
		return FALSE
	return within_supply_range(target)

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

/obj/structure/machinery/supply_endpoint/proc/can_accept_pod_arrival()
	var/turf/docking_turf = get_docking_turf()
	if(!docking_turf || docking_turf.density)
		return FALSE

	for(var/atom/movable/thing in docking_turf)
		if(isliving(thing))
			continue
		if(thing.density)
			return FALSE

	return TRUE

/obj/structure/machinery/supply_endpoint/proc/get_unloading_turfs()
	var/list/usable_turfs = list()
	for(var/turf/candidate in get_loading_turfs())
		if(candidate.density)
			continue

		var/blocked = FALSE
		for(var/atom/movable/thing in candidate)
			if(istype(thing, /obj/structure/supply_pod))
				continue
			if(thing.density)
				blocked = TRUE
				break

		if(!blocked)
			usable_turfs += candidate

	return usable_turfs

/obj/structure/machinery/supply_endpoint/ui_interact(mob/user, datum/tgui/ui)
	ui = SStgui.try_update_ui(user, src, ui)
	if(!ui)
		ui = new(user, src, "SupplyEndpoint", name, 520, 520)
		ui.open()

/obj/structure/machinery/supply_endpoint/ui_data(mob/user)
	var/list/data = list()
	data["network_id"] = network_id
	data["operational"] = is_operational()
	data["busy"] = busy
	data["linked"] = !!linked_endpoint
	data["linked_id"] = linked_endpoint?.network_id
	return data
