/*
 * Planetside Supply Platform
 *
 * Include this module after the project's normal machinery, stack, and
 * initialization definitions.
 */

GLOBAL_LIST_EMPTY(supply_platforms)
GLOBAL_LIST_EMPTY(supply_receivers)

/// Living occupants are handled by impact. Other pods block the tile even during descent.
/proc/is_supply_pod_landing_clear(turf/target, obj/structure/supply_pod/arriving_pod)
	if(!target || target.density)
		return FALSE
	for(var/atom/movable/obstacle in target)
		if(obstacle == arriving_pod)
			continue
		if(istype(obstacle, /obj/structure/supply_pod) || (obstacle.density && !isliving(obstacle)))
			return FALSE
	return TRUE

/// Living occupants do not block a drop: impact is checked at touchdown.
/proc/can_land_supply_pod(turf/target, allow_shuttle_area = FALSE, obj/structure/supply_pod/arriving_pod, check_clearance = TRUE)
	if(!target || target.density || target.is_hole || istype(target, /turf/space) || GLOB.landing_zone_borders[target])
		return FALSE
	if(!allow_shuttle_area && (get_area(target) in SSshuttle.shuttle_areas))
		return FALSE
	if(check_clearance && !is_supply_pod_landing_clear(target, arriving_pod))
		return FALSE
	return TRUE

/// Fixed beacons allow nearby clear ground; shuttle zones provide their translated footprint.
/proc/get_supply_drop_turfs(atom/drop_target, datum/shuttle/shuttle, obj/structure/supply_pod/arriving_pod, check_clearance = TRUE)
	var/list/candidates = list()
	if(istype(drop_target, /obj/structure/machinery/bluespace_beacon))
		var/turf/beacon_turf = get_turf(drop_target)
		// A fixed beacon deliberately targets another vessel, including a shuttle's interior.
		if(beacon_turf)
			for(var/turf/target in RANGE_TURFS(SUPPLY_POD_BEACON_RADIUS, beacon_turf))
				if(can_land_supply_pod(target, allow_shuttle_area = TRUE, arriving_pod = arriving_pod, check_clearance = check_clearance))
					candidates += target
		return candidates
	var/obj/effect/shuttle_landmark/zone = drop_target
	if(!istype(zone))
		return candidates
	// A navpoint's base_area may be all of space, so translate the actual shuttle footprint.
	var/turf/target_origin = get_turf(zone)
	var/turf/source_origin = get_turf(shuttle?.current_location)
	if(!target_origin || !source_origin || QDELETED(zone) || QDELETED(shuttle))
		return candidates
	if(!(zone.dir in GLOB.cardinals) || !(shuttle.current_location.dir in GLOB.cardinals))
		return candidates
	var/rotation = shuttle.get_rotation(zone)
	for(var/area/shuttle_area in shuttle.shuttle_area)
		var/list/translation = get_turf_translation(source_origin, target_origin, shuttle_area.contents, rotation)
		for(var/turf/source in translation)
			var/turf/target = translation[source]
			if(target?.z == target_origin.z && can_land_supply_pod(target, arriving_pod = arriving_pod, check_clearance = check_clearance))
				candidates |= target
	return candidates

/proc/get_supply_drop_target_name(atom/drop_target)
	if(istype(drop_target, /obj/effect/shuttle_landmark))
		var/obj/effect/shuttle_landmark/zone = drop_target
		return zone.clean_name
	return "[get_area(drop_target)] ([drop_target.x], [drop_target.y])"

/proc/get_supply_unloading_turfs(list/loading_turfs)
	var/list/usable_turfs = list()
	for(var/turf/candidate in loading_turfs)
		if(candidate.density)
			continue
		var/blocked = FALSE
		for(var/atom/movable/thing in candidate)
			if(istype(thing, /obj/structure/supply_pod))
				continue
			if(thing.density)
				blocked = TRUE
				break
		if(!blocked)
			usable_turfs += candidate
	return usable_turfs
