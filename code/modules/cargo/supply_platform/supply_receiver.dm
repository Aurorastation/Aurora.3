/obj/structure/machinery/supply_endpoint/receiver
	name = "shipboard supply receiver"
	desc = "A heavy cargo receiver capable of manufacturing and transferring orbital supply pods."
	icon_state = "receiver"

	var/obj/structure/supply_pod/active_pod
	var/stored_metal = 0
	var/pod_metal_cost = 10

/obj/structure/machinery/supply_endpoint/receiver/Destroy()
	if(active_pod)
		active_pod.owning_receiver = null
	return ..()

/obj/structure/machinery/supply_endpoint/receiver/is_valid_endpoint_type(obj/structure/machinery/supply_endpoint/target)
	return istype(target, /obj/structure/machinery/supply_endpoint/platform)

/obj/structure/machinery/supply_endpoint/receiver/register_supply_endpoint()
	GLOB.supply_receivers += src

/obj/structure/machinery/supply_endpoint/receiver/unregister_supply_endpoint()
	GLOB.supply_receivers -= src

/obj/structure/machinery/supply_endpoint/receiver/get_loading_radius()
	return SUPPLY_RECEIVER_LOADING_RADIUS

/obj/structure/machinery/supply_endpoint/receiver/attack_hand(mob/user)
	. = ..()
	if(.)
		return

	if(!is_operational())
		to_chat(user, SPAN_WARNING("[src] is not operational."))
		return

	var/list/options = list()

	if(!active_pod)
		options += "Manufacture pod"
	else if(active_pod.current_endpoint == src)
		options += "Load pod"
		options += "Unload pod"

		if(linked_endpoint)
			options += "Send pod planetside"

	if(linked_endpoint)
		options += "Disconnect"

	options += "Status"

	var/selection = tgui_input_list(
		user,
		"Select a receiver operation.",
		"Supply Receiver",
		options
	)

	switch(selection)
		if("Manufacture pod")
			manufacture_pod(user)
		if("Load pod")
			active_pod.load_from_endpoint(src, user)
		if("Unload pod")
			active_pod.unload_to_endpoint(src, user)
		if("Send pod planetside")
			send_pod_to_platform(user)
		if("Disconnect")
			request_disconnect(user)
		if("Status")
			show_status(user)

/obj/structure/machinery/supply_endpoint/receiver/proc/begin_alignment(obj/structure/machinery/supply_endpoint/platform/platform, mob/user)
	if(!can_connect_to(platform, user))
		return FALSE

	busy = TRUE
	platform.busy = TRUE

	visible_message(
		SPAN_NOTICE("[src] begins aligning its transfer array."),
		SPAN_NOTICE("You begin aligning [src] with [platform].")
	)

	if(!do_after(user, SUPPLY_RECEIVER_ALIGNMENT_TIME, target = src))
		busy = FALSE
		platform.busy = FALSE
		to_chat(user, SPAN_WARNING("Receiver alignment was interrupted."))
		return FALSE

	busy = FALSE
	platform.busy = FALSE

	if(!can_connect_to(platform, user))
		return FALSE

	return connect_endpoint(platform, user)

/obj/structure/machinery/supply_endpoint/receiver/proc/manufacture_pod(mob/user)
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

	if(!do_after(user, SUPPLY_POD_MANUFACTURE_TIME, target = src))
		busy = FALSE
		to_chat(user, SPAN_WARNING("Pod manufacturing was interrupted."))
		return FALSE

	busy = FALSE

	if(active_pod || !has_clear_docking_area())
		return FALSE

	stored_metal -= pod_metal_cost

	active_pod = new /obj/structure/supply_pod(get_docking_turf())
	active_pod.owning_receiver = src
	active_pod.current_endpoint = src
	active_pod.update_icon()

	visible_message(SPAN_NOTICE("[src] completes the construction of a supply pod."))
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

	if(active_pod.pod_state == SUPPLY_POD_IN_TRANSIT)
		to_chat(user, SPAN_WARNING("The pod is already in transit."))
		return FALSE

	if(active_pod.current_endpoint != origin)
		to_chat(user, SPAN_WARNING("The pod is not docked at the selected origin."))
		return FALSE

	if(origin.linked_endpoint != destination)
		to_chat(user, SPAN_WARNING("The transfer connection is no longer valid."))
		return FALSE

	if(!origin.within_supply_range(destination))
		to_chat(user, SPAN_WARNING("The destination is outside transfer range."))
		return FALSE

	if(!destination.has_clear_docking_area())
		to_chat(user, SPAN_WARNING("The destination docking area is obstructed."))
		return FALSE

	if(active_pod.contains_living_mob())
		to_chat(user, SPAN_DANGER("Biological material detected. Transfer aborted."))
		return FALSE

	busy = TRUE
	origin.busy = TRUE
	destination.busy = TRUE

	active_pod.begin_transit(destination)
	visible_message(SPAN_NOTICE("[src] launches its supply pod toward [destination]."))

	addtimer(CALLBACK(src, PROC_REF(complete_pod_transfer), origin, destination), SUPPLY_POD_TRAVEL_TIME)

	return TRUE

/obj/structure/machinery/supply_endpoint/receiver/proc/complete_pod_transfer(
	obj/structure/machinery/supply_endpoint/origin,
	obj/structure/machinery/supply_endpoint/destination
)
	busy = FALSE

	if(origin)
		origin.busy = FALSE
	if(destination)
		destination.busy = FALSE

	if(!active_pod || QDELETED(active_pod))
		return

	if(!origin || !destination || QDELETED(origin) || QDELETED(destination))
		active_pod.fail_transit()
		return

	if(origin.linked_endpoint != destination)
		active_pod.fail_transit()
		return

	if(!destination.has_clear_docking_area())
		active_pod.fail_transit()
		destination.visible_message(SPAN_WARNING("[destination] reports that its docking area is obstructed."))
		return

	active_pod.finish_transit(destination)

/obj/structure/machinery/supply_endpoint/receiver/proc/request_disconnect(mob/user)
	if(!linked_endpoint)
		to_chat(user, SPAN_WARNING("[src] is not connected."))
		return

	if(active_pod && active_pod.pod_state == SUPPLY_POD_IN_TRANSIT)
		to_chat(user, SPAN_WARNING("The connection cannot be broken while the pod is in transit."))
		return

	disconnect_endpoint()
	to_chat(user, SPAN_NOTICE("The supply connection has been terminated."))

/obj/structure/machinery/supply_endpoint/receiver/proc/show_status(mob/user)
	to_chat(user, SPAN_NOTICE("<b>Receiver ID:</b> [network_id]"))
	to_chat(user, SPAN_NOTICE("<b>Stored steel:</b> [stored_metal]/[pod_metal_cost]"))

	if(linked_endpoint)
		to_chat(user, SPAN_NOTICE("<b>Connected platform:</b> [linked_endpoint.network_id]"))
	else
		to_chat(user, SPAN_WARNING("<b>Connection:</b> None"))

	if(!active_pod)
		to_chat(user, SPAN_WARNING("<b>Supply pod:</b> None"))
	else if(active_pod.pod_state == SUPPLY_POD_IN_TRANSIT)
		to_chat(user, SPAN_NOTICE("<b>Supply pod:</b> In transit"))
	else
		to_chat(user, SPAN_NOTICE("<b>Supply pod:</b> Docked"))

/obj/structure/machinery/supply_endpoint/receiver/attackby(obj/item/attacking_item, mob/user, params)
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

	return ..()
