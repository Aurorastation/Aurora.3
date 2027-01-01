/obj/structure/supply_pod
	name = "supply pod"
	desc = "A reinforced automated cargo pod. Its safety systems prohibit the transport of living organisms."
	icon = 'icons/obj/machinery/resupply/supply_platform.dmi'
	icon_state = "supply_pod"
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
	var/arrival_time = 0
	var/launch_timer
	var/warning_timer
	var/arrival_warned = FALSE
	var/list/recovery_coordinates
	var/obj/effect/temp_visual/supply_pod_launch/launch_visual
	var/obj/effect/temp_visual/supply_pod_particles/exhaust/landing_exhaust
	var/obj/effect/supply_pod_transit/transit_container
	var/obj/effect/supply_pod_overmap_marker/overmap_marker
	var/turf/landing_turf
	/// Resting appearance to restore if another transfer interrupts the landing animation.
	var/landing_pixel_y
	var/landing_alpha
	var/landing_appearance_flags
	var/obj/effect/overmap/visitable/drop_site
	var/atom/drop_target
	var/datum/shuttle/drop_shuttle
	var/turf/drop_landing_turf
	var/one_way_delivery = FALSE
	/// Preserve the price paid even after a one-way delivery detaches from its receiver.
	var/construction_metal_cost = SUPPLY_POD_METAL_COST
	/// Hydrogen loaded from a computer's replaceable tank, separate from the payload/cabin.
	var/fuel = 0
	/// A pod may contain either hydrogen or phoron, never both.
	var/phoron_fuel = 0
	var/scheduled_launch_timer
	var/scheduled_launch_time = 0
	var/obj/structure/machinery/supply_console/scheduled_console
	var/obj/structure/machinery/supply_endpoint/scheduled_origin
	var/obj/structure/machinery/supply_endpoint/scheduled_destination
	var/atom/scheduled_drop_target
	var/mob/scheduled_user

/obj/structure/supply_pod/Destroy()
	cancel_scheduled_launch(FALSE)
	clear_transfer_timers()
	set_transfer_busy(FALSE)
	owning_receiver?.release_pod_route(src)
	if(owning_receiver && owning_receiver.active_pod == src)
		owning_receiver.active_pod = null

	owning_receiver = null
	current_endpoint = null
	transit_origin = null
	transit_destination = null
	recovery_turf = null
	recovery_coordinates = null
	clear_drop_target()

	. = ..()
	release_transit_container()

/obj/structure/supply_pod/attack_hand(mob/user)
	. = ..()
	if(.)
		return
	return handle_hand_interaction(user)

/// Shared hand checks run before the cargo or personnel pod's specific controls.
/obj/structure/supply_pod/proc/handle_hand_interaction(mob/user)
	if(pod_state != SUPPLY_POD_DOCKED)
		to_chat(user, SPAN_WARNING("[src] is currently in transit."))
		return

	if(open)
		close_pod(user)
	else
		open_pod(user)

/obj/structure/supply_pod/attackby(obj/item/attacking_item, mob/user, params)
	if(istype(attacking_item, /obj/item/weldingtool))
		if(!can_salvage())
			to_chat(user, SPAN_WARNING("The pod must be landed and completely empty before it can be dismantled."))
			return TRUE
		var/obj/item/weldingtool/welder = attacking_item
		if(!welder.isOn())
			to_chat(user, SPAN_WARNING("Light the welding tool first."))
			return TRUE
		if(!welder.use(0, user))
			return TRUE
		visible_message(SPAN_NOTICE("[visual_actor(user)] starts cutting [src] apart."))
		if(welder.use_tool(src, user, SUPPLY_POD_DISMANTLE_TIME, amount = 1, volume = 50, extra_checks = CALLBACK(src, PROC_REF(can_salvage))))
			salvage_pod(user)
		return TRUE
	return ..()

/obj/structure/supply_pod/mechanics_hints(mob/user, distance, is_adjacent)
	. = ..()
	. += "Once landed and completely empty, this pod can be cut apart with a lit welding tool to recover half its construction cost in steel sheets."

/obj/structure/supply_pod/proc/can_salvage()
	return !QDELETED(src) && pod_state == SUPPLY_POD_DOCKED && isturf(loc) && !length(contents)

/obj/structure/supply_pod/proc/salvage_pod(mob/user)
	// Recheck after tool use: contents or state may have changed during the cutting delay.
	if(!can_salvage())
		return FALSE
	var/refund = FLOOR(max(construction_metal_cost, 0) / 2, 1)
	if(refund)
		new /obj/item/stack/material/steel(get_turf(src), refund)
	visible_message(SPAN_NOTICE("[visual_actor(user)] finishes dismantling [src], recovering [refund] steel sheet\s."))
	qdel(src)
	return TRUE

/obj/structure/supply_pod/proc/open_pod(mob/user)
	if(open)
		return

	open = TRUE
	density = FALSE
	update_icon()

	visible_message(SPAN_NOTICE("[visual_actor(user)] opens [src]."))
	if(one_way_delivery)
		unload_delivery(user)

/obj/structure/supply_pod/proc/close_pod(mob/user)
	if(!open)
		return

	if(contains_living_mob())
		to_chat(user, SPAN_DANGER("[src]'s biological safety system prevents it from closing."))
		return

	open = FALSE
	density = TRUE
	update_icon()

	visible_message(SPAN_NOTICE("[visual_actor(user)] closes [src]."))

/obj/structure/supply_pod/update_icon()
	. = ..()
	icon_state = open ? "[initial(icon_state)]_open" : "[initial(icon_state)]"

/obj/structure/supply_pod/proc/contains_living_mob()
	return length(get_all_contents_of_type(/mob/living)) > 0

/obj/structure/supply_pod/proc/can_launch_payload(mob/user)
	if(contains_living_mob())
		to_chat(user, SPAN_DANGER("Biological material detected. Transfer aborted."))
		return FALSE
	return TRUE

/obj/structure/supply_pod/proc/get_launch_fuel_requirement(obj/structure/machinery/supply_endpoint/origin, obj/structure/machinery/supply_endpoint/destination)
	// An outbound pad transfer reserves its return leg. A homeward flight or one-way drop needs one leg.
	return destination && istype(origin, /obj/structure/machinery/supply_endpoint/receiver) ? 2 : 1

/obj/structure/supply_pod/proc/get_fuel_amount()
	return fuel + phoron_fuel

/obj/structure/supply_pod/proc/has_mixed_fuel()
	return fuel > 0 && phoron_fuel > 0

/obj/structure/supply_pod/proc/get_remaining_flights()
	if(has_mixed_fuel())
		return 0
	return fuel / SUPPLY_POD_FUEL_PER_FLIGHT + phoron_fuel / SUPPLY_POD_PHORON_PER_FLIGHT

/obj/structure/supply_pod/proc/has_launch_fuel(obj/structure/machinery/supply_endpoint/origin, obj/structure/machinery/supply_endpoint/destination, mob/user)
	if(has_mixed_fuel())
		if(user)
			to_chat(user, SPAN_WARNING("[src] cannot launch with mixed fuels. Its reserve must contain either hydrogen or phoron."))
		return FALSE
	var/required = get_launch_fuel_requirement(origin, destination)
	if(get_remaining_flights() < required)
		if(user)
			to_chat(user, SPAN_WARNING("[src] needs fuel for [required] flight\s[required > 1 ? ", including its return reserve" : ""]. Refuel it through the control computer."))
		return FALSE
	return TRUE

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
	if(scheduled_launch_time)
		return "Launch scheduled"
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

/obj/structure/supply_pod/proc/get_destination_name()
	if(scheduled_drop_target)
		return get_supply_drop_target_name(scheduled_drop_target)
	if(scheduled_destination)
		return "[scheduled_destination.name] ([scheduled_destination.network_id])"
	if(drop_target)
		return "[drop_site?.name] - [get_supply_drop_target_name(drop_target)]"
	return transit_destination?.name

/// A delivered pod needs no receiving pad: opening it releases cargo onto nearby clear tiles.
/obj/structure/supply_pod/proc/unload_delivery(mob/user)
	var/turf/centre = get_turf(src)
	if(!centre)
		return FALSE
	var/list/ground_turfs = list()
	for(var/turf/candidate in RANGE_TURFS(SUPPLY_PAD_RADIUS, centre))
		if(can_land_supply_pod(candidate, allow_shuttle_area = TRUE, arriving_pod = src))
			ground_turfs += candidate
	var/list/unloading_turfs = get_supply_unloading_turfs(ground_turfs)
	if(!length(unloading_turfs))
		to_chat(user, SPAN_WARNING("There is no clear space to unload the delivery."))
		return FALSE
	var/index = 1
	for(var/atom/movable/cargo in contents.Copy())
		cargo.forceMove(unloading_turfs[index])
		index = index % length(unloading_turfs) + 1
	return TRUE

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

/obj/structure/supply_pod/proc/get_remaining_launch_delay()
	return scheduled_launch_time ? get_countdown_seconds(scheduled_launch_time) : 0

/// Obstacle avoidance can leave a pod off-center, but still docked within its platform.
/obj/structure/supply_pod/proc/is_docked_at(obj/structure/machinery/supply_endpoint/endpoint)
	return !QDELETED(endpoint) && pod_state == SUPPLY_POD_DOCKED && current_endpoint == endpoint && isturf(loc) && (loc in endpoint.get_loading_turfs())

/// Normalize sub-tick floating-point noise before rounding the displayed seconds upward.
/// Flight and launch deadlines themselves retain their original precision.
/obj/structure/supply_pod/proc/get_countdown_seconds(deadline, current_time = world.time)
	if(deadline <= current_time)
		return 0
	// Timestamps use deciseconds. round(x) floors in DM; quantize integer hundredths
	// before converting to seconds, avoiding a fractional rounding step at the boundary.
	var/remaining_hundredths = round((deadline - current_time) * 10 + 0.5)
	return max(1, CEILING(remaining_hundredths / 100, 1))

/obj/structure/supply_pod/proc/schedule_launch(obj/structure/machinery/supply_console/computer, obj/structure/machinery/supply_endpoint/origin, obj/structure/machinery/supply_endpoint/destination, atom/zone, mob/user)
	if(scheduled_launch_time || !is_docked_at(origin))
		return FALSE
	if(!computer?.is_operational() || !computer.controls_pad(origin) || !origin.is_operational() || origin.busy)
		return FALSE
	if(!owning_receiver || QDELETED(owning_receiver) || owning_receiver.active_pod != src || !owning_receiver.is_operational() || owning_receiver.busy)
		return FALSE
	if(destination && (zone || destination.busy || !origin.has_valid_connection(destination)))
		return FALSE
	if(!destination && (!zone || origin != owning_receiver || !owning_receiver.is_valid_drop_target(zone)))
		return FALSE
	if(!can_launch_payload(user) || !has_launch_fuel(origin, destination, user))
		return FALSE
	scheduled_console = computer
	scheduled_origin = origin
	scheduled_destination = destination
	scheduled_drop_target = zone
	scheduled_user = user
	scheduled_launch_time = world.time + SUPPLY_POD_LAUNCH_DELAY
	origin.busy = TRUE
	if(destination)
		destination.busy = TRUE
	owning_receiver.busy = TRUE
	scheduled_launch_timer = addtimer(CALLBACK(src, PROC_REF(complete_scheduled_launch)), SUPPLY_POD_LAUNCH_DELAY, TIMER_STOPPABLE|TIMER_DELETE_ME)
	computer.update_icon()
	playsound(origin, 'sound/machines/warning-buzzer.ogg', 50)
	visible_message(SPAN_NOTICE("[src] is scheduled to launch in [SUPPLY_POD_LAUNCH_DELAY / (1 SECOND)] seconds."))
	return TRUE

/obj/structure/supply_pod/proc/cancel_scheduled_launch(notify = TRUE, release_route = TRUE)
	if(!scheduled_launch_time)
		return FALSE
	var/obj/structure/machinery/supply_console/computer = scheduled_console
	if(scheduled_launch_timer)
		deltimer(scheduled_launch_timer)
	scheduled_launch_timer = null
	scheduled_launch_time = 0
	if(scheduled_origin && !QDELETED(scheduled_origin))
		scheduled_origin.busy = FALSE
	if(scheduled_destination && !QDELETED(scheduled_destination))
		scheduled_destination.busy = FALSE
	if(owning_receiver && !QDELETED(owning_receiver))
		owning_receiver.busy = FALSE
		if(release_route && current_endpoint == owning_receiver)
			owning_receiver.release_pod_route(src)
	scheduled_console = null
	scheduled_origin = null
	scheduled_destination = null
	scheduled_drop_target = null
	scheduled_user = null
	if(computer && !QDELETED(computer))
		computer.update_icon()
	if(notify)
		visible_message(SPAN_NOTICE("[src]'s scheduled launch is cancelled."))
	return TRUE

/obj/structure/supply_pod/proc/complete_scheduled_launch()
	if(!scheduled_launch_time || world.time < scheduled_launch_time)
		return FALSE
	var/obj/structure/machinery/supply_console/computer = scheduled_console
	var/obj/structure/machinery/supply_endpoint/origin = scheduled_origin
	var/obj/structure/machinery/supply_endpoint/destination = scheduled_destination
	var/atom/zone = scheduled_drop_target
	var/obj/structure/machinery/supply_endpoint/receiver/receiver = owning_receiver
	var/mob/user = scheduled_user
	if(QDELETED(computer) || QDELETED(origin) || QDELETED(receiver) || receiver.active_pod != src)
		cancel_scheduled_launch()
		return FALSE
	if(!computer.is_operational() || !computer.controls_pad(origin) || !origin.is_operational() || !is_docked_at(origin))
		cancel_scheduled_launch()
		return FALSE
	// Unlock only for the existing launch procedures, which revalidate fuel, payload, and destination.
	cancel_scheduled_launch(FALSE, FALSE)
	var/launched = zone ? receiver.launch_drop(zone, user) : receiver.launch_pod(origin, destination, user)
	if(!launched)
		if(current_endpoint == receiver)
			receiver.release_pod_route(src)
		visible_message(SPAN_WARNING("[src]'s scheduled launch is cancelled because its departure checks failed."))
	return launched

/obj/structure/supply_pod/proc/begin_transit(obj/structure/machinery/supply_endpoint/origin, obj/structure/machinery/supply_endpoint/destination)
	if(scheduled_launch_time || pod_state != SUPPLY_POD_DOCKED || current_endpoint != origin)
		return FALSE
	if(!can_launch_payload(null))
		return FALSE
	var/turf/origin_turf = get_turf(src)
	if(!origin_turf)
		return FALSE
	if(!has_launch_fuel(origin, destination))
		return FALSE
	// Automatic emergency recovery is included in this flight's fuel allowance.
	if(phoron_fuel > 0)
		phoron_fuel -= SUPPLY_POD_PHORON_PER_FLIGHT
	else
		fuel -= SUPPLY_POD_FUEL_PER_FLIGHT

	clear_transfer_timers()
	clear_drop_target()
	open = FALSE
	density = TRUE
	update_icon()

	pod_state = SUPPLY_POD_LAUNCHING
	transit_origin = origin
	remember_recovery_turf(origin_turf)
	transit_destination = destination
	current_endpoint = null
	set_transfer_busy(TRUE)
	launch_visual = new(origin_turf, dir, src)
	playsound(src, 'sound/machines/thruster.ogg', 45)
	enter_transit()
	arrival_time = world.time + SUPPLY_POD_TRAVEL_TIME
	START_PROCESSING(SSprocessing, src)
	launch_timer = addtimer(CALLBACK(src, PROC_REF(finish_launch)), SUPPLY_POD_LAUNCH_TIME, TIMER_STOPPABLE|TIMER_DELETE_ME)
	warning_timer = addtimer(CALLBACK(src, PROC_REF(warn_arrival)), SUPPLY_POD_TRAVEL_TIME - SUPPLY_POD_WARNING_TIME, TIMER_STOPPABLE|TIMER_DELETE_ME)
	return TRUE

/obj/structure/supply_pod/proc/enter_transit()
	var/turf/anchor = get_turf(src)
	if(!anchor)
		anchor = get_recovery_turf()
	if(!anchor)
		return FALSE
	if(!transit_container || QDELETED(transit_container))
		transit_container = new(anchor, src)
	else if(!get_turf(transit_container))
		transit_container.forceMove(anchor)
	if(loc != transit_container)
		return forceMove(transit_container)
	return TRUE

/// Only release the carrier after the pod has moved out (or its movable parent has destroyed it).
/obj/structure/supply_pod/proc/release_transit_container()
	if(!transit_container)
		return
	transit_container.held_pod = null
	QDEL_NULL(transit_container)

/obj/structure/supply_pod/proc/begin_drop(obj/structure/machinery/supply_endpoint/receiver/origin, obj/effect/overmap/visitable/site, atom/zone, datum/shuttle/shuttle, turf/landing_turf)
	if(!begin_transit(origin, null))
		return FALSE
	drop_site = site
	drop_target = zone
	drop_shuttle = shuttle
	drop_landing_turf = landing_turf
	return TRUE

/obj/structure/supply_pod/proc/clear_drop_target()
	drop_site = null
	drop_target = null
	drop_shuttle = null
	drop_landing_turf = null

/obj/structure/supply_pod/proc/has_valid_drop_route()
	if(!drop_site || QDELETED(drop_site) || !drop_target || QDELETED(drop_target))
		return FALSE
	// Range limits acquisition and launch, not pursuit of an already accepted destination.
	if(!owning_receiver || QDELETED(owning_receiver) || !owning_receiver.is_operational() || !owning_receiver.can_target_drop_site(drop_site, check_range = FALSE))
		return FALSE
	if(istype(drop_target, /obj/structure/machinery/bluespace_beacon))
		return owning_receiver.can_target_drop_beacon(drop_target, check_range = FALSE) && owning_receiver.get_drop_site(drop_target) == drop_site
	if(!drop_shuttle || QDELETED(drop_shuttle))
		return FALSE
	// Revalidate the saved navpoint directly; discovery only lists sites still within launch range.
	return (drop_target.z in drop_site.map_z) && owning_receiver.get_drop_site(drop_target) == drop_site && (drop_target in drop_site.get_waypoints(drop_shuttle.name)) && !(get_area(drop_target) in SSshuttle.shuttle_areas)

// Use the same deadline as the UI countdown to complete a flight, including recovery.
// Processing continues inside the mapped transit container without a separate arrival callback.
/obj/structure/supply_pod/process(seconds_per_tick)
	if(!arrival_time || pod_state == SUPPLY_POD_DOCKED)
		return PROCESS_KILL
	if(overmap_marker)
		update_transit_view(overmap_marker)
	if(world.time < arrival_time)
		return
	if(pod_state == SUPPLY_POD_LAUNCHING)
		finish_launch()
	if(pod_state == SUPPLY_POD_IN_TRANSIT)
		attempt_arrival()
	else if(pod_state == SUPPLY_POD_RECOVERY_PENDING)
		attempt_recovery()
	else if(pod_state == SUPPLY_POD_ARRIVING)
		finish_landing()

/obj/structure/supply_pod/proc/finish_launch()
	if(launch_timer)
		deltimer(launch_timer)
	launch_timer = null
	QDEL_NULL(launch_visual)
	if(pod_state == SUPPLY_POD_LAUNCHING)
		pod_state = SUPPLY_POD_IN_TRANSIT
		start_overmap_marker(get_overmap_sector(transit_origin), drop_site || get_overmap_sector(transit_destination))

/obj/structure/supply_pod/proc/get_overmap_sector(atom/source)
	var/turf/source_turf = get_turf(source)
	return source_turf ? get_map_sector(source_turf) : null

/// A separate visual follows the flight; the real pod and its passengers retain their mapped area.
/obj/structure/supply_pod/proc/start_overmap_marker(obj/effect/overmap/visitable/origin, obj/effect/overmap/visitable/destination)
	if(!destination || QDELETED(destination) || !isturf(destination.loc) || arrival_time <= world.time)
		update_transit_view(null)
		QDEL_NULL(overmap_marker)
		return
	if(!overmap_marker || QDELETED(overmap_marker))
		if(!origin || QDELETED(origin) || !isturf(origin.loc) || origin.z != destination.z)
			return
		overmap_marker = new(get_turf(origin))
		overmap_marker.name = "[name] in transit"
	if(!overmap_marker.plot_route(destination, arrival_time))
		update_transit_view(null)
		QDEL_NULL(overmap_marker)
		return
	update_transit_view(overmap_marker)

/// Personnel pods use the flight marker as their occupants' remote eye.
/obj/structure/supply_pod/proc/update_transit_view(atom/view_target)
	return

/obj/structure/supply_pod/proc/get_remaining_travel_time()
	return get_countdown_seconds(arrival_time)

/obj/structure/supply_pod/proc/remember_recovery_turf(turf/target)
	recovery_turf = target
	recovery_coordinates = list(target.x, target.y, target.z)

/obj/structure/supply_pod/proc/get_recovery_turf()
	if(recovery_turf && !QDELETED(recovery_turf))
		return recovery_turf
	if(length(recovery_coordinates) == 3)
		return locate(recovery_coordinates[1], recovery_coordinates[2], recovery_coordinates[3])
	return get_turf(src)

/obj/structure/supply_pod/proc/clear_transfer_timers(keep_overmap_marker = FALSE)
	STOP_PROCESSING(SSprocessing, src)
	landing_turf = null
	QDEL_NULL(landing_exhaust)
	if(!keep_overmap_marker)
		update_transit_view(null)
		QDEL_NULL(overmap_marker)
	for(var/timer_id in list(launch_timer, warning_timer))
		if(timer_id)
			deltimer(timer_id)
	launch_timer = null
	warning_timer = null
	arrival_time = 0
	arrival_warned = FALSE
	QDEL_NULL(launch_visual)
	if(!isnull(landing_alpha))
		animate(src)
		pixel_y = landing_pixel_y
		alpha = landing_alpha
		appearance_flags = landing_appearance_flags
		landing_pixel_y = null
		landing_alpha = null
		landing_appearance_flags = null
	transit_destination?.linked_console?.update_icon()

/obj/structure/supply_pod/proc/warn_arrival()
	warning_timer = null
	if(pod_state != SUPPLY_POD_LAUNCHING && pod_state != SUPPLY_POD_IN_TRANSIT && pod_state != SUPPLY_POD_RECOVERY_PENDING)
		return
	var/atom/warning_source
	if(drop_target)
		if(!has_valid_drop_route())
			begin_recovery()
			return
		var/reselect_landing = !drop_landing_turf || QDELETED(drop_landing_turf)
		if(istype(drop_target, /obj/structure/machinery/bluespace_beacon) && drop_landing_turf)
			reselect_landing = reselect_landing || drop_landing_turf.z != drop_target.z || get_dist(drop_target, drop_landing_turf) > SUPPLY_POD_BEACON_RADIUS || !can_land_supply_pod(drop_landing_turf, allow_shuttle_area = TRUE, check_clearance = FALSE)
		if(reselect_landing)
			var/list/candidates = get_supply_drop_turfs(drop_target, drop_shuttle, check_clearance = FALSE)
			if(!length(candidates))
				begin_recovery()
				return
			drop_landing_turf = get_nearest_landing_turf(get_turf(drop_target), candidates)
		warning_source = drop_landing_turf
		if(!arrival_warned)
			arrival_warned = TRUE
			warning_source.visible_message(SPAN_DANGER("An incoming supply pod's landing alarm sounds overhead! Keep the landing zone clear!"))
			playsound(warning_source, 'sound/machines/warning-buzzer.ogg', 50)
			GLOB.global_announcer.autosay("One-way supply delivery arriving at [get_destination_name()] in [get_remaining_travel_time()] seconds. Keep the landing zone clear.", "Supply Pod Oversight", "Operations")
	else
		var/obj/structure/machinery/supply_endpoint/destination = transit_destination
		if(!destination || QDELETED(destination) || !destination.is_operational())
			if(pod_state != SUPPLY_POD_RECOVERY_PENDING)
				begin_recovery()
			return
		if(!destination.get_docking_turf())
			return
		if(!arrival_warned)
			arrival_warned = TRUE
			destination.warn_pod_arrival(src)
		destination.linked_console?.update_icon()
		warning_source = destination
	var/remaining = get_remaining_travel_time()
	if(remaining <= 5)
		playsound(warning_source, 'sound/machines/twobeep.ogg', 35)
	warning_timer = addtimer(CALLBACK(src, PROC_REF(warn_arrival)), 1 SECOND, TIMER_STOPPABLE|TIMER_DELETE_ME)

/obj/structure/supply_pod/proc/attempt_arrival()
	if(pod_state != SUPPLY_POD_IN_TRANSIT)
		return
	if(drop_target)
		if(!has_valid_drop_route())
			begin_recovery()
			return
		var/list/candidates = get_supply_drop_turfs(drop_target, drop_shuttle, check_clearance = FALSE)
		if(!length(candidates))
			begin_recovery()
			return
		if(!(drop_landing_turf in candidates))
			drop_landing_turf = get_nearest_landing_turf(get_turf(drop_target), candidates)
		finish_transit(null)
		return

	var/obj/structure/machinery/supply_endpoint/destination = transit_destination
	if(!destination || QDELETED(destination) || !transit_origin || QDELETED(transit_origin))
		begin_recovery()
		return
	if(!transit_origin.has_valid_connection(destination, check_range = FALSE))
		begin_recovery()
		return

	finish_transit(destination)

/obj/structure/supply_pod/proc/impact_docking_area(turf/docking_turf, atom/destination)
	if(!docking_turf)
		return

	// Snapshot the occupants: knockback moves them out of this turf during the impact.
	var/list/reserved_turfs = list()
	for(var/mob/living/victim in docking_turf.contents.Copy())
		docking_turf.visible_message(
			SPAN_DANGER("[visual_actor(victim)] is struck by an arriving supply pod!"),
			SPAN_DANGER("You are struck by an arriving supply pod!")
		)
		if(ishuman(victim))
			var/list/body_zones = BP_ALL_LIMBS
			var/limb_damage = SUPPLY_POD_IMPACT_DAMAGE * (1 - SUPPLY_POD_IMPACT_CHEST_SHARE) / (length(body_zones) - 1)
			for(var/body_zone in body_zones)
				var/damage = body_zone == BP_CHEST ? SUPPLY_POD_IMPACT_DAMAGE * SUPPLY_POD_IMPACT_CHEST_SHARE : limb_damage
				victim.apply_damage(damage, DAMAGE_BRUTE, body_zone, used_weapon = src, silent = TRUE)
				victim.apply_damage(damage, DAMAGE_PAIN, body_zone, used_weapon = src, silent = TRUE)
		else
			victim.apply_damage(SUPPLY_POD_IMPACT_DAMAGE, DAMAGE_BRUTE, BP_CHEST, used_weapon = src)
			victim.apply_damage(SUPPLY_POD_IMPACT_DAMAGE, DAMAGE_PAIN, BP_CHEST, used_weapon = src)
		victim.buckled_to?.unbuckle()
		victim.Stun(SUPPLY_POD_IMPACT_STUN)
		victim.Weaken(SUPPLY_POD_IMPACT_STUN)
		var/list/clear_turfs = get_impact_knockback_turfs(victim) - reserved_turfs
		if(length(clear_turfs))
			var/turf/target = pick(clear_turfs)
			if(victim.throw_at(target, 1, 1, spin = FALSE, gentle = TRUE, quickstart = FALSE))
				// A one-tile displacement must not continue drifting through the zone in zero gravity.
				victim.throwing.stop_in_space = TRUE
				reserved_turfs += target
		log_game("[key_name(victim)] was struck by [src] arriving at [destination] in [get_area(docking_turf)] ([docking_turf.x], [docking_turf.y], [docking_turf.z]).")

/obj/structure/supply_pod/proc/get_impact_knockback_turfs(atom/movable/victim)
	var/list/candidates = list()
	var/turf/origin = get_turf(victim)
	if(!origin)
		return candidates
	var/datum/can_pass_info/pass_info = new(victim, no_id = TRUE)
	for(var/direction in GLOB.alldirs)
		var/turf/target = get_step(origin, direction)
		if(!target || target.is_hole || istype(target, /turf/space) || !turf_clear(target))
			continue
		if(locate(/mob/living) in target)
			continue
		if(!origin.LinkBlockedWithAccess(target, pass_info))
			candidates += target
	return candidates

/// Move loose solid obstacles by one tile using their normal movement and border checks.
/obj/structure/supply_pod/proc/clear_landing_obstacles(turf/target)
	if(!target || target.density)
		return FALSE
	var/list/obstacles = list()
	for(var/atom/movable/obstacle in target)
		if(obstacle == src || isliving(obstacle) || (!obstacle.density && !istype(obstacle, /obj/structure/supply_pod)))
			continue
		if(obstacle.anchored || istype(obstacle, /obj/structure/supply_pod))
			return FALSE
		obstacles += obstacle
	for(var/atom/movable/obstacle as anything in obstacles)
		var/list/clear_turfs = get_impact_knockback_turfs(obstacle)
		var/moved = FALSE
		while(length(clear_turfs))
			var/turf/clear_turf = pick_n_take(clear_turfs)
			if(!is_supply_pod_landing_clear(clear_turf))
				continue
			if(obstacle.Move(clear_turf, get_dir(target, clear_turf)) && obstacle.loc != target)
				moved = TRUE
				target.visible_message(SPAN_WARNING("[src] shoves [visual_actor(obstacle)] aside as it lands!"))
				break
		if(!moved)
			return FALSE
	return is_supply_pod_landing_clear(target, src)

/obj/structure/supply_pod/proc/get_clear_landing_turfs(obj/structure/machinery/supply_endpoint/destination)
	if(drop_target)
		return get_supply_drop_turfs(drop_target, drop_shuttle, src)
	var/list/candidates = list()
	for(var/turf/target in destination?.get_loading_turfs())
		if(target.is_hole || (istype(target, /turf/space) && !(locate(/obj/structure/lattice/catwalk) in target)))
			continue
		if(is_supply_pod_landing_clear(target, src))
			candidates += target
	return candidates

/obj/structure/supply_pod/proc/get_nearest_landing_turf(turf/origin, list/candidates)
	var/nearest_distance
	var/list/nearest_turfs = list()
	for(var/turf/target as anything in candidates)
		if(target.z != origin.z)
			continue
		var/distance = get_dist(origin, target)
		if(!length(nearest_turfs) || distance < nearest_distance)
			nearest_distance = distance
			nearest_turfs = list(target)
		else if(distance == nearest_distance)
			nearest_turfs += target
	return length(nearest_turfs) ? pick(nearest_turfs) : null

/obj/structure/supply_pod/proc/finish_transit(obj/structure/machinery/supply_endpoint/destination)
	pod_state = SUPPLY_POD_ARRIVING
	var/turf/docking_turf = drop_target ? drop_landing_turf : destination?.get_docking_turf()

	if(!docking_turf)
		begin_recovery()
		return FALSE

	clear_transfer_timers()
	landing_turf = docking_turf
	forceMove(docking_turf)
	release_transit_container()
	// The pod is still airborne; allow people and roof fragments to pass beneath it.
	density = FALSE
	if(needs_roof_entry(docking_turf, destination))
		new /obj/effect/temp_visual/supply_pod_particles/roof_entry(docking_turf)
	new /obj/effect/temp_visual/supply_pod_particles/dust(docking_turf)
	landing_pixel_y = pixel_y
	landing_alpha = alpha
	landing_appearance_flags = appearance_flags
	appearance_flags &= ~TILE_BOUND
	pixel_y += 2 * world.icon_size
	alpha = 0
	landing_exhaust = new(src)
	vis_contents += landing_exhaust
	animate(src, pixel_y = landing_pixel_y, alpha = landing_alpha, time = SUPPLY_POD_LANDING_TIME, easing = QUAD_EASING|EASE_OUT)
	playsound(src, 'sound/machines/thruster.ogg', 45)
	arrival_time = world.time + SUPPLY_POD_LANDING_TIME
	arrival_warned = TRUE
	destination?.linked_console?.update_icon()
	START_PROCESSING(SSprocessing, src)
	return TRUE

/// A prepared pad has an approach aperture; an unprepared indoor drop must seal its entry.
/obj/structure/supply_pod/proc/needs_roof_entry(turf/docking_turf, obj/structure/machinery/supply_endpoint/destination)
	if(!drop_target || destination || !docking_turf || docking_turf.is_outside())
		return FALSE
	return !(locate(/obj/structure/machinery/supply_endpoint) in docking_turf)

/obj/structure/supply_pod/proc/finish_landing()
	if(pod_state != SUPPLY_POD_ARRIVING)
		return FALSE
	var/obj/structure/machinery/supply_endpoint/destination = transit_destination
	var/turf/docking_turf = landing_turf
	var/valid_destination = drop_target ? has_valid_drop_route() : (destination && !QDELETED(destination))
	var/beacon_drop = istype(drop_target, /obj/structure/machinery/bluespace_beacon)
	if(beacon_drop)
		valid_destination = valid_destination && docking_turf && docking_turf.z == drop_target.z && get_dist(drop_target, docking_turf) <= SUPPLY_POD_BEACON_RADIUS
	if(!valid_destination || !docking_turf || get_turf(src) != docking_turf)
		begin_recovery()
		return FALSE
	if(!is_supply_pod_landing_clear(docking_turf, src))
		clear_landing_obstacles(docking_turf)
	var/list/candidates = get_clear_landing_turfs(destination)
	if(!(docking_turf in candidates))
		var/turf/alternate = get_nearest_landing_turf(docking_turf, candidates)
		if(!alternate)
			begin_recovery()
			return FALSE
		docking_turf.visible_message(SPAN_WARNING("[src] shifts its descent to a nearby clear landing tile!"))
		forceMove(alternate)
		landing_turf = alternate
		if(drop_target)
			drop_landing_turf = alternate
		docking_turf = alternate
	// Movement callbacks may introduce a new obstruction; never apply impact to a blocked tile.
	if(!is_supply_pod_landing_clear(docking_turf, src))
		begin_recovery()
		return FALSE

	clear_transfer_timers()
	impact_docking_area(docking_turf, drop_target ? drop_target : destination)
	density = TRUE
	pod_state = SUPPLY_POD_DOCKED
	current_endpoint = destination
	set_transfer_busy(FALSE)
	transit_origin = null
	transit_destination = null
	remember_recovery_turf(docking_turf)
	destination?.pod_returned(src)
	if(drop_target)
		one_way_delivery = TRUE
		if(owning_receiver?.active_pod == src)
			owning_receiver.active_pod = null
		owning_receiver = null
		clear_drop_target()

	docking_turf.visible_message(SPAN_NOTICE("A supply pod touches down!"))
	return TRUE

/obj/structure/supply_pod/proc/begin_recovery()
	if(pod_state == SUPPLY_POD_RECOVERY_PENDING)
		return

	if(transit_destination && !QDELETED(transit_destination) && transit_destination != transit_origin)
		transit_destination.busy = FALSE
	var/obj/effect/overmap/visitable/recovery_departure = drop_site || get_overmap_sector(transit_destination)
	clear_transfer_timers(keep_overmap_marker = TRUE)
	clear_drop_target()
	pod_state = SUPPLY_POD_RECOVERY_PENDING
	transit_destination = transit_origin
	current_endpoint = null
	enter_transit()
	set_transfer_busy(TRUE)
	if(transit_origin && !QDELETED(transit_origin))
		transit_origin.visible_message(SPAN_WARNING("[transit_origin] reports a failed delivery and initiates pod recovery."))
	arrival_time = world.time + SUPPLY_POD_RECOVERY_DELAY
	start_overmap_marker(recovery_departure, get_overmap_sector(transit_origin))
	START_PROCESSING(SSprocessing, src)
	warn_arrival()

/obj/structure/supply_pod/proc/begin_emergency_recall(obj/structure/machinery/supply_endpoint/recovery_endpoint)
	if(pod_state != SUPPLY_POD_DOCKED || !recovery_endpoint || QDELETED(recovery_endpoint))
		return FALSE

	var/turf/origin_turf = get_turf(src)
	if(!origin_turf)
		return FALSE
	clear_transfer_timers()
	remember_recovery_turf(origin_turf)
	transit_origin = recovery_endpoint
	transit_destination = recovery_endpoint
	current_endpoint = null
	pod_state = SUPPLY_POD_RECOVERY_PENDING
	recovery_endpoint.busy = TRUE
	enter_transit()
	arrival_time = world.time + SUPPLY_POD_RECOVERY_DELAY
	start_overmap_marker(get_overmap_sector(origin_turf), get_overmap_sector(recovery_endpoint))
	START_PROCESSING(SSprocessing, src)
	warn_arrival()
	return TRUE

/obj/structure/supply_pod/proc/emergency_decommission()
	var/list/ejection_turfs = current_endpoint?.get_unloading_turfs()
	var/turf/fallback_turf = get_recovery_turf()
	if(!length(ejection_turfs) && fallback_turf)
		ejection_turfs = list(fallback_turf)
	if(!length(ejection_turfs))
		var/turf/current_turf = get_turf(src)
		if(current_turf)
			ejection_turfs = list(current_turf)

	if(length(ejection_turfs))
		var/ejection_index = 1
		for(var/atom/movable/cargo in contents.Copy())
			cargo.forceMove(ejection_turfs[ejection_index])
			if(ismob(cargo))
				var/mob/passenger = cargo
				passenger.reset_view()
			ejection_index++
			if(ejection_index > length(ejection_turfs))
				ejection_index = 1

	qdel(src)

/obj/structure/supply_pod/proc/attempt_recovery()
	if(pod_state != SUPPLY_POD_RECOVERY_PENDING)
		return

	var/obj/structure/machinery/supply_endpoint/recovery_endpoint = transit_origin
	if(recovery_endpoint && !QDELETED(recovery_endpoint) && recovery_endpoint.is_operational() && length(get_clear_landing_turfs(recovery_endpoint)))
		finish_transit(recovery_endpoint)
		recovery_endpoint.visible_message(SPAN_WARNING("[recovery_endpoint] begins an emergency pod landing."))
		return

	// Release cargo and the receiver's pod assignment if a controlled return is impossible.
	var/turf/fallback_turf = get_recovery_turf()
	if(fallback_turf)
		forceMove(fallback_turf)
		visible_message(SPAN_WARNING("[src] makes an uncontrolled emergency landing and ejects its cargo!"))
	clear_transfer_timers()
	set_transfer_busy(FALSE)
	emergency_decommission()

/obj/structure/supply_pod/proc/set_transfer_busy(new_busy)
	if(owning_receiver && !QDELETED(owning_receiver))
		owning_receiver.busy = new_busy
	if(transit_origin && !QDELETED(transit_origin))
		transit_origin.busy = new_busy
	if(transit_destination && !QDELETED(transit_destination))
		transit_destination.busy = new_busy

/// A visible broadcast dot, separate from sensor contacts and physical overmap projectiles.
/obj/effect/supply_pod_overmap_marker
	name = "pod in transit"
	icon = 'icons/effects/particles.dmi'
	icon_state = "dot"
	color = "#FFD166"
	plane = ABOVE_LIGHTING_PLANE
	layer = OVERMAP_SHUTTLE_LAYER + 0.1
	anchored = TRUE
	density = FALSE
	simulated = FALSE
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	var/obj/effect/overmap/visitable/destination
	var/last_update_time
	var/arrival_time
	var/flight_x
	var/flight_y

/obj/effect/supply_pod_overmap_marker/Initialize()
	. = ..()
	transform = matrix(3, 0, 0, 0, 3, 0)
	appearance_flags &= ~TILE_BOUND

/obj/effect/supply_pod_overmap_marker/Destroy()
	STOP_PROCESSING(SSfast_process, src)
	destination = null
	return ..()

/obj/effect/supply_pod_overmap_marker/proc/plot_route(obj/effect/overmap/visitable/target, deadline)
	if(!target || QDELETED(target) || !isturf(target.loc) || target.z != z || deadline <= world.time)
		return FALSE
	// Retarget recovery from the current flight position, rather than jumping back to a pad.
	if(destination)
		process(0)
	flight_x = x + pixel_x / world.icon_size
	flight_y = y + pixel_y / world.icon_size
	destination = target
	last_update_time = world.time
	arrival_time = deadline
	START_PROCESSING(SSfast_process, src)
	return TRUE

/obj/effect/supply_pod_overmap_marker/process(seconds_per_tick)
	if(!destination || QDELETED(destination) || !isturf(destination.loc) || destination.z != z)
		return
	// Close the remaining distance within the remaining time. A moving target changes speed
	// from the current position, rather than snapping the dot to a newly interpolated route.
	var/progress = clamp((world.time - last_update_time) / max(arrival_time - last_update_time, 1), 0, 1)
	var/map_span = SSatlas.current_map.overmap_size - 1
	var/delta_x = WRAP(destination.x - flight_x + map_span / 2, 0, map_span) - map_span / 2
	var/delta_y = WRAP(destination.y - flight_y + map_span / 2, 0, map_span) - map_span / 2
	// Re-evaluate the moving destination and take the short route across either map edge.
	var/map_x = WRAP(flight_x + delta_x * progress - 0.5, 0, map_span) + 0.5
	var/map_y = WRAP(flight_y + delta_y * progress - 0.5, 0, map_span) + 0.5
	var/turf/position = locate(round(map_x + 0.5), round(map_y + 0.5), z)
	if(!position)
		return
	if(loc != position)
		forceMove(position)
	flight_x = map_x
	flight_y = map_y
	last_update_time = world.time
	pixel_x = round((map_x - position.x) * world.icon_size + 0.5)
	pixel_y = round((map_y - position.y) * world.icon_size + 0.5)

/obj/effect/temp_visual/supply_pod_launch
	duration = SUPPLY_POD_LAUNCH_TIME
	randomdir = FALSE
	var/obj/effect/temp_visual/supply_pod_particles/exhaust/exhaust

/obj/effect/temp_visual/supply_pod_launch/Initialize(mapload, new_dir, obj/structure/supply_pod/pod)
	. = ..()
	if(!pod)
		return INITIALIZE_HINT_QDEL
	appearance = pod.appearance
	layer = ABOVE_HUMAN_LAYER
	appearance_flags &= ~TILE_BOUND
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	opacity = FALSE
	exhaust = new(src)
	vis_contents += exhaust
	new /obj/effect/temp_visual/supply_pod_particles/dust(get_turf(src))
	animate(src, pixel_y = pixel_y + 2 * world.icon_size, alpha = 0, time = duration, easing = QUAD_EASING|EASE_IN)

/obj/effect/temp_visual/supply_pod_launch/Destroy()
	QDEL_NULL(exhaust)
	return ..()

/// Keeps in-flight pods off the landing tile's contents list while preserving a real turf and area.
/obj/effect/supply_pod_transit
	name = "supply pod in transit"
	icon = null
	anchored = TRUE
	density = FALSE
	simulated = FALSE
	invisibility = INVISIBILITY_ABSTRACT
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT
	var/obj/structure/supply_pod/held_pod

/obj/effect/supply_pod_transit/Initialize(mapload, obj/structure/supply_pod/pod)
	. = ..()
	held_pod = pod

/obj/effect/supply_pod_transit/Destroy()
	// An externally deleted carrier must not delete its pod or the people inside it.
	var/obj/structure/supply_pod/pod = held_pod
	held_pod = null
	if(pod && !QDELETED(pod) && pod.loc == src)
		pod.transit_container = null
		pod.enter_transit()
	return ..()

/obj/effect/supply_pod_transit/ex_act(severity)
	return
