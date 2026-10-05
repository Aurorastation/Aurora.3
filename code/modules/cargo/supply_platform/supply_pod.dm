/obj/structure/supply_pod
	name = "supply pod"
	desc = "A reinforced automated cargo pod. Its safety systems prohibit the transport of living organisms."
	icon = 'icons/obj/machinery/resupply/supply_platform.dmi'
	icon_state = "droppod"
	anchored = TRUE
	density = TRUE

	var/obj/structure/machinery/supply_endpoint/receiver/owning_receiver
	var/obj/structure/machinery/supply_endpoint/current_endpoint
	var/obj/structure/machinery/supply_endpoint/transit_origin
	var/obj/structure/machinery/supply_endpoint/transit_destination
	var/turf/recovery_turf

	var/pod_state = SUPPLY_POD_DOCKED
	var/open = FALSE
	var/max_capacity = SUPPLY_POD_MAX_CAPACITY

/obj/structure/supply_pod/Destroy()
	if(owning_receiver && owning_receiver.active_pod == src)
		owning_receiver.active_pod = null

	owning_receiver = null
	current_endpoint = null
	transit_origin = null
	transit_destination = null
	recovery_turf = null

	return ..()

/obj/structure/supply_pod/attack_hand(mob/user)
	. = ..()
	if(.)
		return

	if(pod_state != SUPPLY_POD_DOCKED)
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
	return length(get_all_contents_of_type(/mob/living)) > 0

/obj/structure/supply_pod/proc/cargo_capacity_cost(atom/movable/cargo)
	var/cost = 0
	for(var/atom/movable/contained in cargo.get_all_contents())
		if(istype(contained, /obj/item))
			var/obj/item/cargo_item = contained
			cost += max(cargo_item.w_class, 1)
		else if(istype(contained, /obj/structure))
			cost += SUPPLY_POD_STRUCTURE_CAPACITY
		else if(!ismob(contained))
			cost++
	return cost

/obj/structure/supply_pod/proc/get_used_capacity()
	var/used_capacity = 0
	for(var/atom/movable/cargo in contents)
		used_capacity += cargo_capacity_cost(cargo)
	return used_capacity

/obj/structure/supply_pod/proc/get_state_name()
	switch(pod_state)
		if(SUPPLY_POD_DOCKED)
			return "Docked"
		if(SUPPLY_POD_LAUNCHING)
			return "Launching"
		if(SUPPLY_POD_IN_TRANSIT)
			return "In transit"
		if(SUPPLY_POD_ARRIVING)
			return "Arriving"
		if(SUPPLY_POD_RECOVERY_PENDING)
			return "Returning to origin"
	return "Unknown"

/obj/structure/supply_pod/proc/load_from_endpoint(obj/structure/machinery/supply_endpoint/endpoint, mob/user)
	if(pod_state != SUPPLY_POD_DOCKED)
		to_chat(user, SPAN_WARNING("[src] is currently in transit."))
		return FALSE

	if(current_endpoint != endpoint)
		to_chat(user, SPAN_WARNING("[src] is not docked at that endpoint."))
		return FALSE

	if(!open)
		to_chat(user, SPAN_WARNING("[src] must be opened before it can be loaded."))
		return FALSE

	var/loaded_objects = 0
	var/skipped_objects = 0
	var/used_capacity = get_used_capacity()

	for(var/turf/loading_turf in endpoint.get_loading_turfs())
		for(var/atom/movable/cargo in loading_turf)
			if(cargo == src || cargo == endpoint)
				continue
			if(ismob(cargo))
				continue
			if(cargo.anchored)
				continue
			if(length(cargo.get_all_contents_of_type(/mob/living)))
				to_chat(user, SPAN_DANGER("[cargo] contains biological material and was rejected."))
				continue

			var/cargo_cost = cargo_capacity_cost(cargo)
			if(used_capacity + cargo_cost > max_capacity)
				skipped_objects++
				continue

			cargo.forceMove(src)
			used_capacity += cargo_cost
			loaded_objects++

	to_chat(user, SPAN_NOTICE("Loaded [loaded_objects] object\s into [src] ([used_capacity]/[max_capacity] capacity)."))
	if(skipped_objects)
		to_chat(user, SPAN_WARNING("[skipped_objects] object\s did not fit in [src]."))
	return TRUE

/obj/structure/supply_pod/proc/unload_to_endpoint(obj/structure/machinery/supply_endpoint/endpoint, mob/user)
	if(pod_state != SUPPLY_POD_DOCKED)
		to_chat(user, SPAN_WARNING("[src] is currently in transit."))
		return FALSE

	if(current_endpoint != endpoint)
		to_chat(user, SPAN_WARNING("[src] is not docked at that endpoint."))
		return FALSE

	if(!open)
		to_chat(user, SPAN_WARNING("[src] must be opened before it can be unloaded."))
		return FALSE

	var/list/loading_turfs = endpoint.get_unloading_turfs()
	if(!length(loading_turfs))
		to_chat(user, SPAN_WARNING("There is no unobstructed space in the unloading area."))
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

/obj/structure/supply_pod/proc/begin_transit(obj/structure/machinery/supply_endpoint/origin, obj/structure/machinery/supply_endpoint/destination)
	if(pod_state != SUPPLY_POD_DOCKED || current_endpoint != origin)
		return FALSE
	var/turf/origin_turf = get_turf(src)
	if(!origin_turf)
		return FALSE

	if(open)
		open = FALSE
		density = TRUE
		update_icon()

	pod_state = SUPPLY_POD_LAUNCHING
	transit_origin = origin
	recovery_turf = origin_turf
	transit_destination = destination
	pod_state = SUPPLY_POD_IN_TRANSIT
	current_endpoint = null
	forceMove(null)
	addtimer(CALLBACK(src, PROC_REF(attempt_arrival)), SUPPLY_POD_TRAVEL_TIME)
	return TRUE

/obj/structure/supply_pod/proc/attempt_arrival()
	if(pod_state != SUPPLY_POD_IN_TRANSIT)
		return

	var/obj/structure/machinery/supply_endpoint/destination = transit_destination
	if(!destination || QDELETED(destination) || !transit_origin || QDELETED(transit_origin))
		begin_recovery()
		return
	if(!transit_origin.has_valid_connection(destination) || !destination.can_accept_pod_arrival())
		begin_recovery()
		return

	impact_docking_area(destination)
	finish_transit(destination)

/obj/structure/supply_pod/proc/impact_docking_area(obj/structure/machinery/supply_endpoint/destination)
	var/turf/docking_turf = destination.get_docking_turf()
	if(!docking_turf)
		return

	for(var/mob/living/victim in docking_turf)
		docking_turf.visible_message(
			SPAN_DANGER("[victim] is struck by an arriving supply pod!"),
			SPAN_DANGER("You are struck by an arriving supply pod!")
		)
		victim.apply_damage(SUPPLY_POD_IMPACT_DAMAGE, DAMAGE_BRUTE, BP_CHEST, used_weapon = src)
		victim.apply_damage(SUPPLY_POD_IMPACT_DAMAGE, DAMAGE_PAIN, BP_CHEST, used_weapon = src)
		log_game("[key_name(victim)] was struck by [src] arriving at [destination] in [get_area(docking_turf)] ([docking_turf.x], [docking_turf.y], [docking_turf.z]).")

/obj/structure/supply_pod/proc/finish_transit(obj/structure/machinery/supply_endpoint/destination)
	pod_state = SUPPLY_POD_ARRIVING
	var/turf/docking_turf = destination.get_docking_turf()

	if(!docking_turf)
		begin_recovery()
		return FALSE

	forceMove(docking_turf)

	pod_state = SUPPLY_POD_DOCKED
	current_endpoint = destination
	set_transfer_busy(FALSE)
	transit_origin = null
	transit_destination = null
	recovery_turf = docking_turf

	destination.visible_message(SPAN_NOTICE("A supply pod arrives at [destination]."))
	return TRUE

/obj/structure/supply_pod/proc/begin_recovery()
	if(pod_state == SUPPLY_POD_RECOVERY_PENDING)
		return

	if(transit_destination && !QDELETED(transit_destination) && transit_destination != transit_origin)
		transit_destination.busy = FALSE
	pod_state = SUPPLY_POD_RECOVERY_PENDING
	transit_destination = transit_origin
	if(transit_origin && !QDELETED(transit_origin))
		transit_origin.visible_message(SPAN_WARNING("[transit_origin] reports a failed delivery and initiates pod recovery."))
	addtimer(CALLBACK(src, PROC_REF(attempt_recovery)), SUPPLY_POD_RECOVERY_DELAY)

/obj/structure/supply_pod/proc/begin_emergency_recall(obj/structure/machinery/supply_endpoint/recovery_endpoint)
	if(pod_state != SUPPLY_POD_DOCKED || !recovery_endpoint || QDELETED(recovery_endpoint))
		return FALSE

	recovery_turf = get_turf(src)
	transit_origin = recovery_endpoint
	transit_destination = recovery_endpoint
	current_endpoint = null
	pod_state = SUPPLY_POD_RECOVERY_PENDING
	recovery_endpoint.busy = TRUE
	forceMove(null)
	addtimer(CALLBACK(src, PROC_REF(attempt_recovery)), SUPPLY_POD_RECOVERY_DELAY)
	return TRUE

/obj/structure/supply_pod/proc/emergency_decommission()
	var/list/ejection_turfs = current_endpoint?.get_unloading_turfs()
	if(!length(ejection_turfs) && recovery_turf)
		ejection_turfs = list(recovery_turf)
	if(!length(ejection_turfs))
		var/turf/current_turf = get_turf(src)
		if(current_turf)
			ejection_turfs = list(current_turf)

	if(length(ejection_turfs))
		var/ejection_index = 1
		for(var/atom/movable/cargo in contents.Copy())
			cargo.forceMove(ejection_turfs[ejection_index])
			ejection_index++
			if(ejection_index > length(ejection_turfs))
				ejection_index = 1

	qdel(src)

/obj/structure/supply_pod/proc/attempt_recovery()
	if(pod_state != SUPPLY_POD_RECOVERY_PENDING)
		return

	var/obj/structure/machinery/supply_endpoint/recovery_endpoint = transit_origin
	if(recovery_endpoint && !QDELETED(recovery_endpoint) && recovery_endpoint.is_operational() && recovery_endpoint.can_accept_pod_arrival())
		impact_docking_area(recovery_endpoint)
		finish_transit(recovery_endpoint)
		recovery_endpoint.visible_message(SPAN_WARNING("[recovery_endpoint] completes an emergency pod recall."))
		return

	// The original docking turf is the final fallback. Cargo must never remain trapped in nullspace.
	if(recovery_turf)
		forceMove(recovery_turf)
		pod_state = SUPPLY_POD_DOCKED
		current_endpoint = null
		set_transfer_busy(FALSE)
		transit_origin = null
		transit_destination = null
		visible_message(SPAN_WARNING("[src] makes an uncontrolled emergency landing."))
		return

	set_transfer_busy(FALSE)
	qdel(src)

/obj/structure/supply_pod/proc/set_transfer_busy(new_busy)
	if(owning_receiver && !QDELETED(owning_receiver))
		owning_receiver.busy = new_busy
	if(transit_origin && !QDELETED(transit_origin))
		transit_origin.busy = new_busy
	if(transit_destination && !QDELETED(transit_destination))
		transit_destination.busy = new_busy
