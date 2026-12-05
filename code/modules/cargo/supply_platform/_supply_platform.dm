/*
 * Planetside Supply Platform
 *
 * Include this module after the project's normal machinery, stack, and
 * initialization definitions.
 */

GLOBAL_LIST_EMPTY(supply_platforms)
GLOBAL_LIST_EMPTY(supply_receivers)

/// Living occupants do not block a drop: impact is checked at touchdown.
/proc/can_land_supply_pod(turf/target)
	if(!target || target.density || target.is_hole || istype(target, /turf/space) || GLOB.landing_zone_borders[target])
		return FALSE
	if(get_area(target) in SSshuttle.shuttle_areas)
		return FALSE
	for(var/atom/movable/obstacle in target)
		if(obstacle.density && !isliving(obstacle))
			return FALSE
	return TRUE

/// Translate the shuttle's actual footprint to its navpoint, respecting its mapped rotation.
/// A navpoint's base_area may be all of space, so it cannot define the drop's boundaries.
/proc/get_supply_drop_turfs(obj/effect/shuttle_landmark/zone, datum/shuttle/shuttle)
	var/list/candidates = list()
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
			if(target?.z == target_origin.z && can_land_supply_pod(target))
				candidates |= target
	return candidates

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
