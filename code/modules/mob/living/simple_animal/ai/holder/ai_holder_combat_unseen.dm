/datum/ai_holder/proc/engage_unseen_target()
	if(world.time >= lose_target_time + lose_target_timeout || !target_last_seen_turf)
		remove_target()
		return
	if(hostile && find_target())
		return
	if(!holder.AICheckRangedAttack(target_last_seen_turf) || conserve_ammo)
		if(get_dist(holder, target_last_seen_turf) > 1)
			return give_destination(target_last_seen_turf, 1, TRUE)
		if(melee_on_tile(target_last_seen_turf) != AI_ATTACK_SUCCESS && get_intelligence_level() >= AI_INTELLIGENCE_NORMAL)
			var/atom/escape_route = find_escape_route()
			if(escape_route)
				return give_destination(get_turf(escape_route), 0, TRUE)
			return find_target()
		return
	return shoot_near_turf(target_last_seen_turf)

/datum/ai_holder/proc/engage_unseen_enemy()
	return engage_unseen_target()

/datum/ai_holder/proc/shoot_near_turf(turf/targeted_turf)
	if(!targeted_turf || get_dist(holder, targeted_turf) > max_range(targeted_turf))
		return AI_ATTACK_FAILED
	var/turf/actual_target = pick(RANGE_TURFS(2, targeted_turf))
	if(!actual_target || get_dist(holder, actual_target) > max_range(actual_target))
		return AI_ATTACK_FAILED
	if(firing_lanes && !holder.AICheckFire(actual_target, conserve_ammo))
		reposition_for_firing_lane(actual_target)
		return AI_ATTACK_FAILED
	on_engagement(actual_target)
	return ranged_attack(actual_target)

/datum/ai_holder/proc/melee_on_tile(turf/targeted_turf)
	if(!targeted_turf)
		return AI_ATTACK_FAILED
	for(var/mob/living/possible_target in targeted_turf)
		if(!holder.AIIsAlly(possible_target))
			return melee_attack(possible_target)
	targeted_turf.visible_message(SPAN_WARNING("\The [holder] attacks empty space around \the [targeted_turf]."))
	return AI_ATTACK_FAILED

/datum/ai_holder/proc/find_escape_route()
	var/is_smart = get_intelligence_level() >= AI_INTELLIGENCE_SMART
	var/list/closest_routes = list()
	var/closest_distance = vision_range + 1
	for(var/atom/route in view(vision_range, holder))
		if(!istype(route, /obj/structure/machinery/door) && !istype(route, /obj/structure/stairs) && !istype(route, /obj/structure/ladder))
			continue
		if(REVERSE_DIR(holder.dir) & get_dir(holder, route))
			continue
		if(istype(route, /obj/structure/machinery/door))
			var/obj/structure/machinery/door/door = route
			if(door.glass || (door.density && !is_smart))
				continue
		if(istype(route, /obj/structure/ladder) && !is_smart)
			continue
		var/route_distance = get_dist(holder, route)
		if(route_distance < closest_distance)
			closest_routes = list(route)
			closest_distance = route_distance
		else if(route_distance == closest_distance)
			closest_routes += route
	return length(closest_routes) ? pick(closest_routes) : null
