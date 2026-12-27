/// Two explicitly mapped landing pads sharing steel storage and a computer.
/// With SOUTH direction, map horizon at the lower landing position and horizon_bay
/// two tiles north of it. Grating, railings, and the computer are mapped separately.
/obj/structure/machinery/supply_endpoint/receiver/horizon
	name = "Horizon pod hub"
	desc = "A shipboard pod hub with two landing bays, operated through Horizon pod control."
	console_link_range = 5
	var/obj/structure/machinery/supply_endpoint/receiver/horizon_bay/second_bay
	var/list/connected_platforms = list()
	var/list/aligning_platforms = list()

/obj/structure/machinery/supply_endpoint/receiver/horizon/build_platform()
	if(!(dir in GLOB.cardinals))
		set_dir(SOUTH)

/obj/structure/machinery/supply_endpoint/receiver/horizon/LateInitialize()
	var/obj/structure/machinery/supply_endpoint/receiver/horizon_bay/bay = locate() in get_layout_turf(0, 2)
	if(bay)
		link_second_bay(bay)
	. = ..()
	auto_link_console()

/// Retry after assembling the bays, regardless of which mapped object initialized first.
/obj/structure/machinery/supply_endpoint/receiver/horizon/proc/auto_link_console()
	if(linked_console)
		return
	for(var/obj/structure/machinery/supply_console/computer in SSmachinery.machinery)
		if(!computer.linked_pad && computer.pad_in_range(src))
			computer.auto_link_pad()
			if(linked_console)
				return

/obj/structure/machinery/supply_endpoint/receiver/horizon/proc/link_second_bay(obj/structure/machinery/supply_endpoint/receiver/horizon_bay/bay)
	if(!bay || QDELETED(bay) || get_turf(bay) != get_layout_turf(0, 2))
		return FALSE
	if((second_bay && second_bay != bay) || (bay.assembly && bay.assembly != src))
		return FALSE
	second_bay = bay
	bay.assembly = src
	bay.set_dir(dir)
	bay.requires_external_power = requires_external_power
	if(linked_console?.has_linked_pad())
		bay.linked_console = linked_console
	bay.power_change()
	auto_link_console()
	return TRUE

/obj/structure/machinery/supply_endpoint/receiver/horizon/Destroy()
	for(var/obj/structure/machinery/supply_endpoint/platform/platform in connected_platforms.Copy())
		disconnect_platform(platform, null, TRUE)
	// The other mapped landing pad and scenery remain in place if Bay 1 is removed.
	linked_console?.unlink_pad()
	if(second_bay)
		second_bay.assembly = null
		if(second_bay.active_pod)
			if(second_bay.active_pod.pod_state != SUPPLY_POD_DOCKED)
				second_bay.active_pod.begin_recovery()
			else if(second_bay.active_pod.current_endpoint != second_bay)
				second_bay.active_pod.begin_emergency_recall(second_bay)
		second_bay = null
	return ..()

/obj/structure/machinery/supply_endpoint/receiver/horizon/proc/get_layout_turf(delta_x, delta_y)
	var/list/offset = rotate_shuttle_offset(delta_x, delta_y, dir2angle(dir) - dir2angle(SOUTH))
	return locate(x + offset[1], y + offset[2], z)

/obj/structure/machinery/supply_endpoint/receiver/horizon/get_controlled_pads()
	. = list(src)
	if(second_bay && !QDELETED(second_bay))
		. += second_bay

/obj/structure/machinery/supply_endpoint/receiver/horizon/get_console_distance(obj/structure/machinery/supply_console/computer)
	. = ..()
	var/list/loading_turfs = get_loading_turfs()
	if(second_bay && !QDELETED(second_bay))
		loading_turfs |= second_bay.get_loading_turfs()
	for(var/turf/T in loading_turfs)
		. = min(., get_dist(T, computer))

/obj/structure/machinery/supply_endpoint/receiver/horizon/get_metal_capacity()
	return 2 * pod_metal_cost

/obj/structure/machinery/supply_endpoint/receiver/horizon/can_accept_platform(obj/structure/machinery/supply_endpoint/platform/platform)
	if(!is_operational() || !linked_console?.is_operational() || !linked_console.controls_pad(src))
		return FALSE
	if(!istype(platform) || QDELETED(platform) || !platform.is_operational() || platform.busy || platform.is_connected())
		return FALSE
	return length(connected_platforms) + length(aligning_platforms) < 2 && within_supply_range(platform) && platform.within_supply_range(src)

/obj/structure/machinery/supply_endpoint/receiver/horizon/connect_endpoint(obj/structure/machinery/supply_endpoint/target, mob/user)
	return connect_platform(target, user)

/obj/structure/machinery/supply_endpoint/receiver/horizon/proc/connect_platform(obj/structure/machinery/supply_endpoint/platform/platform, mob/user)
	if(!can_accept_platform(platform))
		to_chat(user, SPAN_WARNING("Horizon pod control cannot accept that platform. It supports two connections and requires operational computers in range."))
		return FALSE
	connected_platforms += platform
	platform.linked_horizon = src
	platform.update_icon()
	update_icon()
	to_chat(user, SPAN_NOTICE("[platform] is connected to Horizon pod control."))
	return TRUE

/obj/structure/machinery/supply_endpoint/receiver/horizon/begin_alignment(obj/structure/machinery/supply_endpoint/platform/platform, mob/user)
	if(!can_accept_platform(platform))
		to_chat(user, SPAN_WARNING("Horizon pod control has no available connection, or one of the endpoints is unavailable."))
		return FALSE
	var/obj/structure/machinery/supply_console/computer = platform.linked_console
	if(!computer?.controls_pad(platform))
		return FALSE
	aligning_platforms += platform
	platform.busy = TRUE
	to_chat(user, SPAN_NOTICE("You begin aligning [platform] with Horizon pod control."))
	var/completed = do_after(user, SUPPLY_RECEIVER_ALIGNMENT_TIME, target = computer)
	if(!QDELETED(src))
		aligning_platforms -= platform
	if(!QDELETED(platform))
		platform.busy = FALSE
	if(!completed)
		to_chat(user, SPAN_WARNING("Receiver alignment was interrupted."))
		return FALSE
	if(QDELETED(src) || QDELETED(platform) || QDELETED(computer) || !computer.controls_pad(platform))
		return FALSE
	if(!connect_platform(platform, user))
		return FALSE
	log_game("[key_name(user)] aligned [platform] with Horizon pod control at [get_area(platform)] ([platform.x], [platform.y], [platform.z]).")
	return TRUE

/obj/structure/machinery/supply_endpoint/receiver/horizon/proc/disconnect_platform(obj/structure/machinery/supply_endpoint/platform/platform, mob/user, force = FALSE)
	if(!(platform in connected_platforms) || platform.linked_horizon != src)
		return FALSE
	var/obj/structure/machinery/supply_endpoint/receiver/bay = platform.linked_endpoint
	var/obj/structure/supply_pod/pod = bay?.active_pod
	if(force && pod && (pod.scheduled_origin == platform || pod.scheduled_destination == platform))
		pod.cancel_scheduled_launch()
	if(!force && (platform.busy || (pod && (pod.pod_state != SUPPLY_POD_DOCKED || pod.current_endpoint != bay))))
		to_chat(user, SPAN_WARNING("Return the platform's pod to the Horizon before disconnecting."))
		return FALSE
	connected_platforms -= platform
	platform.linked_horizon = null
	if(bay && bay.linked_endpoint == platform)
		bay.disconnect_endpoint(FALSE)
		if(force && pod && !QDELETED(pod))
			if(pod.pod_state != SUPPLY_POD_DOCKED)
				pod.begin_recovery()
			else if(pod.current_endpoint == platform)
				pod.begin_emergency_recall(bay)
	platform.update_icon()
	update_icon()
	to_chat(user, SPAN_NOTICE("The platform's connection to Horizon pod control has been terminated."))
	return TRUE

/obj/structure/machinery/supply_endpoint/receiver/horizon/proc/has_bay_route(obj/structure/machinery/supply_endpoint/receiver/bay, obj/structure/machinery/supply_endpoint/platform/platform, check_range = TRUE)
	if(!(bay in get_controlled_pads()) || !(platform in connected_platforms))
		return FALSE
	if(platform.linked_horizon != src || bay.linked_endpoint != platform || platform.linked_endpoint != bay)
		return FALSE
	return bay.is_operational() && platform.is_operational() && (!check_range || (bay.within_supply_range(platform) && platform.within_supply_range(bay)))

/obj/structure/machinery/supply_endpoint/receiver/horizon/has_valid_connection(obj/structure/machinery/supply_endpoint/target = linked_endpoint, check_range = TRUE)
	return has_bay_route(src, target, check_range)

/obj/structure/machinery/supply_endpoint/receiver/horizon/proc/can_send_to_platform(obj/structure/machinery/supply_endpoint/receiver/bay, obj/structure/machinery/supply_endpoint/platform/platform)
	if(!(bay in get_controlled_pads()) || !(platform in connected_platforms) || platform.linked_horizon != src)
		return FALSE
	if(!linked_console?.is_operational() || !linked_console.controls_pad(bay) || !bay.is_operational() || bay.busy || bay.linked_endpoint)
		return FALSE
	if(!platform.is_operational() || platform.busy || platform.linked_endpoint || !bay.within_supply_range(platform) || !platform.within_supply_range(bay))
		return FALSE
	var/obj/structure/supply_pod/pod = bay.active_pod
	return pod && pod.pod_state == SUPPLY_POD_DOCKED && pod.current_endpoint == bay && pod.has_launch_fuel(bay, platform)

/obj/structure/machinery/supply_endpoint/receiver/horizon/proc/launch_to_platform(obj/structure/machinery/supply_endpoint/receiver/bay, obj/structure/machinery/supply_endpoint/platform/platform, mob/user)
	if(!reserve_platform(bay, platform, user))
		return FALSE
	if(!bay.launch_pod(bay, platform, user))
		bay.disconnect_endpoint(FALSE)
		return FALSE
	return TRUE

/obj/structure/machinery/supply_endpoint/receiver/horizon/proc/reserve_platform(obj/structure/machinery/supply_endpoint/receiver/bay, obj/structure/machinery/supply_endpoint/platform/platform, mob/user)
	if(!can_send_to_platform(bay, platform))
		to_chat(user, SPAN_WARNING("Select an available connected platform and a fueled pod docked at the Horizon."))
		return FALSE
	// Reserve this destination only for the pod's visit, not for the platform's connection.
	bay.linked_endpoint = platform
	platform.linked_endpoint = bay
	return TRUE

/obj/structure/machinery/supply_endpoint/receiver/horizon/proc/populate_shared_controls(list/data, obj/structure/machinery/supply_endpoint/receiver/bay)
	data["shared_receiver"] = TRUE
	data["linked"] = !!length(connected_platforms)
	data["platforms"] = list()
	for(var/obj/structure/machinery/supply_endpoint/platform/platform in connected_platforms)
		data["platforms"] += list(list(
			"name" = platform.name,
			"network_id" = platform.network_id,
			"ref" = REF(platform),
			"can_send" = can_send_to_platform(bay, platform),
			"can_disconnect" = !platform.busy && !platform.linked_endpoint
		))

/obj/structure/machinery/supply_endpoint/receiver/horizon/get_control_data(mob/user)
	. = ..()
	populate_shared_controls(., src)

/obj/structure/machinery/supply_endpoint/receiver/horizon/handle_control_action(action, list/params, mob/user)
	if(action == "send")
		return launch_to_platform(src, locate(params["ref"]), user)
	return ..()

/obj/structure/machinery/supply_endpoint/receiver/horizon/release_pod_route(obj/structure/supply_pod/pod)
	if(active_pod == pod && linked_endpoint)
		disconnect_endpoint(FALSE)

/obj/structure/machinery/supply_endpoint/receiver/horizon/pod_returned(obj/structure/supply_pod/pod)
	if(pod.current_endpoint == src && pod.pod_state == SUPPLY_POD_DOCKED)
		release_pod_route(pod)

/// Map this landing pad two tiles behind horizon; both pads use the same computer.
/obj/structure/machinery/supply_endpoint/receiver/horizon_bay
	name = "Horizon pod bay 2"
	var/obj/structure/machinery/supply_endpoint/receiver/horizon/assembly

/obj/structure/machinery/supply_endpoint/receiver/horizon_bay/build_platform()
	return

/obj/structure/machinery/supply_endpoint/receiver/horizon_bay/LateInitialize()
	for(var/obj/structure/machinery/supply_endpoint/receiver/horizon/receiver in range(2, src))
		if(receiver.link_second_bay(src))
			break
	return ..()

/obj/structure/machinery/supply_endpoint/receiver/horizon_bay/Destroy()
	var/obj/structure/machinery/supply_console/computer = linked_console
	if(assembly?.second_bay == src)
		assembly.second_bay = null
	// The shared computer still controls Bay 1 if only Bay 2 is removed.
	linked_console = null
	assembly = null
	. = ..()
	computer?.update_icon()

/obj/structure/machinery/supply_endpoint/receiver/horizon_bay/get_console_anchor()
	return assembly

/obj/structure/machinery/supply_endpoint/receiver/horizon_bay/get_connection_receiver()
	return assembly

/obj/structure/machinery/supply_endpoint/receiver/horizon_bay/connect_endpoint(obj/structure/machinery/supply_endpoint/target, mob/user)
	return assembly?.connect_platform(target, user)

/obj/structure/machinery/supply_endpoint/receiver/horizon_bay/has_valid_connection(obj/structure/machinery/supply_endpoint/target = linked_endpoint, check_range = TRUE)
	return assembly?.has_bay_route(src, target, check_range)

/obj/structure/machinery/supply_endpoint/receiver/horizon_bay/get_control_data(mob/user)
	. = ..()
	assembly?.populate_shared_controls(., src)

/obj/structure/machinery/supply_endpoint/receiver/horizon_bay/handle_control_action(action, list/params, mob/user)
	if(action == "send")
		return assembly?.launch_to_platform(src, locate(params["ref"]), user)
	return ..()

/obj/structure/machinery/supply_endpoint/receiver/horizon_bay/release_pod_route(obj/structure/supply_pod/pod)
	if(active_pod == pod && linked_endpoint)
		disconnect_endpoint(FALSE)

/obj/structure/machinery/supply_endpoint/receiver/horizon_bay/pod_returned(obj/structure/supply_pod/pod)
	if(pod.current_endpoint == src && pod.pod_state == SUPPLY_POD_DOCKED)
		release_pod_route(pod)

/obj/structure/machinery/supply_endpoint/receiver/horizon_bay/get_metal_storage()
	return assembly ? assembly : src

/obj/structure/machinery/supply_endpoint/receiver/horizon_bay/within_supply_range(obj/structure/machinery/supply_endpoint/target)
	return assembly && !QDELETED(assembly) && assembly.within_supply_range(target)
