/obj/structure/machinery/supply_endpoint/receiver
	name = "shipboard supply receiver"
	desc = "A heavy cargo receiver capable of manufacturing and transferring orbital supply pods."

	var/obj/structure/supply_pod/active_pod
	var/stored_metal = 0
	var/pod_metal_cost = 10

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
	.["stored_metal"] = stored_metal
	.["pod_metal_cost"] = pod_metal_cost
	.["pod_exists"] = !!active_pod
	.["pod_docked"] = active_pod?.current_endpoint == src
	.["pod_state"] = active_pod?.get_state_name()
	.["pod_open"] = active_pod?.open
	.["pod_capacity"] = active_pod?.get_used_capacity() || 0
	.["pod_max_capacity"] = active_pod?.max_capacity || SUPPLY_POD_MAX_CAPACITY

/obj/structure/machinery/supply_endpoint/receiver/handle_control_action(action, list/params, mob/user)
	if(!is_operational())
		return

	switch(action)
		if("manufacture")
			manufacture_pod(user)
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

/obj/structure/machinery/supply_endpoint/receiver/proc/manufacture_pod(mob/user)
	var/obj/structure/machinery/supply_console/computer = linked_console
	if(busy || !computer || !computer.has_linked_pad())
		return FALSE
	if(active_pod)
		to_chat(user, SPAN_WARNING("[src] already has an assigned supply pod."))
		return FALSE

	if(stored_metal < pod_metal_cost)
		to_chat(user, SPAN_WARNING("[src] requires [pod_metal_cost] sheets of steel. It currently contains [stored_metal]."))
		return FALSE

	if(!has_clear_docking_area())
		to_chat(user, SPAN_WARNING("The receiver's docking area is obstructed."))
		return FALSE

	busy = TRUE
	visible_message(SPAN_NOTICE("[src] begins manufacturing a supply pod."))

	var/completed = do_after(user, SUPPLY_POD_MANUFACTURE_TIME, target = computer)
	if(!QDELETED(src))
		busy = FALSE
	if(!completed)
		to_chat(user, SPAN_WARNING("Pod manufacturing was interrupted."))
		return FALSE

	if(QDELETED(src) || QDELETED(computer) || !computer.has_linked_pad() || computer.linked_pad != src)
		return FALSE
	if(!is_operational() || !computer.is_operational() || active_pod || stored_metal < pod_metal_cost || !has_clear_docking_area())
		return FALSE

	stored_metal -= pod_metal_cost

	active_pod = new /obj/structure/supply_pod(get_docking_turf())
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
		to_chat(user, SPAN_WARNING("The pod is not currently docked at this receiver."))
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

	if(active_pod.contains_living_mob())
		to_chat(user, SPAN_DANGER("Biological material detected. Transfer aborted."))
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

	var/obj/structure/machinery/supply_endpoint/old_endpoint = linked_endpoint
	disconnect_endpoint()
	log_game("[key_name(user)] disconnected [src] from [old_endpoint] at [get_area(src)] ([x], [y], [z]).")
	to_chat(user, SPAN_NOTICE("The supply connection has been terminated."))

/obj/structure/machinery/supply_endpoint/receiver/proc/insert_metal(obj/item/attacking_item, mob/user)
	if(istype(attacking_item, /obj/item/stack/material/steel))
		var/obj/item/stack/material/steel/steel = attacking_item
		var/needed = max(pod_metal_cost - stored_metal, 0)

		if(!needed)
			to_chat(user, SPAN_WARNING("[src] already contains enough steel."))
			return TRUE

		var/inserted = min(steel.amount, needed)

		if(!steel.use(inserted))
			return TRUE

		stored_metal += inserted

		to_chat(user, SPAN_NOTICE("You insert [inserted] steel sheet\s into [src]. It now contains [stored_metal]/[pod_metal_cost]."))
		return TRUE

	return FALSE
