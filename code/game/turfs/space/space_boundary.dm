#define SPACE_BOUNDARY_RANGE 7
#define SPACE_BOUNDARY_WARNING_RANGE 4
#define SPACE_BOUNDARY_ARROW_SPACING 3

/// Steps to the first space turf that triggers travel. Zero and negative values are inside the transition band.
/turf/proc/space_transition_distance()
	return min(x, y, world.maxx - x + 1, world.maxy - y + 1) - TRANSITIONEDGE

/// Map each visible transition turf to its outward direction. Stop each line at the last playable row or column.
/turf/proc/space_boundary_tiles(view_size)
	var/list/tiles = list()
	var/list/dimensions = getviewsize(view_size)
	var/radius_x = round(dimensions[1] / 2)
	var/radius_y = round(dimensions[2] / 2)
	for(var/direction in GLOB.cardinals)
		var/vertical = direction & (EAST | WEST)
		var/edge = TRANSITIONEDGE
		if(direction == EAST)
			edge = world.maxx - TRANSITIONEDGE + 1
		else if(direction == NORTH)
			edge = world.maxy - TRANSITIONEDGE + 1

		var/distance = abs(edge - (vertical ? x : y))
		if(distance > min(SPACE_BOUNDARY_RANGE, vertical ? radius_x : radius_y))
			continue

		var/center = vertical ? y : x
		var/radius = vertical ? radius_y : radius_x
		var/first = max(TRANSITIONEDGE + 1, center - radius)
		var/last = min((vertical ? world.maxy : world.maxx) - TRANSITIONEDGE, center + radius)
		for(var/offset in first to last)
			var/turf/target = vertical ? locate(edge, offset, z) : locate(offset, edge, z)
			if(isspaceturf(target) && !target.density)
				tiles[target] = direction
	return tiles

/// A click-through label on the inner border of the first unsafe tile. Arrows stay fixed to the map as the player moves.
/turf/space/proc/space_boundary_marker(direction)
	var/image/marker = image(loc = src, layer = UNDER_HUD_LAYER, dir = direction)
	marker.plane = HUD_PLANE
	marker.appearance_flags = NO_CLIENT_COLOR
	marker.mouse_opacity = MOUSE_OPACITY_TRANSPARENT

	var/vertical = direction & (EAST | WEST)
	if((vertical ? y : x) % SPACE_BOUNDARY_ARROW_SPACING == 0)
		marker.icon = 'icons/effects/blueprints.dmi'
		marker.icon_state = "entrance"

	var/mutable_appearance/dashes = mutable_appearance(null)
	dashes.maptext = MAPTEXT_PIXELLARI("<span style='color: #ffe16a; text-align: center'>- -</span>")
	dashes.maptext_y = ICON_SIZE_Y / 4
	if(vertical)
		dashes.transform = turn(matrix(), 90)
		dashes.pixel_x = (direction == EAST ? -1 : 1) * ICON_SIZE_X / 2
	else
		dashes.pixel_y = (direction == NORTH ? -1 : 1) * ICON_SIZE_Y / 2
	marker.overlays += dashes
	return marker

/mob/living
	/// Active transition turfs mapped to their private HUD images. Allocated only near an edge.
	var/list/space_boundary_markers
	/// Stays set until the player leaves the entire visible band, including when moving along a corner.
	var/space_boundary_warned = FALSE

/mob/living/proc/clear_space_boundary()
	SIGNAL_HANDLER
	if(!space_boundary_markers)
		return
	UnregisterSignal(src, list(COMSIG_MOB_LOGOUT, COMSIG_LIVING_DEATH, COMSIG_QDELETING))
	for(var/turf/target as anything in space_boundary_markers)
		my_client?.images -= space_boundary_markers[target]
	QDEL_LIST_ASSOC_VAL(space_boundary_markers)
	space_boundary_markers = null
	space_boundary_warned = FALSE

/// Update only the strip in the player's view, retaining images on tiles that are still visible.
/mob/living/proc/update_space_boundary(atom/old_loc)
	var/turf/current = loc
	if(!client || stat == DEAD || !isspaceturf(current) || !SSticker.mode)
		clear_space_boundary()
		return

	var/distance = current.space_transition_distance()
	if(distance < 1 || distance > SPACE_BOUNDARY_RANGE || (z in SSatlas.current_map.sealed_levels) || (SSatlas.current_map.use_overmap && !get_map_sector(z)))
		clear_space_boundary()
		return

	var/list/tiles = current.space_boundary_tiles(client.view)
	if(!length(tiles))
		clear_space_boundary()
		return

	if(!space_boundary_markers)
		space_boundary_markers = list()
		RegisterSignals(src, list(COMSIG_MOB_LOGOUT, COMSIG_LIVING_DEATH, COMSIG_QDELETING), PROC_REF(clear_space_boundary))

	for(var/turf/target as anything in space_boundary_markers)
		if(!tiles[target])
			client.images -= space_boundary_markers[target]
			qdel(space_boundary_markers[target])
			space_boundary_markers -= target

	var/nearest = INFINITY
	for(var/turf/space/target as anything in tiles)
		var/direction = tiles[target]
		var/image/marker = space_boundary_markers[target]
		if(!marker)
			marker = target.space_boundary_marker(direction)
			space_boundary_markers[target] = marker
			client.images += marker

		var/steps = (direction & (EAST | WEST)) ? abs(target.x - x) : abs(target.y - y)
		nearest = min(nearest, get_dist(current, target))
		marker.alpha = steps == 1 ? 255 : (steps <= SPACE_BOUNDARY_WARNING_RANGE ? 200 : 120)

	if(!space_boundary_warned && nearest <= SPACE_BOUNDARY_WARNING_RANGE)
		space_boundary_warned = TRUE
		// Arrivals are already close to the opposite edge. Don't warn again while drifting away from it.
		var/turf/previous = old_loc
		if(!isspaceturf(previous) || previous.space_transition_distance() > 0)
			to_chat(src, SPAN_WARNING("You are approaching the edge of local space. Continuing in this direction may cause you to lose sight of your surroundings."))

#undef SPACE_BOUNDARY_RANGE
#undef SPACE_BOUNDARY_WARNING_RANGE
#undef SPACE_BOUNDARY_ARROW_SPACING
