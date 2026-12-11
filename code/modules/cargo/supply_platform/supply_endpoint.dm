/obj/structure/machinery/supply_endpoint
	name = "supply endpoint"
	desc = "The landing pad of a cargo transfer platform, operated by a separate linked computer."
	// Editor marker; the actual floor is a separate, interactable slate grate.
	icon = 'icons/obj/machinery/resupply/supply_platform.dmi'
	icon_state = "platform_tile"
	color = COLOR_SLATE
	anchored = TRUE
	density = FALSE
	layer = CATWALK_LAYER

	var/network_id
	var/obj/structure/machinery/supply_endpoint/linked_endpoint
	var/obj/structure/machinery/supply_console/linked_console
	var/busy = FALSE
	var/max_teleport_range = 1
	/// Deployable planetside endpoints carry an internal charge and ignore area power.
	var/requires_external_power = TRUE
	var/console_link_range = 1
	/// Grating and corner rails belonging to this pad.
	var/list/platform_tiles = list()
	var/list/platform_railings = list()
	var/list/platform_border = list()

/obj/structure/machinery/supply_endpoint/Initialize(mapload, d = 0)
	. = ..()
	alpha = 0
	mouse_opacity = MOUSE_OPACITY_TRANSPARENT

	if(!network_id)
		network_id = generate_supply_network_id()

	register_supply_endpoint()
	build_platform()
	update_icon()

/obj/structure/machinery/supply_endpoint/LateInitialize()
	. = ..()
	var/obj/structure/machinery/supply_console/computer = locate() in get_console_turf()
	if(computer && !computer.linked_pad && !linked_console)
		computer.link_to_pad(src)

/obj/structure/machinery/supply_endpoint/Destroy()
	var/obj/structure/supply_pod/scheduled_pod = get_assigned_pod()
	if(scheduled_pod && (scheduled_pod.scheduled_origin == src || scheduled_pod.scheduled_destination == src))
		scheduled_pod.cancel_scheduled_launch()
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
	if(linked_console)
		linked_console.unlink_pad()
	// Unanchored or removed grates are independent salvage, no longer platform components.
	var/list/loading_turfs = get_loading_turfs()
	for(var/obj/structure/lattice/catwalk/indoor/grate/grate in platform_tiles)
		if(!QDELETED(grate) && grate.anchored && (grate.loc in loading_turfs))
			qdel(grate)
	platform_tiles.Cut()
	QDEL_LIST(platform_railings)
	QDEL_LIST(platform_border)
	return ..()

/obj/structure/machinery/supply_endpoint/powered(chan = -1, area/check_area = null)
	if(!requires_external_power)
		return TRUE
	return ..()

/obj/structure/machinery/supply_endpoint/power_change()
	. = ..()
	update_icon()

/obj/structure/machinery/supply_endpoint/update_icon()
	linked_console?.update_icon()

/// The pad itself is the centre tile. With dir = SOUTH, its separate computer sits southeast of it.
/obj/structure/machinery/supply_endpoint/proc/build_platform()
	var/turf/centre = get_docking_turf()
	if(!centre)
		return

	for(var/turf/T in RANGE_TURFS(SUPPLY_PAD_RADIUS, centre))
		// Leave pre-existing mapped flooring in place rather than stacking or owning it.
		var/obj/structure/lattice/existing_grate = locate() in T
		if(!existing_grate)
			var/tile_type = T == centre ? /obj/structure/lattice/catwalk/indoor/grate/slate : /obj/structure/lattice/catwalk/indoor/grate
			var/obj/structure/lattice/catwalk/indoor/grate/tile = new tile_type(T)
			platform_tiles += tile
		if(T.x != centre.x && T.y != centre.y)
			add_corner_railing(T, T.x < centre.x ? WEST : EAST)
			add_corner_railing(T, T.y < centre.y ? SOUTH : NORTH)
	build_platform_border(centre)
	// Every corner rail now exists and faces its final direction; refresh all connection variants.
	for(var/obj/structure/railing/railing in platform_railings)
		railing.update_icon()

/// A 5x5 outer ring: corner curbs, straight curbs, and a stair opening at the middle of each side.
/obj/structure/machinery/supply_endpoint/proc/build_platform_border(turf/centre)
	for(var/turf/T in RANGE_TURFS(SUPPLY_PAD_BORDER_RADIUS, centre))
		var/delta_x = T.x - centre.x
		var/delta_y = T.y - centre.y
		if(max(abs(delta_x), abs(delta_y)) <= SUPPLY_PAD_RADIUS)
			continue

		var/obj/effect/decal/border
		var/border_direction
		if(abs(delta_x) == SUPPLY_PAD_BORDER_RADIUS && abs(delta_y) == SUPPLY_PAD_BORDER_RADIUS)
			border = new /obj/effect/decal/curb/corner(T)
			// The four corner sprites use cardinal states; point their visible corner toward the pad.
			if(delta_x < 0)
				border_direction = delta_y < 0 ? SOUTH : WEST
			else
				border_direction = delta_y < 0 ? NORTH : EAST
		else
			if(abs(delta_x) == SUPPLY_PAD_BORDER_RADIUS)
				border_direction = delta_x < 0 ? WEST : EAST
			else
				border_direction = delta_y < 0 ? SOUTH : NORTH
			if(!delta_x || !delta_y)
				border = new /obj/effect/decal/exterior_stairs/half/center(T)
				if(!delta_y)
					border_direction = turn(border_direction, 180)
			else
				border = new /obj/effect/decal/curb(T)
		border.set_dir(border_direction)
		platform_border += border

/obj/structure/machinery/supply_endpoint/proc/add_corner_railing(turf/corner, railing_direction)
	// The console corner only has its outward east/west rail, regardless of pad orientation.
	if(corner == get_console_turf() && (railing_direction & (NORTH|SOUTH)))
		return
	var/obj/structure/railing/supply_platform/railing = new(corner)
	railing.set_dir(railing_direction)
	railing.update_icon()
	platform_railings += railing

/obj/structure/machinery/supply_endpoint/proc/generate_supply_network_id()
	return uppertext(copytext(md5("[REF(src)]-[world.time]-[rand()]"), 1, 7))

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

/obj/structure/machinery/supply_endpoint/proc/has_valid_connection(obj/structure/machinery/supply_endpoint/target = linked_endpoint, check_range = TRUE)
	if(!target || QDELETED(target))
		return FALSE
	if(linked_endpoint != target || target.linked_endpoint != src)
		return FALSE
	if(!is_valid_endpoint_type(target) || !target.is_valid_endpoint_type(src))
		return FALSE
	if(!is_operational() || !target.is_operational())
		return FALSE
	return !check_range || within_supply_range(target)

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

	if(is_connected())
		to_chat(user, SPAN_WARNING("[src] is already connected to another endpoint."))
		return FALSE

	if(target.is_connected())
		to_chat(user, SPAN_WARNING("[target] is already connected to another endpoint."))
		return FALSE

	if(!is_valid_endpoint_type(target))
		to_chat(user, SPAN_WARNING("[target] is not a compatible endpoint."))
		return FALSE

	if(!within_supply_range(target))
		to_chat(user, SPAN_WARNING("[target] is outside operational transfer range."))
		return FALSE

	return TRUE

/obj/structure/machinery/supply_endpoint/proc/is_connected()
	return !!linked_endpoint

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
	return get_turf(src)

/obj/structure/machinery/supply_endpoint/proc/get_console_turf()
	return get_step(src, turn(dir, 45))

/obj/structure/machinery/supply_endpoint/proc/get_loading_radius()
	return SUPPLY_PAD_RADIUS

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
	return get_supply_unloading_turfs(get_loading_turfs())

/obj/structure/machinery/supply_endpoint/proc/get_control_data(mob/user)
	var/list/data = list()
	data["network_id"] = network_id
	data["operational"] = is_operational()
	data["busy"] = busy
	data["linked"] = !!linked_endpoint
	data["linked_id"] = linked_endpoint?.network_id
	var/obj/structure/supply_pod/pod = get_assigned_pod()
	data["pod_exists"] = !!pod
	data["pod_docked"] = pod && pod.pod_state == SUPPLY_POD_DOCKED && pod.current_endpoint == src
	data["pod_state"] = pod?.get_state_name()
	data["pod_launch_scheduled"] = !!pod?.scheduled_launch_time
	data["pod_launch_eta"] = pod ? pod.get_remaining_launch_delay() : 0
	data["pod_open"] = pod?.open
	data["pod_personnel"] = istype(pod, /obj/structure/supply_pod/personnel)
	data["pod_capacity"] = pod ? pod.get_used_capacity() : 0
	data["pod_max_capacity"] = pod ? pod.max_capacity : SUPPLY_POD_MAX_CAPACITY
	data["pod_eta"] = pod ? pod.get_remaining_travel_time() : 0
	data["pod_incoming"] = pod && pod.transit_destination == src
	data["pod_destination"] = pod?.get_destination_name()
	data["pod_fuel"] = pod ? pod.get_fuel_amount() : 0
	data["pod_fuel_hydrogen"] = pod ? pod.fuel : 0
	data["pod_fuel_phoron"] = pod ? pod.phoron_fuel : 0
	data["pod_fuel_flights"] = pod ? pod.get_remaining_flights() : 0
	data["pod_fuel_capacity"] = SUPPLY_POD_FUEL_CAPACITY
	data["pod_can_send"] = pod && linked_endpoint && pod.has_launch_fuel(src, linked_endpoint)
	data["pod_can_drop"] = pod && pod.has_launch_fuel(src, null)
	return data

/obj/structure/machinery/supply_endpoint/proc/get_assigned_pod()
	return null

/obj/structure/machinery/supply_endpoint/proc/pod_returned(obj/structure/supply_pod/pod)
	return

/// A multi-bay receiver exposes each bay as an independent transfer endpoint.
/obj/structure/machinery/supply_endpoint/proc/get_controlled_pads()
	return list(src)

/obj/structure/machinery/supply_endpoint/proc/get_console_anchor()
	return src

/obj/structure/machinery/supply_endpoint/proc/get_console_distance(obj/structure/machinery/supply_console/computer)
	return get_dist(src, computer)

/obj/structure/machinery/supply_endpoint/proc/get_control_target(list/params)
	var/list/pads = get_controlled_pads()
	var/bay = isnull(params["bay"]) ? 1 : params["bay"]
	if(!isnum(bay) || bay != round(bay) || bay < 1 || bay > length(pads))
		return null
	return pads[bay]

/obj/structure/machinery/supply_endpoint/proc/any_bay_busy()
	for(var/obj/structure/machinery/supply_endpoint/pad in get_controlled_pads())
		if(pad.busy)
			return TRUE
	return FALSE

/obj/structure/machinery/supply_endpoint/proc/has_incoming_pod()
	for(var/obj/structure/machinery/supply_endpoint/pad in get_controlled_pads())
		var/obj/structure/supply_pod/pod = pad.get_assigned_pod()
		if(pod && pod.arrival_warned && pod.transit_destination == pad)
			return TRUE
	return FALSE

/obj/structure/machinery/supply_endpoint/proc/has_scheduled_departure()
	for(var/obj/structure/machinery/supply_endpoint/pad in get_controlled_pads())
		var/obj/structure/supply_pod/pod = pad.get_assigned_pod()
		if(pod && pod.scheduled_launch_time && pod.scheduled_origin == pad)
			return TRUE
	return FALSE

/obj/structure/machinery/supply_endpoint/proc/warn_pod_arrival(obj/structure/supply_pod/pod)
	var/remaining = pod.get_remaining_travel_time()
	visible_message(SPAN_DANGER("[src] sounds a landing alarm! Supply pod arriving in [remaining] seconds. Keep the landing tile clear!"))
	playsound(src, 'sound/machines/warning-buzzer.ogg', 50)
	GLOB.global_announcer.autosay("Supply pod arriving at [name] ([network_id]) in [remaining] seconds. Keep the landing tile clear.", "Supply Pod Oversight", "Operations")

/obj/structure/machinery/supply_endpoint/proc/handle_control_action(action, list/params, mob/user)
	return FALSE

/// Low painted rails with permanent collision; the middle of every side remains open for loading.
/obj/structure/railing/supply_platform
	icon_state = "railing0-0"
	anchored = TRUE
	density = TRUE
	can_wrench = FALSE
	can_screwdriver = FALSE
	color = "#895B0C"

/obj/structure/railing/supply_platform/Initialize()
	. = ..()
	// Material initialization supplies the steel properties; retain the pad's painted finish.
	color = initial(color)

/obj/structure/railing/supply_platform/get_icon_density()
	return FALSE
