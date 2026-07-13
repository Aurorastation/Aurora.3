/obj/structure/machinery/supply_endpoint/platform
	name = "planetside supply platform"
	desc = "A deployable cargo platform designed to exchange supply pods with an orbital receiver."
	icon_state = "platform"

	var/list/platform_tiles = list()

/obj/structure/machinery/supply_endpoint/platform/Initialize()
	. = ..()
	build_platform_tiles()

/obj/structure/machinery/supply_endpoint/platform/Destroy()
	for(var/obj/structure/supply_platform_tile/tile in platform_tiles)
		qdel(tile)

	platform_tiles.Cut()
	return ..()

/obj/structure/machinery/supply_endpoint/platform/is_valid_endpoint_type(obj/structure/machinery/supply_endpoint/target)
	return istype(target, /obj/structure/machinery/supply_endpoint/receiver)

/obj/structure/machinery/supply_endpoint/platform/register_supply_endpoint()
	GLOB.supply_platforms += src

/obj/structure/machinery/supply_endpoint/platform/unregister_supply_endpoint()
	GLOB.supply_platforms -= src

/obj/structure/machinery/supply_endpoint/platform/get_loading_radius()
	return SUPPLY_PLATFORM_PLANETSIDE_RADIUS

/obj/structure/machinery/supply_endpoint/platform/proc/build_platform_tiles()
	var/turf/centre = get_turf(src)

	for(var/turf/T in RANGE_TURFS(SUPPLY_PLATFORM_PLANETSIDE_RADIUS, centre))
		if(T == centre)
			continue

		var/obj/structure/supply_platform_tile/tile = new(T)
		tile.controller = src
		platform_tiles += tile

/obj/structure/machinery/supply_endpoint/platform/attack_hand(mob/user)
	. = ..()
	if(.)
		return

	if(!is_operational())
		to_chat(user, SPAN_WARNING("[src] is not operational."))
		return

	var/list/options = list()

	if(linked_endpoint)
		options += "Disconnect"

		var/obj/structure/machinery/supply_endpoint/receiver/receiver = linked_endpoint
		if(receiver.active_pod && receiver.active_pod.current_endpoint == src)
			options += "Load pod"
			options += "Unload pod"
			options += "Send pod to ship"
	else
		options += "Search for receiver"

	options += "Status"

	var/selection = tgui_input_list(
		user,
		"Select a platform operation.",
		"Supply Platform",
		options
	)

	switch(selection)
		if("Search for receiver")
			select_receiver(user)
		if("Disconnect")
			request_disconnect(user)
		if("Load pod")
			load_docked_pod(user)
		if("Unload pod")
			unload_docked_pod(user)
		if("Send pod to ship")
			send_pod_to_receiver(user)
		if("Status")
			show_status(user)

/obj/structure/machinery/supply_endpoint/platform/proc/select_receiver(mob/user)
	var/list/available_receivers = list()

	for(var/obj/structure/machinery/supply_endpoint/receiver/receiver in GLOB.supply_receivers)
		if(!receiver.is_operational())
			continue
		if(receiver.linked_endpoint)
			continue
		if(!within_supply_range(receiver))
			continue

		available_receivers["[receiver.name] — [receiver.network_id]"] = receiver

	if(!length(available_receivers))
		to_chat(user, SPAN_WARNING("No compatible supply receivers were detected."))
		return

	var/selection = tgui_input_list(
		user,
		"Select a supply receiver.",
		"Receiver Search",
		available_receivers
	)

	if(!selection)
		return

	var/obj/structure/machinery/supply_endpoint/receiver/selected_receiver = available_receivers[selection]
	if(selected_receiver)
		selected_receiver.begin_alignment(src, user)

/obj/structure/machinery/supply_endpoint/platform/proc/request_disconnect(mob/user)
	if(!linked_endpoint)
		to_chat(user, SPAN_WARNING("[src] is not connected."))
		return

	var/obj/structure/machinery/supply_endpoint/receiver/receiver = linked_endpoint

	if(receiver.active_pod && receiver.active_pod.pod_state == SUPPLY_POD_IN_TRANSIT)
		to_chat(user, SPAN_WARNING("The connection cannot be broken while a pod is in transit."))
		return

	disconnect_endpoint()
	to_chat(user, SPAN_NOTICE("The supply connection has been terminated."))

/obj/structure/machinery/supply_endpoint/platform/proc/get_docked_pod()
	var/obj/structure/machinery/supply_endpoint/receiver/receiver = linked_endpoint
	if(!receiver || !receiver.active_pod)
		return null
	if(receiver.active_pod.current_endpoint != src)
		return null
	return receiver.active_pod

/obj/structure/machinery/supply_endpoint/platform/proc/load_docked_pod(mob/user)
	var/obj/structure/supply_pod/pod = get_docked_pod()
	if(!pod)
		to_chat(user, SPAN_WARNING("There is no supply pod docked here."))
		return
	pod.load_from_endpoint(src, user)

/obj/structure/machinery/supply_endpoint/platform/proc/unload_docked_pod(mob/user)
	var/obj/structure/supply_pod/pod = get_docked_pod()
	if(!pod)
		to_chat(user, SPAN_WARNING("There is no supply pod docked here."))
		return
	pod.unload_to_endpoint(src, user)

/obj/structure/machinery/supply_endpoint/platform/proc/send_pod_to_receiver(mob/user)
	var/obj/structure/machinery/supply_endpoint/receiver/receiver = linked_endpoint
	var/obj/structure/supply_pod/pod = get_docked_pod()

	if(!receiver || !pod)
		to_chat(user, SPAN_WARNING("No supply pod is available."))
		return

	receiver.launch_pod(src, receiver, user)

/obj/structure/machinery/supply_endpoint/platform/proc/show_status(mob/user)
	to_chat(user, SPAN_NOTICE("<b>Platform ID:</b> [network_id]"))

	if(linked_endpoint)
		to_chat(user, SPAN_NOTICE("<b>Connected receiver:</b> [linked_endpoint.network_id]"))
	else
		to_chat(user, SPAN_WARNING("<b>Connection:</b> None"))


/obj/structure/supply_platform_tile
	name = "supply platform"
	desc = "A reinforced section of a cargo transfer platform."
	icon = 'icons/obj/machinery/resupply/supply_platform.dmi'
	icon_state = "platform_tile"
	anchored = TRUE
	density = FALSE

	var/obj/structure/machinery/supply_endpoint/controller

/obj/structure/supply_platform_tile/Destroy()
	controller = null
	return ..()

/obj/structure/supply_platform_tile/attack_hand(mob/user)
	if(controller)
		controller.attack_hand(user)
		return
	return ..()


/obj/item/supply_platform_kit
	name = "folded supply platform"
	desc = "A compact deployment kit containing a planetside cargo transfer platform."
	// icon = 'icons/obj/items/supply_platform.dmi'
	icon_state = "platform_kit"
	w_class = WEIGHT_CLASS_BULKY

/obj/item/supply_platform_kit/attack_self(mob/user)
	if(!isturf(user.loc))
		return

	var/turf/deployment_turf = get_turf(user)

	if(!can_deploy_at(deployment_turf, user))
		return

	to_chat(user, SPAN_NOTICE("You begin deploying [src]."))

	if(!do_after(user, SUPPLY_PLATFORM_DEPLOY_TIME, target = deployment_turf))
		return

	if(!can_deploy_at(deployment_turf, user))
		return

	new /obj/structure/machinery/supply_endpoint/platform(deployment_turf)
	qdel(src)

/obj/item/supply_platform_kit/proc/can_deploy_at(turf/deployment_turf, mob/user)
	if(!deployment_turf)
		return FALSE

	for(var/turf/T in RANGE_TURFS(SUPPLY_PLATFORM_PLANETSIDE_RADIUS, deployment_turf))
		if(T.density)
			to_chat(user, SPAN_WARNING("The deployment area is obstructed."))
			return FALSE

		for(var/atom/movable/thing in T)
			if(thing.density)
				to_chat(user, SPAN_WARNING("The deployment area is obstructed."))
				return FALSE

	return TRUE
