/obj/structure/supply_pod
	name = "supply pod"
	desc = "A reinforced automated cargo pod. Its safety systems prohibit the transport of living organisms."
	icon = 'icons/obj/machinery/resupply/supply_platform.dmi'
	icon_state = "droppod"
	anchored = TRUE
	density = TRUE

	var/obj/structure/machinery/supply_endpoint/receiver/owning_receiver
	var/obj/structure/machinery/supply_endpoint/current_endpoint
	var/obj/structure/machinery/supply_endpoint/transit_destination

	var/pod_state = SUPPLY_POD_DOCKED
	var/open = FALSE

/obj/structure/supply_pod/Destroy()
	if(owning_receiver && owning_receiver.active_pod == src)
		owning_receiver.active_pod = null

	owning_receiver = null
	current_endpoint = null
	transit_destination = null

	return ..()

/obj/structure/supply_pod/attack_hand(mob/user)
	. = ..()
	if(.)
		return

	if(pod_state == SUPPLY_POD_IN_TRANSIT)
		to_chat(user, SPAN_WARNING("[src] is currently in transit."))
		return

	if(open)
		close_pod(user)
	else
		open_pod(user)

/obj/structure/supply_pod/proc/open_pod(mob/user)
	if(open)
		return

	open = TRUE
	density = FALSE
	update_icon()

	visible_message(SPAN_NOTICE("[user] opens [src]."))

/obj/structure/supply_pod/proc/close_pod(mob/user)
	if(!open)
		return

	if(contains_living_mob())
		to_chat(user, SPAN_DANGER("[src]'s biological safety system prevents it from closing."))
		return

	open = FALSE
	density = TRUE
	update_icon()

	visible_message(SPAN_NOTICE("[user] closes [src]."))

/obj/structure/supply_pod/update_icon()
	. = ..()
	icon_state = open ? "[initial(icon_state)]_open" : "[initial(icon_state)]"

/obj/structure/supply_pod/proc/contains_living_mob()
	for(var/mob/living/living_mob in contents)
		return TRUE
	return FALSE

/obj/structure/supply_pod/proc/load_from_endpoint(obj/structure/machinery/supply_endpoint/endpoint, mob/user)
	if(pod_state == SUPPLY_POD_IN_TRANSIT)
		to_chat(user, SPAN_WARNING("[src] is currently in transit."))
		return FALSE

	if(current_endpoint != endpoint)
		to_chat(user, SPAN_WARNING("[src] is not docked at that endpoint."))
		return FALSE

	if(!open)
		to_chat(user, SPAN_WARNING("[src] must be opened before it can be loaded."))
		return FALSE

	var/loaded_objects = 0

	for(var/turf/loading_turf in endpoint.get_loading_turfs())
		for(var/atom/movable/cargo in loading_turf)
			if(cargo == src || cargo == endpoint)
				continue
			if(ismob(cargo))
				continue
			if(cargo.anchored)
				continue

			cargo.forceMove(src)
			loaded_objects++

	to_chat(user, SPAN_NOTICE("Loaded [loaded_objects] object\s into [src]."))
	return TRUE

/obj/structure/supply_pod/proc/unload_to_endpoint(obj/structure/machinery/supply_endpoint/endpoint, mob/user)
	if(pod_state == SUPPLY_POD_IN_TRANSIT)
		to_chat(user, SPAN_WARNING("[src] is currently in transit."))
		return FALSE

	if(current_endpoint != endpoint)
		to_chat(user, SPAN_WARNING("[src] is not docked at that endpoint."))
		return FALSE

	if(!open)
		to_chat(user, SPAN_WARNING("[src] must be opened before it can be unloaded."))
		return FALSE

	var/list/loading_turfs = endpoint.get_loading_turfs()
	if(!length(loading_turfs))
		return FALSE

	var/unloaded_objects = 0
	var/next_turf_index = 1

	for(var/atom/movable/cargo in contents.Copy())
		if(ismob(cargo))
			continue

		var/turf/target_turf = loading_turfs[next_turf_index]
		cargo.forceMove(target_turf)
		unloaded_objects++

		next_turf_index++
		if(next_turf_index > length(loading_turfs))
			next_turf_index = 1

	to_chat(user, SPAN_NOTICE("Unloaded [unloaded_objects] object\s from [src]."))
	return TRUE

/obj/structure/supply_pod/proc/begin_transit(obj/structure/machinery/supply_endpoint/destination)
	if(open)
		open = FALSE
		density = TRUE
		update_icon()

	pod_state = SUPPLY_POD_IN_TRANSIT
	current_endpoint = null
	transit_destination = destination
	forceMove(null)

/obj/structure/supply_pod/proc/finish_transit(obj/structure/machinery/supply_endpoint/destination)
	var/turf/docking_turf = destination.get_docking_turf()

	if(!docking_turf)
		fail_transit()
		return FALSE

	forceMove(docking_turf)

	pod_state = SUPPLY_POD_DOCKED
	current_endpoint = destination
	transit_destination = null

	destination.visible_message(SPAN_NOTICE("A supply pod arrives at [destination]."))
	return TRUE

/obj/structure/supply_pod/proc/fail_transit()
	/*
	 * Return the pod to the owning receiver when possible, preventing cargo
	 * from becoming permanently trapped in nullspace.
	 */
	if(owning_receiver && !QDELETED(owning_receiver) && owning_receiver.has_clear_docking_area())
		finish_transit(owning_receiver)
		owning_receiver.visible_message(SPAN_WARNING("[owning_receiver] performs an emergency pod recall."))
		return

	pod_state = SUPPLY_POD_IN_TRANSIT
	current_endpoint = null
	transit_destination = null
