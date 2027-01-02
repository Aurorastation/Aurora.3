/// A private mask on the wearer's map. Never change a window's opacity or reveal a hidden atom.
/datum/thermal_occlusion
	var/mob/viewer
	var/client/observer
	/// Turf to image. Reuse tiles where successive shadows overlap.
	var/list/shadows = list()
	/// Private thermal readings beneath the wearer's visible heat sources.
	var/list/air_overlays = list()
	/// Last displayed tint by turf, so an unchanged room needs no filter updates.
	var/list/air_tints

/datum/thermal_occlusion/New(mob/wearer)
	..()
	viewer = wearer
	observer = viewer.client
	RegisterSignal(viewer, COMSIG_MOVABLE_MOVED, PROC_REF(on_move))
	refresh()
	// A windoor can open or glass can break while the wearer stands still.
	START_PROCESSING(SSprocessing, src)

/datum/thermal_occlusion/Destroy()
	STOP_PROCESSING(SSprocessing, src)
	if(observer)
		for(var/turf/tile as anything in shadows)
			observer.images -= shadows[tile]
		for(var/turf/tile as anything in air_overlays)
			observer.images -= air_overlays[tile]
	shadows.Cut()
	air_overlays.Cut()
	air_tints = null
	observer = null
	viewer = null
	return ..()

/datum/thermal_occlusion/proc/on_move()
	SIGNAL_HANDLER
	refresh()

/datum/thermal_occlusion/process()
	refresh()

/datum/thermal_occlusion/proc/refresh()
	if(!observer || viewer?.client != observer)
		return
	var/turf/origin = get_turf(observer.eye)
	var/list/blocked = list()
	if(origin)
		var/list/dimensions = getviewsize(observer.view)
		collect_shadows(origin, round(dimensions[1] / 2), round(dimensions[2] / 2), blocked)

	var/list/removed = list()
	for(var/turf/tile as anything in shadows - blocked)
		removed += shadows[tile]
		shadows -= tile

	var/list/added = list()
	for(var/turf/tile as anything in blocked - shadows)
		var/image/mask = image('icons/effects/effects.dmi', tile, "white")
		SET_PLANE(mask, THERMAL_GLASS_PLANE, tile)
		mask.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
		shadows[tile] = mask
		added += mask
	refresh_air(blocked, added, removed)
	if(length(removed))
		observer.images -= removed
	if(length(added))
		observer.images += added

/// Only sample visible columns. Reading zone air directly avoids waking ZAS on every step.
/datum/thermal_occlusion/proc/refresh_air(list/blocked, list/added, list/removed)
	var/list/readings = list()
	var/list/visible = list()
	if(observer.eye)
		for(var/turf/top in view(observer.view, observer.eye))
			var/turf/tile = top
			while(tile && !blocked[tile])
				var/turf/simulated/site = tile
				if(istype(site) && !site.density && !(site.blocks_air & AIR_BLOCKED) && site.zone?.air && !site.zone.invalid)
					var/datum/gas_mixture/air = site.zone.air
					if(isnull(readings[air]))
						readings[air] = air.thermal_air_tint()
					if(readings[air])
						visible[site] = readings[air]
				if(!tile.is_hole)
					break
				tile = GET_TURF_BELOW(tile)

	for(var/turf/tile as anything in air_overlays - visible)
		removed += air_overlays[tile]
		air_overlays -= tile
	for(var/turf/tile as anything in visible)
		if(air_tints && air_tints[tile] == visible[tile])
			continue
		var/image/overlay = air_overlays[tile]
		if(!overlay)
			overlay = image('icons/effects/effects.dmi', tile, "white", TURF_LAYER)
			SET_PLANE(overlay, THERMAL_PLANE, tile)
			overlay.mouse_opacity = MOUSE_OPACITY_TRANSPARENT
			air_overlays[tile] = overlay
			added += overlay
		overlay.filters = filter(type = "color", color = visible[tile])
	air_tints = visible

/// Compare air against room temperature. Thin gas fades out and even very hot air
/// stays translucent and below the wide bloom threshold reserved for hot objects.
/datum/gas_mixture/proc/thermal_air_tint()
	var/delta = temperature - T20C
	var/contrast = max(0, abs(delta) - THERMAL_NEUTRAL_RANGE)
	var/density = min(1, total_moles / MOLES_CELLSTANDARD)
	var/opacity = round(120 * density * contrast / (contrast + 20), 4)
	if(opacity <= 0)
		return FALSE
	if(delta > 0)
		return rgb(240, 92, 24, opacity)
	return rgb(36, 170, 248, opacity)

/// Index barriers once per visible deck. A directional pane blocks the edge on either approach.
/datum/thermal_occlusion/proc/collect_shadows(turf/origin, radius_x, radius_y, list/blocked)
	var/turf/lower = locate(max(1, origin.x - radius_x), max(1, origin.y - radius_y), origin.z)
	var/turf/upper = locate(min(world.maxx, origin.x + radius_x), min(world.maxy, origin.y + radius_y), origin.z)
	var/list/tiles = block(lower, upper)
	var/list/edges = list()
	var/has_open_space = FALSE
	for(var/turf/tile as anything in tiles)
		if(tile.is_hole)
			has_open_space = TRUE
		for(var/obj/structure/window/pane in tile)
			if(pane.density)
				edges[tile] |= pane.is_full_window() ? NORTH|SOUTH|EAST|WEST : pane.dir
		for(var/obj/structure/machinery/door/door in tile)
			if(!door.density)
				continue
			if(istype(door, /obj/structure/machinery/door/window))
				edges[tile] |= door.dir
			else if(door.glass)
				edges[tile] = NORTH|SOUTH|EAST|WEST

	if(length(edges))
		project_shadows(origin, radius_x, radius_y, edges, blocked)

	if(has_open_space)
		var/turf/below = GET_TURF_BELOW(origin)
		if(below)
			for(var/turf/tile as anything in tiles)
				if(tile.is_hole && blocked[tile])
					var/turf/under = GET_TURF_BELOW(tile)
					if(under)
						blocked[under] = TRUE
			collect_shadows(below, radius_x, radius_y, blocked)

/// Reuse the same sightlines for every wearer at a given view size. Only the relative offsets
/// and crossed edges are cached, never turfs, windows or the state of a particular map.
/datum/thermal_occlusion/proc/project_shadows(turf/origin, radius_x, radius_y, list/edges, list/blocked)
	var/static/list/views = list()
	var/size = "[radius_x]x[radius_y]"
	var/list/paths = views[size]
	if(!paths)
		paths = list()
		var/turf/center = locate(radius_x + 1, radius_y + 1, 1)
		var/turf/corner = locate(2 * radius_x + 1, 2 * radius_y + 1, 1)
		for(var/turf/target as anything in block(locate(1, 1, 1), corner))
			if(target == center)
				continue
			var/list/line = get_line(center, target)
			for(var/i in 1 to length(line))
				var/turf/point = line[i]
				var/directions = 0
				if(i > 1)
					directions |= get_dir(point, line[i - 1])
				if(i < length(line))
					directions |= get_dir(point, line[i + 1])
				var/key = "[point.x - center.x],[point.y - center.y]"
				if(!paths[key])
					paths[key] = list()
				paths[key] += list(list(target.x - center.x, target.y - center.y, directions))
		views[size] = paths

	for(var/turf/pane as anything in edges)
		var/list/rays = paths["[pane.x - origin.x],[pane.y - origin.y]"]
		for(var/list/ray as anything in rays)
			if(!(edges[pane] & ray[3]))
				continue
			var/turf/target = locate(origin.x + ray[1], origin.y + ray[2], origin.z)
			if(target)
				blocked[target] = TRUE
