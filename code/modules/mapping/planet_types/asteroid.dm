/obj/effect/overmap/visitable/sector/exoplanet/barren/asteroid
	name = "mineral asteroid"
	desc = "A large, resource rich asteroid."
	massvolume = "~0.02"
	surfacegravity = "0.04~"
	surface_color = COLOR_GRAY
	scanimage = "asteroid.png"
	possible_themes = list(/datum/exoplanet_theme/barren/asteroid)
	rock_colors = list(COLOR_ASTEROID_ROCK)
	planetary_area = /area/exoplanet/barren/asteroid
	ruin_planet_type = PLANET_ASTEROID
	ruin_allowed_tags = RUIN_AIRLESS|RUIN_LOWPOP|RUIN_MINING|RUIN_SCIENCE|RUIN_HOSTILE|RUIN_WRECK|RUIN_NATURAL

	place_near_main = list(1, 1)

	unit_test_groups = list(2)

	soil_data = list("Rich aluminium oxide layer", "Rich iron oxide layer", "Rich silver dust layer", "Rich gold dust layer", "Low density silicon dioxide layer", "Large rock particle layer")

	var/obj/effect/overmap/visitable/ship/tethered_to
	var/obj/structure/machinery/asteroid_tether_beacon/tether_beacon

/obj/effect/overmap/visitable/sector/exoplanet/barren/asteroid/update_icon()
	icon_state = "asteroid[rand(1,3)]"

/obj/effect/overmap/visitable/sector/exoplanet/barren/asteroid/generate_planet_image()
	skybox_image = image('icons/skybox/skybox_rock_128.dmi', "bigrock")
	skybox_image.color = pick(rock_colors)
	skybox_image.pixel_x = rand(0,64)
	skybox_image.pixel_y = rand(128,256)
	skybox_image.appearance_flags = DEFAULT_APPEARANCE_FLAGS | RESET_COLOR
	skybox_image.blend_mode = BLEND_OVERLAY

/obj/effect/overmap/visitable/sector/exoplanet/barren/asteroid/generate_atmosphere()
	atmosphere = null

/// Chebyshev distance on the wrapping overmap, whose playable coordinates are 1 through size - 1.
/obj/effect/overmap/visitable/sector/exoplanet/barren/asteroid/proc/get_tether_distance(atom/target)
	if(!target || QDELETED(target) || !isturf(loc) || !isturf(target.loc) || z != target.z)
		return INFINITY
	var/map_span = SSatlas.current_map.overmap_size - 1
	var/delta_x = abs(x - target.x)
	var/delta_y = abs(y - target.y)
	return max(min(delta_x, map_span - delta_x), min(delta_y, map_span - delta_y))

/obj/effect/overmap/visitable/sector/exoplanet/barren/asteroid/proc/connect_tether(obj/effect/overmap/visitable/ship/sccv_horizon/horizon, obj/structure/machinery/asteroid_tether_beacon/beacon)
	if(!horizon || QDELETED(horizon) || !beacon || QDELETED(beacon))
		return FALSE

	if(tethered_to)
		return FALSE

	if(horizon.tethered_asteroid)
		return FALSE

	if(get_tether_distance(horizon) > beacon.anchor_range)
		return FALSE
	if(beacon.linked_asteroid != src || !beacon.is_operational() || beacon.busy)
		return FALSE

	tethered_to = horizon
	tether_beacon = beacon
	horizon.tethered_asteroid = src
	beacon.on_tether_connected(src, horizon)

	RegisterSignal(horizon, COMSIG_MOVABLE_MOVED, PROC_REF(on_horizon_moved))
	RegisterSignal(horizon, COMSIG_SHIP_BLUESPACE_JUMP, PROC_REF(on_horizon_bluespace_jump))
	update_tether_beam()

	return TRUE

/obj/effect/overmap/visitable/sector/exoplanet/barren/asteroid/proc/on_horizon_bluespace_jump(obj/effect/overmap/visitable/ship/sccv_horizon/source)
	SIGNAL_HANDLER
	if(source == tethered_to)
		disconnect_tether("bluespace jump initiated")

/// A normal beam cannot draw across the map seam. Hide it there and restore it once both ends are adjacent on screen.
/obj/effect/overmap/visitable/sector/exoplanet/barren/asteroid/proc/update_tether_beam()
	var/obj/effect/overmap/visitable/ship/sccv_horizon/horizon = tethered_to
	if(!horizon || QDELETED(horizon))
		return
	var/beam_range = tether_beacon.anchor_range
	if(get_dist(src, horizon) > beam_range)
		if(horizon.asteroid_beam && !QDELETED(horizon.asteroid_beam))
			horizon.asteroid_beam.End()
		horizon.asteroid_beam = null
		return
	if(!horizon.asteroid_beam || QDELETED(horizon.asteroid_beam))
		horizon.asteroid_beam = horizon.Beam(src, "explore_beam", 'icons/effects/beam.dmi', -1, beam_range + 1)

/obj/effect/overmap/visitable/sector/exoplanet/barren/asteroid/proc/on_horizon_moved(obj/effect/overmap/visitable/ship/sccv_horizon/source, atom/old_location, forced)
	SIGNAL_HANDLER

	if(source != tethered_to)
		return

	if(!isturf(old_location) || !isturf(source.loc) || old_location.z != source.z)
		disconnect_tether("Horizon left the overmap")
		return
	if(old_location == source.loc)
		return

	if(!tether_beacon || QDELETED(tether_beacon) || !tether_beacon.is_operational())
		disconnect_tether("tether beacon no longer operational")
		return

	var/movement_direction = get_tether_movement_direction(old_location, source.loc)

	if(!movement_direction)
		disconnect_tether("Horizon moved outside towing range")
		return

	var/turf/destination = get_tether_destination(movement_direction)
	if(!destination || !Move(destination))
		disconnect_tether("asteroid could not follow the Horizon")
		return
	update_tether_beam()

/obj/effect/overmap/visitable/sector/exoplanet/barren/asteroid/proc/get_tether_movement_direction(turf/old_location, turf/new_location)
	if(!old_location || !new_location || old_location.z != new_location.z)
		return NONE

	var/delta_x = new_location.x - old_location.x
	var/delta_y = new_location.y - old_location.y
	var/low_edge = 1
	var/high_edge = SSatlas.current_map.overmap_size - 1
	if(old_location.x == low_edge && new_location.x == high_edge)
		delta_x = -1
	else if(old_location.x == high_edge && new_location.x == low_edge)
		delta_x = 1
	if(old_location.y == low_edge && new_location.y == high_edge)
		delta_y = -1
	else if(old_location.y == high_edge && new_location.y == low_edge)
		delta_y = 1
	// Nonlocal moves are teleports, not towing steps. Edge wrapping above is still a single step.
	if(abs(delta_x) > 1 || abs(delta_y) > 1)
		return NONE

	var/movement_direction = NONE
	if(delta_x > 0)
		movement_direction |= EAST
	else if(delta_x < 0)
		movement_direction |= WEST
	if(delta_y > 0)
		movement_direction |= NORTH
	else if(delta_y < 0)
		movement_direction |= SOUTH
	return movement_direction

/obj/effect/overmap/visitable/sector/exoplanet/barren/asteroid/proc/get_tether_destination(movement_direction)
	var/new_x = x
	var/new_y = y
	var/low_edge = 1
	var/high_edge = SSatlas.current_map.overmap_size - 1

	if(movement_direction & EAST)
		new_x = x >= high_edge ? low_edge : x + 1
	else if(movement_direction & WEST)
		new_x = x <= low_edge ? high_edge : x - 1
	if(movement_direction & NORTH)
		new_y = y >= high_edge ? low_edge : y + 1
	else if(movement_direction & SOUTH)
		new_y = y <= low_edge ? high_edge : y - 1

	return locate(new_x, new_y, z)

/// Supplying a reason reports an automatic release over Operations. Manual releases remain silent.
/obj/effect/overmap/visitable/sector/exoplanet/barren/asteroid/proc/disconnect_tether(reason)
	var/obj/effect/overmap/visitable/ship/sccv_horizon/horizon = tethered_to

	if(!horizon)
		if(tether_beacon && !QDELETED(tether_beacon))
			tether_beacon.on_tether_disconnected()
		tethered_to = null
		tether_beacon = null
		return FALSE

	var/reason_text = reason ? " Reason: [reason]." : ""
	log_game("Gravitational tether between [horizon] and [src] disconnected at overmap position ([x], [y], [z]).[reason_text]")

	if(horizon.asteroid_beam && !QDELETED(horizon.asteroid_beam))
		horizon.asteroid_beam.End()
	horizon.asteroid_beam = null
	UnregisterSignal(horizon, COMSIG_MOVABLE_MOVED)
	UnregisterSignal(horizon, COMSIG_SHIP_BLUESPACE_JUMP)

	if(horizon.tethered_asteroid == src)
		horizon.tethered_asteroid = null

	tethered_to = null
	if(tether_beacon && !QDELETED(tether_beacon))
		tether_beacon.on_tether_disconnected()
	tether_beacon = null

	if(reason)
		horizon.announce_asteroid_tether_loss(src, reason)

	return TRUE

/obj/effect/overmap/visitable/sector/exoplanet/barren/asteroid/Destroy()
	disconnect_tether("asteroid no longer available")
	. = ..()

/obj/effect/overmap/visitable/sector/exoplanet/barren/asteroid/romanovich
	name = "romanovich cloud asteroid"
	desc = "A phoron rich asteroid."
	possible_themes = list(/datum/exoplanet_theme/barren/asteroid/phoron)

/obj/effect/overmap/visitable/sector/exoplanet/barren/asteroid/ice
	name = "ice asteroid"
	desc = "A large, mineral-rich asteroid covered in frozen water deposits."
	surface_color = COLOR_BLUE_GRAY
	scanimage = "asteroid.png"
	possible_themes = list(/datum/exoplanet_theme/barren/asteroid/ice)
	has_icy_weather = TRUE
	rock_colors = list(COLOR_ASH)
	planetary_area = /area/exoplanet/barren/asteroid
	ruin_planet_type = PLANET_ASTEROID
	ruin_allowed_tags = RUIN_AIRLESS|RUIN_LOWPOP|RUIN_MINING|RUIN_SCIENCE|RUIN_HOSTILE|RUIN_WRECK|RUIN_NATURAL
