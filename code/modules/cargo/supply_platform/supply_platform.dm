/obj/structure/machinery/supply_endpoint/platform
	name = "planetside pod platform"
	desc = "A deployable landing platform designed to exchange cargo and personnel pods with a shipboard pod dock."
	use_power = POWER_USE_OFF
	requires_external_power = FALSE
	interact_offline = TRUE
	/// Persistent controller link; linked_endpoint is only the bay reserved for an active pod visit.
	var/obj/structure/machinery/supply_endpoint/receiver/horizon/linked_horizon

/obj/structure/machinery/supply_endpoint/platform/Destroy()
	linked_horizon?.disconnect_platform(src, null, TRUE)
	return ..()

/obj/structure/machinery/supply_endpoint/platform/is_connected()
	return linked_horizon || ..()

/obj/structure/machinery/supply_endpoint/platform/connect_endpoint(obj/structure/machinery/supply_endpoint/target, mob/user)
	if(istype(target, /obj/structure/machinery/supply_endpoint/receiver))
		var/obj/structure/machinery/supply_endpoint/receiver/receiver = target
		var/obj/structure/machinery/supply_endpoint/receiver/horizon/controller = receiver.get_connection_receiver()
		if(istype(controller))
			return controller.connect_platform(src, user)
	return ..()

/obj/structure/machinery/supply_endpoint/platform/has_valid_connection(obj/structure/machinery/supply_endpoint/target = linked_endpoint, check_range = TRUE)
	if(linked_horizon)
		return linked_horizon.has_bay_route(target, src, check_range)
	return ..()

/obj/structure/machinery/supply_endpoint/platform/is_valid_endpoint_type(obj/structure/machinery/supply_endpoint/target)
	return istype(target, /obj/structure/machinery/supply_endpoint/receiver)

/obj/structure/machinery/supply_endpoint/platform/register_supply_endpoint()
	GLOB.supply_platforms += src

/obj/structure/machinery/supply_endpoint/platform/unregister_supply_endpoint()
	GLOB.supply_platforms -= src

/obj/structure/machinery/supply_endpoint/platform/get_control_data(mob/user)
	. = ..()
	.["endpoint_type"] = "platform"
	.["receivers"] = list()
	if(linked_horizon)
		.["linked"] = TRUE
		.["linked_id"] = linked_horizon.network_id

	for(var/obj/structure/machinery/supply_endpoint/receiver/receiver in GLOB.supply_receivers)
		if(receiver.get_connection_receiver() != receiver || !receiver.can_accept_platform(src) || !within_supply_range(receiver))
			continue
		.["receivers"] += list(list(
			"name" = receiver.name,
			"network_id" = receiver.network_id,
			"ref" = REF(receiver)
		))

/obj/structure/machinery/supply_endpoint/platform/get_assigned_pod()
	var/obj/structure/machinery/supply_endpoint/receiver/receiver = linked_endpoint
	return receiver?.active_pod

/obj/structure/machinery/supply_endpoint/platform/handle_control_action(action, list/params, mob/user)
	if(!is_operational())
		return

	switch(action)
		if("connect")
			var/obj/structure/machinery/supply_endpoint/receiver/receiver = locate(params["ref"])
			if(receiver in GLOB.supply_receivers)
				receiver = receiver.get_connection_receiver()
				if(!receiver)
					return FALSE
				receiver.begin_alignment(src, user)
				return TRUE
		if("disconnect")
			request_disconnect(user)
			return TRUE
		if("load")
			load_docked_pod(user)
			return TRUE
		if("unload")
			unload_docked_pod(user)
			return TRUE
		if("send")
			send_pod_to_receiver(user)
			return TRUE

/obj/structure/machinery/supply_endpoint/platform/proc/request_disconnect(mob/user)
	if(linked_horizon)
		return linked_horizon.disconnect_platform(src, user)
	if(!linked_endpoint)
		to_chat(user, SPAN_WARNING("[src] is not connected."))
		return

	var/obj/structure/machinery/supply_endpoint/receiver/receiver = linked_endpoint

	if(receiver.active_pod && receiver.active_pod.pod_state != SUPPLY_POD_DOCKED)
		to_chat(user, SPAN_WARNING("The connection cannot be broken while a pod is in transit."))
		return
	if(receiver.active_pod && receiver.active_pod.current_endpoint != receiver)
		to_chat(user, SPAN_WARNING("Return the supply pod to the shipboard pod dock before disconnecting."))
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
