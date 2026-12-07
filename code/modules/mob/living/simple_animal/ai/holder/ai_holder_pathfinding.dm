/datum/ai_holder/proc/calculate_path(atom/goal, get_to = 1)
	forget_path()
	if(!uses_astar() || !goal)
		return
	path = get_path(get_turf(goal), get_to, vision_range * 6)
	if(path_display)
		for(var/turf/path_turf in path)
			path_turf.AddOverlays(path_overlay)

/datum/ai_holder/proc/uses_astar()
	return use_astar || (combat_use_astar && (stance in AI_STANCES_COMBAT))

/datum/ai_holder/proc/get_path(turf/goal, get_to = 1, max_distance = world.view * 6)
	if(!goal)
		return
	var/turf/start_turf = get_turf(holder)
	var/list/new_path = AStar(start_turf, goal, /turf/proc/CardinalTurfsWithAccess, /turf/proc/Distance, max_nodes = 100, max_node_depth = max_distance, min_target_dist = get_to, id = holder.AIGetID(), exclude = obstacles)
	// Legacy AStar includes the starting turf, while walk_path expects its first
	// entry to be the next turf to enter.
	if(length(new_path) && new_path[1] == start_turf)
		new_path.Cut(1, 2)
	return new_path

/datum/ai_holder/proc/forget_path()
	if(path_display)
		for(var/turf/path_turf in path)
			path_turf.CutOverlays(path_overlay)
	path?.Cut()

/datum/ai_holder/proc/give_up_movement()
	forget_path()
	destination = null
