/obj/structure/machinery/supply_endpoint/platform
	name = "planetside supply platform"
	desc = "A deployable cargo platform designed to exchange supply pods with an orbital receiver."
	icon_state = "platform"
	use_power = POWER_USE_OFF
	requires_external_power = FALSE
	interact_offline = TRUE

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
	ui_interact(user)
	return TRUE

/obj/structure/machinery/supply_endpoint/platform/ui_data(mob/user)
	. = ..()
	.["endpoint_type"] = "platform"
	.["receivers"] = list()

	for(var/obj/structure/machinery/supply_endpoint/receiver/receiver in GLOB.supply_receivers)
		if(!receiver.is_operational() || receiver.linked_endpoint || !within_supply_range(receiver))
			continue
		.["receivers"] += list(list(
			"name" = receiver.name,
			"network_id" = receiver.network_id,
			"ref" = REF(receiver)
		))

	var/obj/structure/supply_pod/pod = get_docked_pod()
	.["pod_docked"] = !!pod
	.["pod_state"] = pod?.get_state_name()
	.["pod_open"] = pod?.open
	.["pod_capacity"] = pod?.get_used_capacity() || 0
	.["pod_max_capacity"] = pod?.max_capacity || SUPPLY_POD_MAX_CAPACITY

/obj/structure/machinery/supply_endpoint/platform/ui_act(action, list/params, datum/tgui/ui, datum/ui_state/state)
	. = ..()
	if(.)
		return
	if(!is_operational())
		return

	switch(action)
		if("connect")
			var/obj/structure/machinery/supply_endpoint/receiver/receiver = locate(params["ref"])
			if(receiver in GLOB.supply_receivers)
				receiver.begin_alignment(src, ui.user)
				return TRUE
		if("disconnect")
			request_disconnect(ui.user)
			return TRUE
		if("load")
			load_docked_pod(ui.user)
			return TRUE
		if("unload")
			unload_docked_pod(ui.user)
			return TRUE
		if("send")
			send_pod_to_receiver(ui.user)
			return TRUE

/obj/structure/machinery/supply_endpoint/platform/proc/request_disconnect(mob/user)
	if(!linked_endpoint)
		to_chat(user, SPAN_WARNING("[src] is not connected."))
		return

	var/obj/structure/machinery/supply_endpoint/receiver/receiver = linked_endpoint

	if(receiver.active_pod && receiver.active_pod.pod_state != SUPPLY_POD_DOCKED)
		to_chat(user, SPAN_WARNING("The connection cannot be broken while a pod is in transit."))
		return

	disconnect_endpoint()
	log_game("[key_name(user)] disconnected [src] from [receiver] at [get_area(src)] ([x], [y], [z]).")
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
	icon = 'icons/obj/hoists.dmi'
	icon_state = "hoist_case"
	w_class = WEIGHT_CLASS_BULKY

/obj/item/supply_platform_kit/attack_self(mob/user)
	if(!isturf(user.loc))
		return

	var/turf/deployment_turf = get_step(user, user.dir)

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
			if(thing == user)
				continue
			if(thing.density)
				to_chat(user, SPAN_WARNING("The deployment area is obstructed."))
				return FALSE

	return TRUE
