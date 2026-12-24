/datum/ai_holder/proc/calculate_path(atom/goal, get_to = 1)
	var/turf/goal_turf = get_turf(goal)
	var/turf/origin = get_turf(holder)
	if(!goal_turf || !origin || goal_turf.z != origin.z || !uses_pathfinding())
		forget_path()
		return
	if(path_request_goal == goal_turf && path_request_range == get_to)
		return
	if(world.time < path_retry_at)
		return
	forget_path()
	if(get_dist(origin, goal_turf) <= get_to)
		return
	path_request_goal = goal_turf
	path_request_range = get_to
	var/obj/item/card/id/id_card = holder.AIGetID()
	var/datum/callback/on_finish = CALLBACK(src, PROC_REF(accept_same_deck_path), path_request_revision, origin)
	path_request = SSpathfinder.queue_jps_pathfind(holder, goal_turf, vision_range * 6, get_to, id_card?.access, simulated_only = !holder.Allow_Spacemove(), skip_first = TRUE, diagonal_handling = DIAGONAL_REMOVE_CLUNKY, on_finish = list(on_finish))
	if(!path_request)
		path_request_goal = null
		path_retry_at = world.time + strategic_interval

/datum/ai_holder/proc/accept_same_deck_path(revision, turf/origin, list/route)
	if(QDELETED(src) || revision != path_request_revision)
		return
	path_request = null
	path_request_goal = null
	if(QDELETED(holder) || get_turf(holder) != origin)
		return
	if(!length(route))
		path_retry_at = world.time + strategic_interval
		return
	for(var/turf/step_turf as anything in route)
		if(!step_turf.AIPathSafe(holder))
			path_retry_at = world.time + strategic_interval
			return
	path = route
	show_calculated_path()

/datum/ai_holder/proc/show_calculated_path()
	if(path_display)
		for(var/turf/path_turf in path)
			path_turf.AddOverlays(path_overlay)

/datum/ai_holder/proc/uses_pathfinding()
	return use_pathfinding || (combat_use_pathfinding && (stance in AI_STANCES_COMBAT))

/datum/ai_holder/proc/get_path(turf/goal, get_to = 1, max_distance = world.view * 6)
	var/turf/start_turf = get_turf(holder)
	if(!goal || !start_turf || start_turf.z != goal.z)
		return
	var/obj/item/card/id/id_card = holder.AIGetID()
	return get_path_to(holder, goal, max_distance, get_to, id_card?.access, simulated_only = !holder.Allow_Spacemove())

/datum/ai_holder/proc/forget_path()
	// Invalidate the callback before deletion removes the request from Pathfinder's queues.
	path_request_revision++
	path_request_goal = null
	QDEL_NULL(path_request)
	if(path_display)
		for(var/turf/path_turf in path)
			path_turf.CutOverlays(path_overlay)
	path?.Cut()

/datum/ai_holder/proc/give_up_movement()
	QDEL_NULL(order_move_loop)
	forget_path()
	destination = null

/turf/proc/AIPathSafe(mob/living/mover)
	if(!mover.AIIsSafeTurf(src))
		return FALSE
	return !is_hole || (locate(/obj/structure/lattice) in src)
