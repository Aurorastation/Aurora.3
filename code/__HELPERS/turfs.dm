// Returns the atom sitting on the turf.
// For example, using this on a disk, which is in a bag, on a mob, will return the mob because it's on the turf.
/proc/get_atom_on_turf(var/atom/movable/M)
	var/atom/mloc = M
	while(mloc && mloc.loc && !istype(mloc.loc, /turf/))
		mloc = mloc.loc
	return mloc

/proc/iswall(turf/T)
	return (istype(T, /turf/simulated/wall) || istype(T, /turf/unsimulated/wall))

/proc/isfloor(turf/T)
	if(locate(/obj/structure/lattice) in T)
		return TRUE
	else if(istype(T, /turf/simulated/floor) || istype(T, /turf/unsimulated/floor))
		return TRUE
	return FALSE

/// Returns whether this turf has a lattice-derived walking surface, including catwalks and grates.
/turf/proc/has_lattice()
	return locate(/obj/structure/lattice) in src

/// An open grate lets you reach underfloor services without removing the frame.
/turf/proc/has_open_grate()
	for(var/obj/structure/lattice/catwalk/indoor/grate/grate in src)
		if(grate.cover_open && !QDELETED(grate))
			return TRUE
	return FALSE

/// Whether underfloor fixtures can be installed or worked on from above.
/turf/proc/underfloor_accessible()
	return is_plating() || has_open_grate()

//Edit by Nanako
//This proc is used in only two places, ive changed it to make more sense
//The old behaviour returned zero if there were any simulated atoms at all, even pipes and wires
//Now it just finds if the tile is blocked by anything solid in its interior.
//Dense border objects (windows, railings, tent walls, etc.) do not occupy the
//usable centre of the turf and are handled separately by movement checks.
/proc/turf_clear(turf/T)
	if (T.density)
		return 0
	for(var/atom/A in T)
		if(A.density && !(A.atom_flags & ATOM_FLAG_CHECKS_BORDER))
			return 0
	return 1

/**
 * Returns the turfs covered by the initial pixel bounds of `movable_type` when
 * its origin is placed on `origin`. This is intended for placement previews;
 * types which alter their bounds at runtime should provide their own check.
 */
/proc/get_initial_bound_turfs(turf/origin, var/atom/movable/movable_type)
	if(!istype(origin) || !ispath(movable_type, /atom/movable))
		return null

	var/bound_x = initial(movable_type.bound_x)
	var/bound_y = initial(movable_type.bound_y)
	var/bound_width = initial(movable_type.bound_width)
	var/bound_height = initial(movable_type.bound_height)
	var/min_x = floor(bound_x / world.icon_size)
	var/min_y = floor(bound_y / world.icon_size)
	var/max_x = ceil((bound_x + bound_width) / world.icon_size) - 1
	var/max_y = ceil((bound_y + bound_height) / world.icon_size) - 1
	var/list/covered_turfs = list()

	for(var/x_offset = min_x to max_x)
		for(var/y_offset = min_y to max_y)
			var/turf/covered = locate(origin.x + x_offset, origin.y + y_offset, origin.z)
			if(!istype(covered))
				return null
			covered_turfs += covered

	return covered_turfs

/// Returns whether a border object prevents a placed footprint from spanning this link.
/obj/proc/blocks_multitile_placement(turf/other)
	return FALSE

/// Checks ordinary link blockers and extensible border-only placement blockers.
/proc/turf_link_blocks_placement(turf/first, turf/second)
	if(LinkBlocked(first, second))
		return TRUE
	for(var/obj/border in first)
		if((border.atom_flags & ATOM_FLAG_CHECKS_BORDER) && border.blocks_multitile_placement(second))
			return TRUE
	for(var/obj/border in second)
		if((border.atom_flags & ATOM_FLAG_CHECKS_BORDER) && border.blocks_multitile_placement(first))
			return TRUE
	return FALSE

/// Checks every occupied turf and every internal link of a prospective multi-turf object.
/proc/turf_clear_for_bounds(turf/origin, var/atom/movable/movable_type)
	var/list/covered_turfs = get_initial_bound_turfs(origin, movable_type)
	if(!LAZYLEN(covered_turfs))
		return FALSE

	for(var/turf/covered in covered_turfs)
		if(!turf_clear(covered))
			return FALSE
		// Checking north and east visits every cardinal link exactly once.
		for(var/check_dir in list(NORTH, EAST))
			var/turf/neighbour = get_step(covered, check_dir)
			if((neighbour in covered_turfs) && turf_link_blocks_placement(covered, neighbour))
				return FALSE

	return TRUE

/proc/get_random_turf_in_range(var/atom/origin, var/outer_range, var/inner_range, var/check_density, var/check_indoors)
	origin = get_turf(origin)
	if(!origin)
		return
	var/list/turfs = list()
	for(var/turf/T in orange(outer_range, origin))
		if(!(T.z in SSatlas.current_map.sealed_levels)) // Picking a turf outside the map edge isn't recommended
			if(T.x >= world.maxx-TRANSITIONEDGE || T.x <= TRANSITIONEDGE)
				continue
			if(T.y >= world.maxy-TRANSITIONEDGE || T.y <= TRANSITIONEDGE)
				continue
			if(check_density && turf_contains_dense_objects(T))
				continue
			if(check_indoors)
				var/area/A = get_area(T)
				if(A.station_area)
					continue
		if(!inner_range || get_dist(origin, T) >= inner_range)
			turfs += T
	if(turfs.len)
		return pick(turfs)
	else
		return null

///Returns a turf based on text inputs, original turf and viewing client
/proc/parse_caught_click_modifiers(list/modifiers, turf/origin, client/viewing_client)
	if(!modifiers)
		return null

	var/screen_loc = splittext(LAZYACCESS(modifiers, SCREEN_LOC), ",")
	var/list/actual_view = getviewsize(viewing_client ? viewing_client.view : world.view)
	var/click_turf_x = splittext(screen_loc[1], ":")
	var/click_turf_y = splittext(screen_loc[2], ":")
	var/click_turf_z = origin.z

	var/click_turf_px = text2num(click_turf_x[2])
	var/click_turf_py = text2num(click_turf_y[2])
	click_turf_x = origin.x + text2num(click_turf_x[1]) - round(actual_view[1] / 2) - 1
	click_turf_y = origin.y + text2num(click_turf_y[1]) - round(actual_view[2] / 2) - 1

	var/turf/click_turf = locate(clamp(click_turf_x, 1, world.maxx), clamp(click_turf_y, 1, world.maxy), click_turf_z)
	LAZYSET(modifiers, ICON_X, "[(click_turf_px - click_turf.pixel_x) + ((click_turf_x - click_turf.x) * ICON_SIZE_X)]")
	LAZYSET(modifiers, ICON_Y, "[(click_turf_py - click_turf.pixel_y) + ((click_turf_y - click_turf.y) * ICON_SIZE_Y)]")
	return click_turf

// This proc will check if a neighboring tile in the stated direction "dir" is dense or not
// Will return 1 if it is dense and zero if not
/proc/check_neighbor_density(turf/T, var/dir)
	if (!T.loc)
		CRASH("The Turf has no location!")
	switch (dir)
		if (NORTH)
			return !turf_clear(get_turf(locate(T.x, T.y+1, T.z)))
		if (NORTHEAST)
			return !turf_clear(get_turf(locate(T.x+1, T.y+1, T.z)))
		if (EAST)
			return !turf_clear(get_turf(locate(T.x+1, T.y, T.z)))
		if (SOUTHEAST)
			return !turf_clear(get_turf(locate(T.x+1, T.y-1, T.z)))
		if (SOUTH)
			return !turf_clear(get_turf(locate(T.x, T.y-1, T.z)))
		if (SOUTHWEST)
			return !turf_clear(get_turf(locate(T.x-1, T.y-1, T.z)))
		if (WEST)
			return !turf_clear(get_turf(locate(T.x-1, T.y, T.z)))
		if (NORTHWEST)
			return !turf_clear(get_turf(locate(T.x-1, T.y+1, T.z)))
		else return

// Picks a turf without a mob from the given list of turfs, if one exists.
// If no such turf exists, picks any random turf from the given list of turfs.
/proc/pick_mobless_turf_if_exists(var/list/start_turfs)
	if(!start_turfs.len)
		return null

	var/list/available_turfs = list()
	for(var/start_turf in start_turfs)
		var/mob/M = locate() in start_turf
		if(!M)
			available_turfs += start_turf
	if(!available_turfs.len)
		available_turfs = start_turfs
	return pick(available_turfs)

/proc/turf_contains_dense_objects(var/turf/T)
	return T.contains_dense_objects()

/proc/not_turf_contains_dense_objects(var/turf/T)
	return !turf_contains_dense_objects(T)

/proc/is_station_turf(var/turf/T)
	return T && is_station_level(T.z)

/proc/is_below_sound_pressure(var/turf/T)
	var/datum/gas_mixture/environment = T ? T.return_air() : null
	var/pressure =  SAFE_XGM_PRESSURE(environment)
	if(pressure < SOUND_MINIMUM_PRESSURE)
		return TRUE
	return FALSE

/*
	Turf manipulation
*/

/**
 * Rotates a pair of tile offsets clockwise around a shuttle landmark.
 *
 * Shuttle landmarks only support cardinal directions, so rotations are always
 * in 90 degree increments.
 */
/proc/rotate_shuttle_offset(x_offset, y_offset, rotation)
	switch(SIMPLIFY_DEGREES(rotation))
		if(0)
			return list(x_offset, y_offset)
		if(90)
			return list(y_offset, -x_offset)
		if(180)
			return list(-x_offset, -y_offset)
		if(270)
			return list(-y_offset, x_offset)
	CRASH("Attempted to rotate a shuttle by a non-cardinal angle: [rotation].")

//Returns an assoc list that describes how turfs would be changed if the
//turfs in turfs_src were translated and rotated from src_origin to dst_origin.
/proc/get_turf_translation(turf/src_origin, turf/dst_origin, list/turfs_src, rotation = 0)
	var/list/turf_map = list()
	for(var/turf/source in turfs_src)
		var/list/rotated_offset = rotate_shuttle_offset(source.x - src_origin.x, source.y - src_origin.y, rotation)
		var/x_pos = rotated_offset[1]
		var/y_pos = rotated_offset[2]
		var/z_pos = (source.z - src_origin.z)

		var/turf/target = locate(dst_origin.x + x_pos, dst_origin.y + y_pos, dst_origin.z + z_pos)
		if(!target)
			log_world("ERROR: Null turf in translation @ ([dst_origin.x + x_pos], [dst_origin.y + y_pos], [dst_origin.z + z_pos])")
		turf_map[source] = target //if target is null, preserve that information in the turf map

	return turf_map

/proc/translate_turfs(var/list/translation, var/area/base_area = null, var/turf/base_turf, var/ignore_background, rotation = 0)
	. = list()
	for(var/turf/source in translation)

		var/turf/target = translation[source]

		if(target)
			if(base_area)
				target.change_area(target.loc, get_area(source))
				. += transport_turf_contents(source, target, ignore_background, rotation)
				source.change_area(source.loc, base_area)
			else
				. += transport_turf_contents(source, target, ignore_background, rotation)

	//change the old turfs
	for(var/turf/source in translation)
		if(ignore_background && (source.turf_flags & TURF_FLAG_BACKGROUND))
			continue
		var/old_turf = base_turf || get_base_turf_by_area(source)
		source.ChangeTurf(old_turf)


//Transports a turf from a source turf to a target turf, moving all of the turf's contents and making the target a copy of the source.
//If ignore_background is set to true, turfs with TURF_FLAG_BACKGROUND set will only translate anchored contents.
//Returns the new turf, or list(new turf, source) if a background turf was ignored and things may have been left behind.
/proc/transport_turf_contents(turf/source, turf/target, ignore_background, rotation = 0)
	var/turf/new_turf

	var/is_background = ignore_background && (source.turf_flags & TURF_FLAG_BACKGROUND)
	var/supported = FALSE // Whether or not there's an object in the turf which can support other objects.
	if(is_background)
		new_turf = target
	else
		new_turf = target.ChangeTurf(source.type, 1, 1)
		new_turf.transport_properties_from(source)
		if(rotation)
			new_turf.shuttleRotate(rotation)

	for(var/obj/O in source)
		if(O.obj_flags & OBJ_FLAG_NOFALL)
			supported = TRUE
			break

	for(var/obj/O in source)
		// A wide object can overlap this turf while its origin is elsewhere.
		if(O.loc != source)
			continue
		if(O.simulated && (!is_background || supported || O.obj_flags & OBJ_FLAG_MOVES_UNSUPPORTED))
			O.forceMove(new_turf)
		else if(istype(O,/obj/effect)) // This is used for non-game objects like spawnpoints, so ignore the background check.
			var/obj/effect/E = O
			if(E.movable_flags & MOVABLE_FLAG_EFFECTMOVE)
				E.forceMove(new_turf)

	for(var/mob/M in source)
		if(M.loc != source)
			continue
		if(is_background && !supported)
			continue
		if(isEye(M))
			continue // If we need to check for more mobs, I'll add a variable
		M.forceMove(new_turf)

	if(is_background)
		return list(new_turf, source)

	return new_turf

/proc/air_sound(atom/source, var/required_pressure = SOUND_MINIMUM_PRESSURE)
	var/turf/T = get_turf(source)
	if(!istype(T)) return FALSE
	var/datum/gas_mixture/environment = T.return_air()
	var/pressure = SAFE_XGM_PRESSURE(environment)
	if(pressure < required_pressure)
		return FALSE
	return TRUE

/proc/get_loc_from_mousepos(mousepos_x, mousepos_y, sizex, sizey, client/viewing_client)
	if(sizex <= 0 || sizey <= 0) //contexts where this information is not availible should return 0 in size, aka tgui passthrough
		return list(null, 0, 0)
	var/turf/baseloc = get_turf(viewing_client?.eye)
	if(!baseloc)
		return list(null, 0, 0)
	var/list/actual_view = getviewsize(viewing_client ? viewing_client.view : world.view)

	var/screen_width = actual_view[1] * world.icon_size
	var/screen_height = actual_view[2] * world.icon_size

	//handle letterboxing to get the right sizes and mouseposes
	var/size_ratio = sizex/sizey
	var/screen_ratio = screen_width/screen_height
	if(size_ratio < screen_ratio) //sizex too high, y has black banners
		var/effective_height = sizex / screen_ratio
		var/banner_height = (sizey - effective_height) / 2
		mousepos_y -= banner_height
		sizey -= (banner_height*2)
	else if (size_ratio > screen_ratio) //sizey too high, x has black banners
		var/effective_width = sizey * screen_ratio
		var/banner_width = (sizex - effective_width) / 2
		mousepos_x -= banner_width
		sizex -= (banner_width*2)

	// if its a black banner, just assume we clicked the turf
	mousepos_x = max(mousepos_x, 0)
	mousepos_y = max(mousepos_y, 0)

	//fix ratios being off due to screen width/height
	var/x_ratio = sizex/screen_width
	var/y_ratio = sizey/screen_height
	mousepos_x /= x_ratio
	mousepos_y /= y_ratio

	//relative to bottom left corner of turf in the middle of the screen
	var/relative_x = mousepos_x - (screen_width / 2) + (world.icon_size/2) + viewing_client.pixel_x + viewing_client.pixel_w
	var/relative_y = -(mousepos_y - (screen_height / 2))+ (world.icon_size/2) - 1 + viewing_client.pixel_y + viewing_client.pixel_z
	var/turf_x_diff = FLOOR(relative_x / world.icon_size, 1)
	var/turf_y_diff = FLOOR(relative_y / world.icon_size, 1)

	var/click_turf_x = baseloc.x + turf_x_diff
	var/click_turf_y = baseloc.y + turf_y_diff
	var/click_turf_z = baseloc.z

	var/turf/click_turf = locate(clamp(click_turf_x, 1, world.maxx), clamp(click_turf_y, 1, world.maxy), click_turf_z)

	var/x_residual = relative_x % world.icon_size
	var/y_residual = relative_y % world.icon_size
	return list(click_turf, x_residual, y_residual)
