/datum/ai_holder/proc/calculate_path(atom/goal, get_to = 1)
	forget_path()
	var/turf/goal_turf = get_turf(goal)
	if(!goal_turf || (!uses_astar() && goal_turf.z == holder.z))
		return
	path = get_path(goal_turf, get_to, vision_range * 6)
	if(length(path) && goal_turf.z != holder.z)
		z_path_goal = goal_turf
	if(path_display)
		for(var/turf/path_turf in path)
			path_turf.AddOverlays(path_overlay)

/datum/ai_holder/proc/uses_astar()
	return use_astar || (combat_use_astar && (stance in AI_STANCES_COMBAT))

/datum/ai_holder/proc/get_path(turf/goal, get_to = 1, max_distance = world.view * 6)
	var/turf/start_turf = get_turf(holder)
	if(!goal || !start_turf)
		return
	var/list/new_path
	if(start_turf.z == goal.z)
		new_path = AStar(start_turf, goal, /turf/proc/CardinalTurfsWithAccess, /turf/proc/Distance, max_nodes = 100, max_node_depth = max_distance, min_target_dist = get_to, id = holder.AIGetID(), exclude = obstacles)
	else if(holder.AICanPathAcrossZ())
		new_path = AStar(start_turf, goal, /turf/proc/AIPathNeighbors, /turf/proc/AIPathDistance, max_nodes = 100, max_node_depth = max_distance, min_target_dist = get_to, id = holder, exclude = z_path_avoid, require_goal_z = TRUE, max_expansions = 600)
		z_path_avoid = null
	// Legacy AStar includes the starting turf, while walk_path expects its first
	// entry to be the next turf to enter.
	if(length(new_path) && new_path[1] == start_turf)
		new_path.Cut(1, 2)
	return new_path

/datum/ai_holder/proc/forget_path()
	z_path_goal = null
	if(path_display)
		for(var/turf/path_turf in path)
			path_turf.CutOverlays(path_overlay)
	path?.Cut()

/datum/ai_holder/proc/give_up_movement()
	forget_path()
	destination = null

/// The search uses the same deck links as the movement executor.
/turf/proc/AIPathNeighbors(mob/living/mover)
	var/list/neighbors = CardinalTurfsWithAccess(mover.AIGetID())
	for(var/turf/neighbor as anything in neighbors.Copy())
		if(!neighbor.AIPathSafe(mover))
			neighbors -= neighbor

	for(var/obj/structure/ladder/ladder in src)
		for(var/obj/structure/ladder/other in list(ladder.target_up, ladder.target_down))
			var/turf/landing = get_turf(other)
			if(landing?.AIPathSafe(mover) && AIPathLadderTo(landing) == ladder)
				neighbors |= landing

	for(var/direction in GLOB.cardinals)
		var/turf/next_turf = get_step(src, direction)
		if(!next_turf)
			continue
		for(var/obj/structure/stairs/stairs in next_turf)
			if(stairs.loc != next_turf || stairs.dir != direction || LegacyLinkBlockedWithAccess(src, next_turf))
				continue
			var/turf/landing = stairs.AIUpperLanding()
			if(landing?.AIPathSafe(mover))
				neighbors |= landing
		var/turf/lower_stairs = GET_TURF_BELOW(next_turf)
		if(lower_stairs?.AIPathSafe(mover) && AIPathStairsTo(lower_stairs))
			neighbors |= lower_stairs
	return neighbors

/turf/proc/AIPathSafe(mob/living/mover)
	if(!mover.AIIsSafeTurf(src))
		return FALSE
	return !is_hole || (locate(/obj/structure/ladder) in src) || (locate(/obj/structure/lattice) in src) || (locate(/obj/structure/stairs) in src)

/turf/proc/AIPathDistance(turf/goal)
	return abs(x - goal.x) + abs(y - goal.y) + 2 * abs(z - goal.z)

/turf/proc/AIPathLadderTo(turf/landing)
	var/direction = landing.z > z ? UP : DOWN
	if(landing != (direction == UP ? GET_TURF_ABOVE(src) : GET_TURF_BELOW(src)))
		return null
	if(!CanZPass(src, direction) || !landing.CanZPass(src, direction))
		return null
	for(var/obj/structure/ladder/ladder in src)
		var/obj/structure/ladder/other = direction == UP ? ladder.target_up : ladder.target_down
		if(!QDELETED(other) && get_turf(other) == landing)
			return ladder
	return null

/turf/proc/AIPathStairsTo(turf/landing)
	if(landing.z > z)
		for(var/direction in GLOB.cardinals)
			var/turf/step_turf = get_step(src, direction)
			for(var/obj/structure/stairs/stairs in step_turf)
				if(stairs.loc == step_turf && direction == stairs.dir && stairs.AIUpperLanding() == landing && !LegacyLinkBlockedWithAccess(src, step_turf))
					return stairs
	else if(landing.z < z)
		for(var/obj/structure/stairs/stairs in landing)
			if(stairs.loc == landing && stairs.AIUpperLanding() == src)
				return stairs
	return null

/obj/structure/stairs/proc/AIUpperLanding()
	var/turf/step_turf = get_turf(src)
	if(!step_turf)
		return null
	var/turf/simulated/open/opening = GET_TURF_ABOVE(step_turf)
	if(!istype(opening) || !opening.is_hole || (locate(/obj/structure/lattice) in opening))
		return null
	var/turf/landing = get_step(opening, dir)
	if(!LinkBlocked(opening, landing))
		return landing
	return null
