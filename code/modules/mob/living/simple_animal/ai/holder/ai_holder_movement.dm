/datum/ai_holder/proc/give_destination(turf/new_destination, min_distance = 1, combat = FALSE)
	if(!istype(new_destination))
		return FALSE
	if(destination != new_destination)
		forget_path()
	destination = new_destination
	min_distance_to_destination = min_distance
	set_stance(combat ? AI_STANCE_REPOSITION : AI_STANCE_MOVE)
	return TRUE

/datum/ai_holder/proc/walk_to_destination()
	if(QDELETED(holder))
		return
	if(!destination)
		set_stance(stance == AI_STANCE_REPOSITION ? AI_STANCE_APPROACH : AI_STANCE_IDLE)
		return
	if(holder.z == destination.z && get_dist(holder, destination) <= min_distance_to_destination)
		destination = null
		forget_path()
		set_stance(stance == AI_STANCE_REPOSITION ? AI_STANCE_APPROACH : AI_STANCE_IDLE)
		return
	if(walk_path(destination, min_distance_to_destination) == AI_MOVEMENT_FAILED && !QDELETED(holder) && holder.z != destination?.z && !length(path))
		give_up_movement()

/datum/ai_holder/proc/walk_path(atom/goal, get_to = 1)
	if(QDELETED(holder))
		return AI_MOVEMENT_FAILED
	if(!holder.AICanMove() || world.time < next_movement)
		return AI_MOVEMENT_ON_COOLDOWN

	var/turf/goal_turf = get_turf(goal)
	if(!goal_turf || goal_turf.z != holder.z)
		return AI_MOVEMENT_FAILED
	var/turf/next_step
	if(uses_pathfinding())
		if(!length(path))
			calculate_path(goal, get_to)
		if(length(path))
			next_step = path[1]
		else if(path_request_goal)
			return AI_MOVEMENT_ON_COOLDOWN
	if(!next_step)
		if(get_dist(holder, goal_turf) <= get_to)
			return AI_MOVEMENT_FAILED
		next_step = get_step_towards(holder, goal_turf)

	if(!next_step)
		if(!can_breakthrough || get_dist(holder, goal_turf) <= get_to)
			return AI_MOVEMENT_FAILED
		// A blocked route can leave get_step_to without even a first step.
		next_step = get_step(holder, get_dir(holder, goal_turf))
		if(!next_step)
			return AI_MOVEMENT_FAILED

	var/result = holder.AIMove(next_step)
	if(QDELETED(holder))
		return AI_MOVEMENT_FAILED
	if(result == AI_MOVEMENT_SUCCESS)
		next_movement = world.time + holder.AIMovementDelay()
		if(length(path) && get_turf(holder) == next_step)
			path.Cut(1, 2)
		failed_steps = 0
		failed_breakthroughs = 0
		return result

	if(result == AI_MOVEMENT_FAILED)
		if(can_breakthrough)
			var/breakthrough_result = breakthrough(next_step)
			if(QDELETED(holder))
				return AI_MOVEMENT_FAILED
			if(breakthrough_result == AI_ATTACK_SUCCESS)
				failed_steps = 0
				failed_breakthroughs = 0
			if(breakthrough_result != AI_ATTACK_FAILED)
				next_movement = world.time + holder.AIMovementDelay()
				return AI_MOVEMENT_ON_COOLDOWN
			failed_breakthroughs++
		failed_steps++
		if(failed_breakthroughs >= 5)
			give_up_movement()
			failed_breakthroughs = 0
		if(failed_steps >= 3)
			forget_path()
			failed_steps = 0
	return result

/datum/ai_holder/proc/should_go_home()
	if(commanding_spell || !returns_home || !home_turf || stance != AI_STANCE_IDLE)
		return FALSE
	if(holder.z == home_turf.z && get_dist(holder, home_turf) <= max_home_distance)
		return FALSE
	return !home_low_priority || (!leader && !target)

/datum/ai_holder/proc/go_home()
	lose_follow()
	give_destination(home_turf, max_home_distance)

/datum/ai_holder/proc/should_wander()
	return wander && !commanding_spell && stance == AI_STANCE_IDLE && !leader

/datum/ai_holder/proc/handle_wander_movement()
	if(QDELETED(holder) || !holder.AICanMove() || (!wander_when_pulled && length(holder.grabbed_by)))
		return
	if(wander_delay-- > 0)
		return
	wander_delay = base_wander_delay
	var/list/candidates = list()
	for(var/direction in GLOB.cardinals)
		var/turf/step_turf = get_step(holder, direction)
		if(holder.AICanStepTo(step_turf))
			candidates += step_turf
	if(!length(candidates))
		return
	var/turf/chosen_step = pick(candidates)
	holder.face_atom(chosen_step)
	holder.AIMove(chosen_step)
